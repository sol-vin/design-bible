#!/usr/bin/env bash
# ==============================================================================
# sol.vin Design Bible — Restore Pristine Godot 4.8 Editor Settings
# Usage: ./restore-godot-editor-theme.sh [editor_settings_path]
# ==============================================================================
set -euo pipefail

CUSTOM_SETTINGS="${1:-}"
if [ -n "$CUSTOM_SETTINGS" ]; then
  SETTINGS_PATH="$CUSTOM_SETTINGS"
elif [ "$(uname -s)" = "Darwin" ]; then
  SETTINGS_PATH="$HOME/Library/Application Support/Godot/editor_settings-4.8.tres"
elif [ -f "${XDG_CONFIG_HOME:-$HOME/.config}/godot/editor_settings-4.8.tres" ]; then
  SETTINGS_PATH="${XDG_CONFIG_HOME:-$HOME/.config}/godot/editor_settings-4.8.tres"
elif [ -f "$HOME/.var/app/org.godotengine.Godot/config/godot/editor_settings-4.8.tres" ]; then
  SETTINGS_PATH="$HOME/.var/app/org.godotengine.Godot/config/godot/editor_settings-4.8.tres"
else
  SETTINGS_PATH="${XDG_CONFIG_HOME:-$HOME/.config}/godot/editor_settings-4.8.tres"
fi

PRISTINE_BAK="${SETTINGS_PATH}.solvin_original.bak"
if [ -f "$PRISTINE_BAK" ]; then
  cp "$PRISTINE_BAK" "$SETTINGS_PATH"
  echo "[DesignBible] Restored original Godot 4.8 EditorSettings from $PRISTINE_BAK"
else
  echo "[DesignBible] Warning: No pristine backup found at $PRISTINE_BAK" >&2
  exit 1
fi
