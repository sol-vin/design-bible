# `sol-vin/design-bible`

<!-- carbon:badges -->
[![CI](https://github.com/sol-vin/design-bible/actions/workflows/ci.yml/badge.svg)](https://github.com/sol-vin/design-bible/actions/workflows/ci.yml)
[![Docs](https://img.shields.io/badge/docs-GitHub%20Pages-blue.svg)](https://sol-vin.github.io/design-bible/)
[![Version](https://img.shields.io/badge/version-0.1.3-blue.svg)](https://github.com/sol-vin/design-bible/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
<!-- /carbon:badges -->

Canonical **Single Source of Truth (SSOT)** for the **`sol.vin` Retro OS** design language across:

1. **Web (`CSS` / `HTML` / `JS`)**: Modular brutalist CSS (`0px` radius, `2px` window borders, `6px` hard zero-blur offset shadows, tactile `+1px` press physics), all **102 official `sol.vin` palettes**, zero-dependency interactive window chrome (`[-]` rail/vertical minimize, `[maximize/restore]`, `[X]` close-to-restore-chip, snap-back header drag), 3D isometric wireframe cube, and an interactive HTML component showcase (`web/index.html`).
2. **Lapis Godot 4.8 Runtime Shard & GDExtension Plugin (`require "design_bible"` / `addons/design_bible/`)**: Programmatic & `.tres` `Godot::Theme` generation across 30+ Godot `Control` classes plus 14 `ClassDB`-registered custom `Solvin*` nodes (`SolvinWindow`, `SolvinWorkspace`, `SolvinLineInput`, `SolvinTextBox`, `SolvinButton`, `SolvinPaletteButton`, `SolvinPaletteModal`, `SolvinWireframeCube`, `SolvinLogo`, `SolvinStatsStrip`, `SolvinBadge`, `SolvinTabs`, `SolvinCallout`, `SolvinDivider`) and declarative `DesignBible::DSL` builders.
3. **Godot 4.8 Editor Theme Replacement (`dist/godot/editor_themes/*.tres`)**: Transforms the Godot 4.8 Editor itself into the `sol.vin` website look across all 102 palettes (with matching Script Editor syntax highlighting, `Quicksand` + `FiraCode` fonts, and a live in-editor `[ sol.vin: <Palette> ]` top toolbar switcher via `DesignBiblePlugin < Godot::EditorPlugin`).

---

## Release Downloads

Every [GitHub Release](https://github.com/sol-vin/design-bible/releases) publishes verified, SHA-256 checksummed packages for each consumer surface:

| Release Package | Purpose |
| :--- | :--- |
| **`solvin-godot-editor-themes.zip`** | All **102 Godot 4.8 Editor `.tres` themes**, `Quicksand` / `FiraCode` / `Miracode` fonts, and one-command Windows (`.ps1`) + Linux/macOS (`.sh`) installer & restorer scripts |
| **`solvin-godot-ui-plugin-universal.zip`** | Drop-in `addons/design_bible/` Lapis GDExtension plugin (Windows, Linux, macOS, WebAssembly `wasm32`, and Android `arm64-v8a`/`x86_64`) providing all 14 `Solvin*` custom UI nodes + live Editor toolbar palette switcher |
| **`solvin-godot-ui-plugin-{windows-x86_64,linux-x86_64,macos-universal,web-wasm32,android}.zip`** | Slim platform-specific `addons/design_bible/` GDExtension archives |
| **`solvin-godot-ui-themes.zip`** | All **102 standalone Game UI `.tres` themes** + fonts + 104 FontAwesome SVGs for pure GDScript/C# Godot 4.8 projects (zero GDExtension required) |
| **`solvin.css` / `solvin.min.css` / `tokens.css`** | Direct-download unminified & minified full CSS bundles and 102-palette CSS custom-properties token stylesheet |
| **`solvin-web-design-system.zip`** | Complete Web CSS, modular components, vanilla JS behaviors, 104 SVGs, 4 fonts, and standalone `index.html` showcase |
| **`palettes.json` / `solvin-design-tokens.zip`** | Machine-readable JSON tokens, raw 102 YAML palettes, and `docs/SPECIFICATION.md` |

---

## Repository Structure

```text
design-bible/
├── docs/SPECIFICATION.md            # Visual laws, token contract & Web <-> Godot equivalence matrix
├── palettes/*.yml                   # 102 canonical sol.vin YAML palette definitions
├── tools/
│   ├── compile_tokens.cr            # Deterministic YAML -> JSON / CSS / Minified CSS / Crystal compiler
│   └── stage_release.cr             # Multi-deliverable release zip & SHA-256 packager
├── web/                             # Web CSS, JS controllers, FontAwesome SVGs & HTML showcase
│   ├── index.html                   # Self-contained interactive component & 102-palette gallery
│   ├── css/                         # tokens.css, base.css, components/{window,buttons,inputs,data_display}.css
│   └── js/                          # palette_engine.js, window_manager.js, wireframe_cube.js
├── src/
│   ├── design_bible.cr              # Reusable Lapis Crystal shard entrypoint (`require "design_bible"`)
│   ├── main.cr                      # Addon & showcase runner + CLI `.tres` theme exporter
│   └── design_bible/
│       ├── core/                    # PaletteCatalog, AssetLoader, StyleBoxFactory, ThemeBuilder
│       ├── nodes/                   # 14 @[Tool] Godot::Control custom nodes
│       ├── dsl/                     # Declarative Two-Tier Crystal UI builders
│       └── editor/                  # EditorThemeBuilder & DesignBiblePlugin < EditorPlugin
├── addons/design_bible/             # Redistributable Godot 4.8 GDExtension addon + rsrc/
├── dist/                            # Compiled CSS/min.css, palettes.json & 204 Godot .tres themes
├── scripts/                         # Cross-platform token builder & Godot 4.8 Editor theme installers
└── spec/                            # Crystal & Lapis ClassRegistry / SSOT verification suite
```

---

## Quick Start

### 1. Web (`CSS` / `HTML`)
Open `web/index.html` directly in any browser (or visit the [live GitHub Pages showcase](https://sol-vin.github.io/design-bible/)), or include `solvin.min.css` + `web/js/{palettes_data,icons_data,palette_engine,window_manager}.js`.

### 2. Lapis Godot 4.8 Shard (`shard.yml`)
```yaml
dependencies:
  design_bible:
    github: sol-vin/design-bible
```
```crystal
require "design_bible"

DesignBible::DSL.init!("warm_paper")
root.set_theme(DesignBible::DSL.theme)

DesignBible::DSL.workspace(root) do |ws|
  DesignBible::DSL.window(ws, "SIDEBAR", "filter", expand_h: false, min_w: 260, collapse_mode: "rail") do |win|
    DesignBible::DSL.button(win.body, "Assets", "box-open", expand_h: true, active: true)
  end
  DesignBible::DSL.window(ws, "STAGE", "terminal", expand_h: true) do |win|
    DesignBible::DSL.line_input(win.body, "Search...", "", "magnifying-glass")
    DesignBible::DSL.text_box(win.body, "# Notes", "", "MARKDOWN", expand_v: true)
  end
end
```

### 3. Godot 4.8 Editor Theme Replacement
```powershell
# Windows (PowerShell):
.\scripts\apply-godot-editor-theme.ps1 -Palette warm_paper
.\scripts\apply-godot-editor-theme.ps1 -Palette vampire_count
.\scripts\restore-godot-editor-theme.ps1
```
```bash
# Linux & macOS (Bash):
./scripts/apply-godot-editor-theme.sh warm_paper
./scripts/apply-godot-editor-theme.sh vampire_count
./scripts/restore-godot-editor-theme.sh
```
