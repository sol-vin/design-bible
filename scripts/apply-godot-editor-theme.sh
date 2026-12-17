#!/usr/bin/env bash
# ==============================================================================
# sol.vin Design Bible — Linux & macOS Godot 4.8 Editor Theme Installer
# Usage: ./apply-godot-editor-theme.sh [palette_id] [editor_settings_path]
# ==============================================================================
set -euo pipefail

PALETTE="${1:-warm_paper}"
CUSTOM_SETTINGS="${2:-}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ -f "$SCRIPT_DIR/palettes.json" ]; then
  ROOT_DIR="$SCRIPT_DIR"
  PAL_JSON="$ROOT_DIR/palettes.json"
  THEMES_DIR="$ROOT_DIR/editor_themes"
  FONTS_DIR="$ROOT_DIR/fonts"
else
  ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
  PAL_JSON="$ROOT_DIR/dist/palettes.json"
  THEMES_DIR="$ROOT_DIR/dist/godot/editor_themes"
  FONTS_DIR="$ROOT_DIR/addons/design_bible/rsrc/fonts"
fi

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

if [ ! -f "$SETTINGS_PATH" ]; then
  echo "[DesignBible] Error: Godot 4.8 EditorSettings file not found at: $SETTINGS_PATH" >&2
  exit 1
fi

PRISTINE_BAK="${SETTINGS_PATH}.solvin_original.bak"
if [ ! -f "$PRISTINE_BAK" ]; then
  cp "$SETTINGS_PATH" "$PRISTINE_BAK"
  echo "[DesignBible] Saved pristine original Godot 4.8 settings backup -> $PRISTINE_BAK"
fi
cp "$SETTINGS_PATH" "${SETTINGS_PATH}.bak_$(date +%Y%m%d_%H%M%S)"

python3 - "$PAL_JSON" "$THEMES_DIR" "$FONTS_DIR" "$SETTINGS_PATH" "$PALETTE" << 'PY'
import json, os, sys

pal_json, themes_dir, fonts_dir, settings_path, query = sys.argv[1:6]
with open(pal_json, "r", encoding="utf-8") as f:
    palettes = json.load(f)

q_norm = query.strip().lower()
chosen = next((p for p in palettes if p["id"].lower() == q_norm or p["name"].lower() == q_norm), None)
if not chosen:
    sys.stderr.write(f"[DesignBible] Error: Palette '{query}' not found in {pal_json} (102 available).\n")
    sys.exit(1)

tres_path = os.path.join(themes_dir, f"solvin_editor_{chosen['id']}.tres").replace("\\", "/")
if not os.path.isfile(tres_path):
    sys.stderr.write(f"[DesignBible] Error: Editor .tres theme not found at {tres_path}\n")
    sys.exit(1)

fonts_posix = fonts_dir.replace("\\", "/")

def gd_color(hex_str, alpha=1.0):
    h = hex_str.strip().lstrip("#")
    if len(h) == 3:
        h = "".join(c * 2 for c in h)
    r = round(int(h[0:2], 16) / 255.0, 6)
    g = round(int(h[2:4], 16) / 255.0, 6)
    b = round(int(h[4:6], 16) / 255.0, 6)
    return f"Color({r}, {g}, {b}, {round(alpha, 6)})"

desired = {
    "interface/editor/fonts/main_font": f'"{fonts_posix}/Quicksand-500.ttf"',
    "interface/editor/fonts/main_font_bold": f'"{fonts_posix}/Quicksand-700.ttf"',
    "interface/editor/fonts/code_font": f'"{fonts_posix}/FiraCode-Regular.ttf"',
    "interface/theme/follow_system_theme": "false",
    "interface/theme/use_system_accent_color": "false",
    "interface/theme/preset": '"Custom"',
    "interface/theme/color_preset": '"Custom"',
    "interface/theme/base_color": gd_color(chosen["bg_window"]),
    "interface/theme/accent_color": gd_color(chosen["accent_color"]),
    "interface/theme/contrast": "0.25" if chosen["is_dark"] else "-0.2",
    "interface/theme/border_size": "2",
    "interface/theme/corner_radius": "0",
    "interface/theme/draw_extra_borders": "true",
    "interface/theme/icon_and_font_color": "0",
    "interface/theme/custom_theme": f'"{tres_path}"',
    "text_editor/theme/color_theme": '"Custom"',
    "text_editor/theme/highlighting/background_color": gd_color(chosen["code_bg"]),
    "text_editor/theme/highlighting/text_color": gd_color(chosen["text_color"]),
    "text_editor/theme/highlighting/caret_color": gd_color(chosen["border_active"]),
    "text_editor/theme/highlighting/current_line_color": gd_color(chosen["border_color"], 0.10),
    "text_editor/theme/highlighting/selection_color": gd_color(chosen["accent_color"], 0.28),
    "text_editor/theme/highlighting/line_number_color": gd_color(chosen["text_dim"]),
    "text_editor/theme/highlighting/safe_line_number_color": gd_color(chosen["status_ok"]),
    "text_editor/theme/highlighting/comment_color": gd_color(chosen["text_dim"]),
    "text_editor/theme/highlighting/doc_comment_color": gd_color(chosen["accent_tertiary"]),
    "text_editor/theme/highlighting/keyword_color": gd_color(chosen["accent_color"]),
    "text_editor/theme/highlighting/control_flow_keyword_color": gd_color(chosen["border_active"]),
    "text_editor/theme/highlighting/function_color": gd_color(chosen["accent_secondary"]),
    "text_editor/theme/highlighting/member_variable_color": gd_color(chosen["text_color"]),
    "text_editor/theme/highlighting/string_color": gd_color(chosen["status_ok"]),
    "text_editor/theme/highlighting/number_color": gd_color(chosen["accent_tertiary"]),
    "text_editor/theme/highlighting/symbol_color": gd_color(chosen["border_color"]),
    "text_editor/theme/highlighting/engine_type_color": gd_color(chosen["accent_secondary"]),
    "text_editor/theme/highlighting/user_type_color": gd_color(chosen["accent_quaternary"]),
    "text_editor/theme/highlighting/base_type_color": gd_color(chosen["accent_color"]),
    "text_editor/theme/highlighting/warning_color": gd_color(chosen["status_warn"]),
    "text_editor/theme/highlighting/completion_background_color": gd_color(chosen["bg_window"]),
    "text_editor/theme/highlighting/completion_selected_color": gd_color(chosen["border_color"], 0.25),
    "text_editor/theme/highlighting/completion_font_color": gd_color(chosen["text_color"]),
}

with open(settings_path, "r", encoding="utf-8") as f:
    lines = f.read().splitlines()

applied = set()
for idx, ln in enumerate(lines):
    for k, v in desired.items():
        if ln.startswith(f"{k} ="):
            lines[idx] = f"{k} = {v}"
            applied.add(k)
            break

for k, v in desired.items():
    if k not in applied:
        lines.append(f"{k} = {v}")

with open(settings_path, "w", encoding="utf-8", newline="\n") as f:
    f.write("\n".join(lines) + "\n")

print(f"[DesignBible] Applied sol.vin Godot 4.8 Editor Theme '{chosen['name']}' ({chosen['id']}) -> {settings_path}")
PY
