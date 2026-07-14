[CmdletBinding()]
param(
  [Parameter(Position = 0)]
  [string]$EnvFile = ".env"
)

$ErrorActionPreference = "Stop"
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
Push-Location $repoRoot
try {
  & (Join-Path $PSScriptRoot "preflight.ps1") $EnvFile
  if (-not $env:RELEASE_VERSION) {
    $env:RELEASE_VERSION = (git rev-parse --short=12 HEAD).Trim()
  }
  docker compose --env-file $EnvFile build backend crawler web admin-web
  if ($LASTEXITCODE -ne 0) { throw "docker compose build failed" }
  docker compose --env-file $EnvFile up -d --no-build --force-recreate --wait --wait-timeout 600
  if ($LASTEXITCODE -ne 0) { throw "docker compose up failed" }
  docker compose --env-file $EnvFile ps
  if ($LASTEXITCODE -ne 0) { throw "docker compose ps failed" }
} finally {
  Pop-Location
}
