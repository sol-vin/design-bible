param(
  [string]$Palette = 'warm_paper',
  [string]$EditorSettingsPath = '',
  [string]$RepoRoot = ''
)
$ErrorActionPreference = 'Stop'

# Auto-detect whether running from unzipped release bundle (./editor_themes) or full repository (../dist/godot/editor_themes)
$scriptDir = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($RepoRoot)) {
  if (Test-Path (Join-Path $scriptDir 'palettes.json')) {
    $RepoRoot = $scriptDir
  } else {
    $RepoRoot = Split-Path -Parent $scriptDir
  }
}

$palJsonPath = if (Test-Path (Join-Path $RepoRoot 'palettes.json')) {
  Join-Path $RepoRoot 'palettes.json'
} else {
  Join-Path $RepoRoot 'dist\palettes.json'
}

if (-not (Test-Path $palJsonPath)) {
  $buildScript = Join-Path $scriptDir 'build-tokens.ps1'
  if (Test-Path $buildScript) {
    & $buildScript -RepoRoot $RepoRoot
  } else {
    throw "palettes.json not found at $palJsonPath"
  }
}

$palettes = Get-Content $palJsonPath -Raw | ConvertFrom-Json
$chosen = $palettes | Where-Object { $_.id -eq $Palette -or $_.name -eq $Palette } | Select-Object -First 1
if (-not $chosen) {
  throw "Palette '$Palette' not found in palettes.json (102 available)."
}

$bundleTres = Join-Path $RepoRoot "editor_themes\solvin_editor_$($chosen.id).tres"
$repoTres = Join-Path $RepoRoot "dist\godot\editor_themes\solvin_editor_$($chosen.id).tres"
$rawTresPath = if (Test-Path $bundleTres) { $bundleTres } else { $repoTres }
if (-not (Test-Path $rawTresPath)) {
  throw "Editor .tres theme not found at $rawTresPath."
}
$tresPath = ([System.IO.Path]::GetFullPath($rawTresPath)) -replace '\\','/'

$bundleFonts = Join-Path $RepoRoot 'fonts'
$repoFonts = Join-Path $RepoRoot 'addons\design_bible\rsrc\fonts'
$rawFontsDir = if (Test-Path $bundleFonts) { $bundleFonts } else { $repoFonts }
$fontsDir = ([System.IO.Path]::GetFullPath($rawFontsDir)) -replace '\\','/'

# Discover target EditorSettings files (explicit path, OR auto-detect %APPDATA%\Godot + Steam self-contained Godot!)
$targetPaths = [System.Collections.Generic.List[string]]::new()
if (-not [string]::IsNullOrWhiteSpace($EditorSettingsPath)) {
  if (-not (Test-Path $EditorSettingsPath)) {
    throw "Godot EditorSettings file not found at $EditorSettingsPath"
  }
  $targetPaths.Add($EditorSettingsPath)
} else {
  # 1. Standard %APPDATA%\Godot\editor_settings-4.*.tres (latest minor, preferring 4.8)
  $appData48 = "$env:APPDATA\Godot\editor_settings-4.8.tres"
  if (Test-Path $appData48) {
    $targetPaths.Add($appData48)
  } else {
    $latestAppData = Get-ChildItem "$env:APPDATA\Godot" -Filter 'editor_settings-4*.tres' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($latestAppData) { $targetPaths.Add($latestAppData.FullName) }
  }

  # 2. Steam self-contained Godot Engine (Steam\steamapps\common\Godot Engine\editor_data\editor_settings-4*.tres)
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
      $steam48 = Join-Path $steamEdData 'editor_settings-4.8.tres'
      if (Test-Path $steam48) {
        $targetPaths.Add($steam48)
      } else {
        $latestSteam = Get-ChildItem $steamEdData -Filter 'editor_settings-4*.tres' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($latestSteam) { $targetPaths.Add($latestSteam.FullName) }
      }
    }
  }
}

if ($targetPaths.Count -eq 0) {
  throw "No Godot 4.x editor_settings-*.tres found in %APPDATA%\Godot or Steam\steamapps\common\Godot Engine\editor_data."
}

function ConvertTo-GodotColor([string]$hex, [double]$alpha = 1.0) {
  $clean = $hex.Trim().TrimStart('#')
  if ($clean.Length -eq 3) {
    $clean = "$($clean[0])$($clean[0])$($clean[1])$($clean[1])$($clean[2])$($clean[2])"
  }
  $r = [Math]::Round([Convert]::ToInt32($clean.Substring(0, 2), 16) / 255.0, 6)
  $g = [Math]::Round([Convert]::ToInt32($clean.Substring(2, 2), 16) / 255.0, 6)
  $b = [Math]::Round([Convert]::ToInt32($clean.Substring(4, 2), 16) / 255.0, 6)
  $a = [Math]::Round($alpha, 6)
  return "Color($r, $g, $b, $a)"
}

$contrast = if ($chosen.is_dark) { '0.25' } else { '-0.2' }

$desiredSettings = [ordered]@{
  'interface/editor/fonts/main_font' = "`"$fontsDir/Quicksand-500.ttf`""
  'interface/editor/fonts/main_font_bold' = "`"$fontsDir/Quicksand-700.ttf`""
  'interface/editor/fonts/code_font' = "`"$fontsDir/FiraCode-Regular.ttf`""
  'interface/theme/follow_system_theme' = 'false'
  'interface/theme/use_system_accent_color' = 'false'
  'interface/theme/preset' = '"Custom"'
  'interface/theme/color_preset' = '"Custom"'
  'interface/theme/base_color' = (ConvertTo-GodotColor $chosen.bg_window)
  'interface/theme/accent_color' = (ConvertTo-GodotColor $chosen.accent_color)
  'interface/theme/contrast' = $contrast
  'interface/theme/border_size' = '2'
  'interface/theme/corner_radius' = '0'
  'interface/theme/draw_extra_borders' = 'true'
  'interface/theme/icon_and_font_color' = '0'
  'interface/theme/custom_theme' = "`"$tresPath`""
  'text_editor/theme/color_theme' = '"Custom"'
  'text_editor/theme/highlighting/background_color' = (ConvertTo-GodotColor $chosen.code_bg)
  'text_editor/theme/highlighting/text_color' = (ConvertTo-GodotColor $chosen.text_color)
  'text_editor/theme/highlighting/caret_color' = (ConvertTo-GodotColor $chosen.border_active)
  'text_editor/theme/highlighting/caret_background_color' = (ConvertTo-GodotColor $chosen.bg_window)
  'text_editor/theme/highlighting/current_line_color' = (ConvertTo-GodotColor $chosen.border_color 0.10)
  'text_editor/theme/highlighting/line_length_guideline_color' = (ConvertTo-GodotColor $chosen.border_color 0.18)
  'text_editor/theme/highlighting/selection_color' = (ConvertTo-GodotColor $chosen.accent_color 0.28)
  'text_editor/theme/highlighting/line_number_color' = (ConvertTo-GodotColor $chosen.text_dim)
  'text_editor/theme/highlighting/safe_line_number_color' = (ConvertTo-GodotColor $chosen.status_ok)
  'text_editor/theme/highlighting/comment_color' = (ConvertTo-GodotColor $chosen.text_dim)
  'text_editor/theme/highlighting/doc_comment_color' = (ConvertTo-GodotColor $chosen.accent_tertiary)
  'text_editor/theme/highlighting/keyword_color' = (ConvertTo-GodotColor $chosen.accent_color)
  'text_editor/theme/highlighting/control_flow_keyword_color' = (ConvertTo-GodotColor $chosen.border_active)
  'text_editor/theme/highlighting/function_color' = (ConvertTo-GodotColor $chosen.accent_secondary)
  'text_editor/theme/highlighting/member_variable_color' = (ConvertTo-GodotColor $chosen.text_color)
  'text_editor/theme/highlighting/string_color' = (ConvertTo-GodotColor $chosen.status_ok)
  'text_editor/theme/highlighting/number_color' = (ConvertTo-GodotColor $chosen.accent_tertiary)
  'text_editor/theme/highlighting/symbol_color' = (ConvertTo-GodotColor $chosen.border_color)
  'text_editor/theme/highlighting/engine_type_color' = (ConvertTo-GodotColor $chosen.accent_secondary)
  'text_editor/theme/highlighting/user_type_color' = (ConvertTo-GodotColor $chosen.accent_quaternary)
  'text_editor/theme/highlighting/base_type_color' = (ConvertTo-GodotColor $chosen.accent_color)
  'text_editor/theme/highlighting/warning_color' = (ConvertTo-GodotColor $chosen.status_warn 0.25)
  'text_editor/theme/highlighting/completion_background_color' = (ConvertTo-GodotColor $chosen.bg_window)
  'text_editor/theme/highlighting/completion_selected_color' = (ConvertTo-GodotColor $chosen.border_color 0.22)
  'text_editor/theme/highlighting/completion_font_color' = (ConvertTo-GodotColor $chosen.text_color)
  'text_editor/theme/highlighting/gdscript/function_definition_color' = (ConvertTo-GodotColor $chosen.accent_secondary)
  'text_editor/theme/highlighting/gdscript/global_function_color' = (ConvertTo-GodotColor $chosen.accent_color)
  'text_editor/theme/highlighting/gdscript/node_path_color' = (ConvertTo-GodotColor $chosen.status_ok)
  'text_editor/theme/highlighting/gdscript/node_reference_color' = (ConvertTo-GodotColor $chosen.status_ok)
  'text_editor/theme/highlighting/gdscript/annotation_color' = (ConvertTo-GodotColor $chosen.status_warn)
  'text_editor/theme/highlighting/gdscript/string_name_color' = (ConvertTo-GodotColor $chosen.accent_tertiary)
}

$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$ts = Get-Date -Format 'yyyyMMdd_HHmmss'

foreach ($settingsFile in $targetPaths) {
  $pristineBackup = "$settingsFile.solvin_original.bak"
  if (-not (Test-Path $pristineBackup)) {
    Copy-Item $settingsFile $pristineBackup -Force
    Write-Output "[DesignBible] Saved pristine original Godot settings backup -> $pristineBackup"
  }
  Copy-Item $settingsFile "$settingsFile.bak_$ts" -Force

  $lines = [System.Collections.Generic.List[string]](Get-Content $settingsFile)
  $appliedKeys = @{}

  for ($i = 0; $i -lt $lines.Count; $i++) {
    $ln = $lines[$i]
    foreach ($k in $desiredSettings.Keys) {
      if ($ln.StartsWith("$k =")) {
        $lines[$i] = "$k = $($desiredSettings[$k])"
        $appliedKeys[$k] = $true
        break
      }
    }
  }

  foreach ($k in $desiredSettings.Keys) {
    if (-not $appliedKeys.ContainsKey($k)) {
      $lines.Add("$k = $($desiredSettings[$k])")
    }
  }

  [System.IO.File]::WriteAllLines($settingsFile, $lines, $utf8NoBom)
  Write-Output "[DesignBible] Applied sol.vin Godot Editor Theme '$($chosen.name)' ($($chosen.id)) -> $settingsFile"
}
