param(
  [string]$EditorSettingsPath = "$env:APPDATA\Godot\editor_settings-4.8.tres"
)
$ErrorActionPreference = 'Stop'
$pristineBackup = "$EditorSettingsPath.solvin_original.bak"
if (Test-Path $pristineBackup) {
  Copy-Item $pristineBackup $EditorSettingsPath -Force
  Write-Output "[DesignBible] Restored original Godot 4.8 EditorSettings from $pristineBackup"
} else {
  Write-Warning "No pristine backup found at $pristineBackup"
}
