[CmdletBinding()]
param(
  [Parameter(Mandatory = $true, Position = 0)]
  [ValidatePattern("^[A-Za-z0-9._-]+$")]
  [string]$ReleaseVersion,

  [Parameter(Position = 1)]
  [string]$EnvFile = ".env"
)

$ErrorActionPreference = "Stop"
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
Push-Location $repoRoot
try {
  & (Join-Path $PSScriptRoot "preflight.ps1") $EnvFile
  $projectName = if ($env:COMPOSE_PROJECT_NAME) { $env:COMPOSE_PROJECT_NAME } else { "clueark" }
  $images = @("backend", "crawler", "web", "admin-web")
  foreach ($image in $images) {
    docker image inspect "${projectName}-${image}:${ReleaseVersion}" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Rollback image missing: ${projectName}-${image}:${ReleaseVersion}" }
  }
  $env:RELEASE_VERSION = $ReleaseVersion
  docker compose --env-file $EnvFile up -d --no-build --force-recreate --wait --wait-timeout 600
  if ($LASTEXITCODE -ne 0) { throw "rollback deployment failed" }
  docker compose --env-file $EnvFile ps
} finally {
  Pop-Location
}
