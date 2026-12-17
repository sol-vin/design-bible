param(
  [string]$RepoRoot = (Split-Path -Parent $PSScriptRoot)
)
$ErrorActionPreference = 'Stop'
Push-Location $RepoRoot
try {
  crystal run tools/compile_tokens.cr -- $RepoRoot
  if ($LASTEXITCODE -ne 0) { throw "compile_tokens.cr failed with exit code $LASTEXITCODE" }
} finally {
  Pop-Location
}
