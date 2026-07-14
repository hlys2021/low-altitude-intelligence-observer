[CmdletBinding()]
param(
  [Parameter(Mandatory = $true, Position = 0)]
  [string]$Archive,

  [Parameter(Position = 1)]
  [string]$EnvFile = ".env",

  [switch]$ConfirmRestore
)

$ErrorActionPreference = "Stop"
if (-not $ConfirmRestore) {
  throw "Restore uses --drop and requires -ConfirmRestore"
}
if (-not (Test-Path -LiteralPath $Archive -PathType Leaf)) {
  throw "Backup archive not found: $Archive"
}

$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
$resolvedArchive = (Resolve-Path -LiteralPath $Archive).Path
Push-Location $repoRoot
try {
  & (Join-Path $repoRoot "scripts\deploy\preflight.ps1") $EnvFile
  $containerArchive = "/tmp/restore-$([System.IO.Path]::GetFileName($resolvedArchive))"
  try {
    docker cp $resolvedArchive "clueark-mongodb:${containerArchive}"
    if ($LASTEXITCODE -ne 0) { throw "docker cp failed" }
    docker compose --env-file $EnvFile exec -T mongodb sh -c 'mongorestore --username "$MONGO_INITDB_ROOT_USERNAME" --password "$MONGO_INITDB_ROOT_PASSWORD" --authenticationDatabase admin --archive="$1" --gzip --drop' -- $containerArchive
    if ($LASTEXITCODE -ne 0) { throw "mongorestore failed" }
  } finally {
    docker compose --env-file $EnvFile exec -T mongodb rm -f $containerArchive | Out-Null
  }
  Write-Host "Restore completed. Run application health and data assertions before release."
} finally {
  Pop-Location
}
