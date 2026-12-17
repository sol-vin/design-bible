# `sol-vin/design-bible`

Canonical **Single Source of Truth (SSOT)** for the **`sol.vin` Retro OS** design language across:

1. **Web (`CSS` / `HTML` / `JS`)**: Modular brutalist CSS (`0px` radius, `2px` window borders, `6px` hard zero-blur offset shadows, tactile `+1px` press physics), all **102 official `sol.vin` palettes**, zero-dependency interactive window chrome (`[-]` rail/vertical minimize, `[maximize/restore]`, `[X]` close-to-restore-chip, snap-back header drag), 3D isometric wireframe cube, and an interactive HTML component showcase (`web/index.html`).
2. **Lapis Godot 4.8 Runtime Shard & GDExtension Plugin (`require "design_bible"` / `addons/design_bible/`)**: Programmatic & `.tres` `Godot::Theme` generation across 30+ Godot `Control` classes plus 14 `ClassDB`-registered custom `Solvin*` nodes (`SolvinWindow`, `SolvinWorkspace`, `SolvinLineInput`, `SolvinTextBox`, `SolvinButton`, `SolvinPaletteButton`, `SolvinPaletteModal`, `SolvinWireframeCube`, `SolvinLogo`, `SolvinStatsStrip`, `SolvinBadge`, `SolvinTabs`, `SolvinCallout`, `SolvinDivider`) and declarative `DesignBible::DSL` builders.
3. **Godot 4.8 Editor Theme Replacement (`dist/godot/editor_themes/*.tres`)**: Transforms the Godot 4.8 Editor itself into the `sol.vin` website look across all 102 palettes (with matching Script Editor syntax highlighting, `Quicksand` + `FiraCode` fonts, and a live in-editor `[ sol.vin: <Palette> ]` top toolbar switcher via `DesignBiblePlugin < Godot::EditorPlugin`).

---

## Repository Structure

```text
design-bible/
├── docs/SPECIFICATION.md            # Visual laws, token contract & Web <-> Godot equivalence matrix
├── palettes/*.yml                   # 102 canonical sol.vin YAML palette definitions
├── tools/compile_tokens.cr          # Deterministic YAML -> JSON / CSS / Crystal token compiler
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
├── dist/                            # Compiled CSS bundle, palettes.json & 204 Godot .tres themes
├── scripts/                         # PowerShell token builder & Godot 4.8 Editor theme installer/restorer
└── spec/design_bible_spec.cr        # Crystal verification suite
```

---

## Quick Start

### 1. Web (`CSS` / `HTML`)
Open `web/index.html` directly in any browser, or include `dist/solvin.css` + `web/js/{palettes_data,icons_data,palette_engine,window_manager}.js`.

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
# Apply any of the 102 sol.vin palettes to Godot 4.8 Editor (auto-backs up editor_settings-4.8.tres):
.\scripts\apply-godot-editor-theme.ps1 -Palette warm_paper
# Or dark themes:
.\scripts\apply-godot-editor-theme.ps1 -Palette vampire_count
.\scripts\apply-godot-editor-theme.ps1 -Palette monokai

# Restore original Godot 4.8 Editor settings anytime:
.\scripts\restore-godot-editor-theme.ps1
```
