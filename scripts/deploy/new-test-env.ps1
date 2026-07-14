[CmdletBinding()]
param(
  [Parameter(Position = 0)]
  [string]$OutputFile = ".env.s1.test",

  [switch]$Force
)

$ErrorActionPreference = "Stop"
if ((Test-Path -LiteralPath $OutputFile) -and -not $Force) {
  throw "Refusing to overwrite existing file: $OutputFile (use -Force)"
}

function New-Secret([int]$Bytes = 32) {
  $buffer = New-Object byte[] $Bytes
  [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($buffer)
  return [Convert]::ToBase64String($buffer).TrimEnd("=").Replace("+", "A").Replace("/", "B")
}

$template = Get-Content -LiteralPath ".env.example" -Raw -Encoding UTF8
$values = @{
  GATEWAY_BIND = "127.0.0.1"
  GATEWAY_PORT = "18080"
  CLUEARK_ENV_FILE = $OutputFile
  MONGO_INITDB_ROOT_PASSWORD = New-Secret
  MONGODB_PASSWORD = New-Secret
  JWT_SECRET = New-Secret 48
  ADMIN_EMAIL = "admin@local.test"
  ADMIN_PASSWORD = New-Secret 24
  CRAWLER_INGEST_SECRET = New-Secret
  CRAWLER_SECRET = New-Secret
  DEEPSEEK_API_KEY = "test-chat-$(New-Secret 16)"
  FEED_EMBEDDING_API_KEY = "test-embedding-$(New-Secret 16)"
  RELEASE_VERSION = "s1-local"
}

foreach ($entry in $values.GetEnumerator()) {
  $pattern = "(?m)^$([regex]::Escape($entry.Key))=.*$"
  $replacement = "$($entry.Key)=$($entry.Value)"
  $template = [regex]::Replace($template, $pattern, $replacement)
}

[System.IO.File]::WriteAllText(
  [System.IO.Path]::GetFullPath($OutputFile),
  $template,
  [System.Text.UTF8Encoding]::new($false)
)
Write-Host "Generated ignored local test environment at $OutputFile. Secret values were not printed."
