param(
  [string]$EditorSettingsPath = ''
)
$ErrorActionPreference = 'Stop'

$targetPaths = [System.Collections.Generic.List[string]]::new()
if (-not [string]::IsNullOrWhiteSpace($EditorSettingsPath)) {
  $targetPaths.Add($EditorSettingsPath)
} else {
  $appData48 = "$env:APPDATA\Godot\editor_settings-4.8.tres"
  if (Test-Path "$appData48.solvin_original.bak") { $targetPaths.Add($appData48) }

  $steamRoots = [System.Collections.Generic.List[string]]::new()
  foreach ($cand in @('C:\Program Files (x86)\Steam', 'C:\Program Files\Steam')) {
    if (Test-Path $cand) { $steamRoots.Add($cand) }
  }
  $vdf = 'C:\Program Files (x86)\Steam\steamapps\libraryfolders.vdf'
  if (Test-Path $vdf) {
    Select-String -Path $vdf -Pattern '"path"\s+"([^"]+)"' | ForEach-Object {
      $libPath = ($_.Matches[0].Groups[1].Value) -replace '\\\\','\'
      if ((Test-Path $libPath) -and (-not $steamRoots.Contains($libPath))) {
        $steamRoots.Add($libPath)
      }
    }
  }
  foreach ($sr in $steamRoots) {
    $steamEdData = Join-Path $sr 'steamapps\common\Godot Engine\editor_data'
    if (Test-Path $steamEdData) {
      Get-ChildItem $steamEdData -Filter 'editor_settings-4*.tres.solvin_original.bak' -ErrorAction SilentlyContinue | ForEach-Object {
        $origPath = $_.FullName -replace '\.solvin_original\.bak$',''
        $targetPaths.Add($origPath)
      }
    }
  }
}

if ($targetPaths.Count -eq 0) {
  Write-Warning "No .solvin_original.bak backups found."
  exit 0
}

foreach ($settingsFile in $targetPaths) {
  $pristineBackup = "$settingsFile.solvin_original.bak"
  if (Test-Path $pristineBackup) {
    Copy-Item $pristineBackup $settingsFile -Force
    Write-Output "[DesignBible] Restored original Godot EditorSettings from $pristineBackup -> $settingsFile"
  } else {
    Write-Warning "No pristine backup found at $pristineBackup"
  }
}
