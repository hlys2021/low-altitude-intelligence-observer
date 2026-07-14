[CmdletBinding()]
param(
  [Parameter(Position = 0)]
  [string]$EnvFile = ".env",

  [Parameter(Position = 1)]
  [string]$BackupDir = "backups"
)

$ErrorActionPreference = "Stop"
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
Push-Location $repoRoot
try {
  & (Join-Path $repoRoot "scripts\deploy\preflight.ps1") $EnvFile
  $resolvedBackupDir = [System.IO.Path]::GetFullPath((Join-Path $repoRoot $BackupDir))
  if (-not $resolvedBackupDir.StartsWith([string]$repoRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
    throw "Backup directory must stay inside the repository workspace"
  }
  New-Item -ItemType Directory -Path $resolvedBackupDir -Force | Out-Null

  $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
  $archiveName = "mongodb-${stamp}.archive.gz"
  $containerArchive = "/tmp/$archiveName"
  $hostArchive = Join-Path $resolvedBackupDir $archiveName

  try {
    docker compose --env-file $EnvFile exec -T mongodb sh -c 'mongodump --username "$MONGO_INITDB_ROOT_USERNAME" --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --archive="$1" --gzip' -- $containerArchive
    if ($LASTEXITCODE -ne 0) { throw "mongodump failed" }
    docker cp "clueark-mongodb:${containerArchive}" $hostArchive
    if ($LASTEXITCODE -ne 0) { throw "docker cp failed" }
  } finally {
    docker compose --env-file $EnvFile exec -T mongodb rm -f $containerArchive | Out-Null
  }

  if (-not (Test-Path -LiteralPath $hostArchive) -or (Get-Item $hostArchive).Length -eq 0) {
    throw "Backup archive is empty"
  }

  $configArchive = Join-Path $resolvedBackupDir "config-${stamp}.zip"
  Compress-Archive -Path docker-compose.yml,.env.example,deploy,docs\runbook -DestinationPath $configArchive
  $checksums = @($hostArchive, $configArchive) | ForEach-Object {
    $hash = Get-FileHash -Algorithm SHA256 -LiteralPath $_
    "$($hash.Hash.ToLowerInvariant())  $([System.IO.Path]::GetFileName($_))"
  }
  Set-Content -LiteralPath (Join-Path $resolvedBackupDir "SHA256SUMS-${stamp}.txt") -Value $checksums -Encoding ASCII

  Write-Host "Backup completed in $resolvedBackupDir (runtime .env was not archived)."
} finally {
  Pop-Location
}
