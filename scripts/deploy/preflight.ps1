[CmdletBinding()]
param(
  [Parameter(Position = 0)]
  [string]$EnvFile = ".env"
)

$ErrorActionPreference = "Stop"

function Read-DotEnv([string]$Path) {
  $values = @{}
  foreach ($line in Get-Content -LiteralPath $Path -Encoding UTF8) {
    $trimmed = $line.Trim()
    if (-not $trimmed -or $trimmed.StartsWith("#")) { continue }
    $separator = $trimmed.IndexOf("=")
    if ($separator -lt 1) { continue }
    $key = $trimmed.Substring(0, $separator).Trim()
    $value = $trimmed.Substring($separator + 1).Trim()
    $values[$key] = $value
  }
  return $values
}

if (-not (Test-Path -LiteralPath $EnvFile -PathType Leaf)) {
  throw "Environment file not found: $EnvFile"
}

$values = Read-DotEnv $EnvFile
$required = @(
  "MONGO_INITDB_ROOT_USERNAME",
  "MONGO_INITDB_ROOT_PASSWORD",
  "MONGODB_USERNAME",
  "MONGODB_PASSWORD",
  "JWT_SECRET",
  "ADMIN_EMAIL",
  "ADMIN_PASSWORD",
  "CRAWLER_INGEST_SECRET",
  "CRAWLER_SECRET",
  "DEEPSEEK_API_KEY",
  "FEED_EMBEDDING_API_KEY",
  "REDIS_URL",
  "QDRANT_URL"
)
$minimumLengths = @{
  MONGO_INITDB_ROOT_PASSWORD = 20
  MONGODB_PASSWORD = 20
  JWT_SECRET = 32
  ADMIN_PASSWORD = 16
  CRAWLER_INGEST_SECRET = 24
  CRAWLER_SECRET = 24
  DEEPSEEK_API_KEY = 8
  FEED_EMBEDDING_API_KEY = 8
}

$errors = [System.Collections.Generic.List[string]]::new()
foreach ($key in $required) {
  $value = [string]$values[$key]
  if ([string]::IsNullOrWhiteSpace($value)) {
    $errors.Add("${key}:missing")
    continue
  }
  if ($value -match "(?i)(change[_-]?me|replace[_-]?with|your[_-]|placeholder)") {
    $errors.Add("${key}:placeholder")
  }
}
foreach ($entry in $minimumLengths.GetEnumerator()) {
  $value = [string]$values[$entry.Key]
  if ($value -and $value.Length -lt $entry.Value) {
    $errors.Add("$($entry.Key):min_length_$($entry.Value)")
  }
}
if ($values.MONGODB_USERNAME -eq $values.MONGO_INITDB_ROOT_USERNAME) {
  $errors.Add("MONGODB_USERNAME:must_not_be_root")
}
if ($values.MONGODB_PASSWORD -eq $values.MONGO_INITDB_ROOT_PASSWORD) {
  $errors.Add("MONGODB_PASSWORD:must_differ_from_root")
}
if ($values.CRAWLER_SECRET -eq $values.CRAWLER_INGEST_SECRET) {
  $errors.Add("CRAWLER_SECRET:must_differ_from_ingest")
}
if ($values.ADMIN_EMAIL -notmatch "^[^@\s]+@[^@\s]+\.[^@\s]+$") {
  $errors.Add("ADMIN_EMAIL:invalid")
}

if ($errors.Count -gt 0) {
  throw "Preflight rejected insecure configuration: $([string]::Join(', ', ($errors | Sort-Object -Unique)))"
}

$resolvedEnv = (Resolve-Path -LiteralPath $EnvFile).Path
$env:CLUEARK_ENV_FILE = $resolvedEnv
docker compose --env-file $resolvedEnv config --quiet
if ($LASTEXITCODE -ne 0) { throw "docker compose config failed" }

Write-Host "Preflight passed for $resolvedEnv (secret values were not printed)."
