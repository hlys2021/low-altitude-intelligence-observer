[CmdletBinding()]
param(
  [Parameter(Position = 0)]
  [string]$EnvFile = ".env"
)

$ErrorActionPreference = "Stop"
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot "..\..")
Push-Location $repoRoot
try {
  $env:CLUEARK_ENV_FILE = (Resolve-Path -LiteralPath $EnvFile).Path
  docker compose --env-file $EnvFile down
  if ($LASTEXITCODE -ne 0) { throw "docker compose down failed" }
} finally {
  Pop-Location
}
