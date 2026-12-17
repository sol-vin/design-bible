# `sol.vin` Design Bible — Visual Specification & Cross-Platform Contract

The **`sol.vin` Retro OS Design Language** unifies web applications (`CSS` / `HTML` / `JS`), native Godot 4.8 applications (**Lapis** Crystal shard & GDExtension addon), and the **Godot 4.8 Editor** itself under one brutalist workstation aesthetic.

---

## 1. Inviolable Design Laws

1. **Zero Border-Radius Brutalism (`0px`)**:
   - Every window, panel, button, text input, dropdown, badge, tab, tooltip, and modal uses **`0px` corner radius**.
   - Depth is communicated exclusively through crisp `1px`–`2px` solid borders and **hard zero-blur `45°` offset shadows** (`box-shadow: Npx Npx 0px var(--shadow-color)` in CSS; `StyleBoxFlat` with `shadow_size = 1`, `shadow_offset = Vector2(N, N)`, `corner_radius = 0` in Godot).
2. **Tactile Press & Hover Inversion**:
   - Interactive controls (`button`, `.export-btn`, `.palette-swap-btn`, `SolvinButton`) invert colors on hover (`background: border_color`, `color: bg_color`, `border-color: border_active`) and displace `+1px, +1px` on active press while stepping down shadow offset by `1px`.
   - Retro windows (`.terminal-window`, `SolvinWindow`) shift their `2px` outer border, hard shadow, and inverted titlebar background from `border_color` to `border_active` on hover or focus.
3. **FontAwesome SVG Icon Governance (Zero Emojis, Zero Generated Paths)**:
   - **Never** render emojis in headers, buttons, badges, tabs, or status indicators.
   - **Never** synthesize ad-hoc `<path d="...">` geometry. Load unmodified FontAwesome SVGs (`web/icons/*.svg` / `addons/design_bible/rsrc/icons/*.svg`) and re-tint dynamically via CSS `mask-image` / `fill: currentColor` on Web or RGBA pixel buffer tinting in Godot.
4. **Dual-Track Typography**:
   - **UI & Prose**: `Quicksand` (`500` Medium for body copy, `700` Bold for headers, buttons, and labels).
   - **Data, Chrome & Code**: `FiraCode` / `Miracode` monospace for terminal prompts (`user@sol.vin:~$`), telemetry strips, file paths, hex codes, tags, inputs, and code editors.
5. **Dashed & Dotted Structural Dividers**:
   - Major horizontal section breaks use `1px dashed var(--border-color)`.
   - List rows and key-value rows use `1px dotted var(--border-color)`.

---

## 2. Semantic Color Token Contract (102 Official Palettes)

Every palette YAML in `palettes/*.yml` resolves to a complete deterministic token set across Web CSS variables (`--token-name`) and Godot `DesignBible::Palette` fields:

| Token | CSS Variable | Purpose |
| :--- | :--- | :--- |
| `bg_color` | `--bg-color` | Root desktop / page canvas background |
| `bg_window` | `--bg-window` | Primary window and card body fill |
| `surface_color` | `--surface-color` | Elevated / recessed secondary surface (stats strips, inactive tabs, sidebars) |
| `code_bg` | `--code-bg` | Text input, textarea, and code block interior background |
| `text_color` | `--text-color` | Primary foreground ink & icon fill |
| `text_dim` | `--text-dim` | Secondary metadata, placeholders, line numbers, disabled labels |
| `link_color` | `--link-color` | Hyperlinks and cross-references |
| `border_color` | `--border-color` | Primary `1px`/`2px` window & control borders, default inverted titlebar fill |
| `border_active` | `--border-active` | Hovered/focused window border, active header fill, focus ring |
| `accent_color` | `--accent-color` | Primary brand accent, active highlights, primary headings |
| `accent_secondary` | `--accent-secondary` | Secondary accent (`h2`, function names, secondary series) |
| `accent_tertiary` | `--accent-tertiary` | Tertiary accent (`h3`, numbers/constants, metadata) |
| `accent_quaternary` | `--accent-quaternary` | Quaternary accent (`h4`, `.code-lang` tab badge) |
| `shadow_color` | `--shadow-color` | Hard offset brutalist drop shadow color |
| `cube` / `cube_hover` | `--cube` / `--cube-hover` | 3D wireframe cube stroke & hover stroke |
| `status_ok` | `--status-ok` | Verified / healthy / permissive license (`CC0`, `MIT`, `OFL`) |
| `status_warn` | `--status-warn` | Triage / warning / `unknown-license` |
| `status_danger` | `--status-danger` | Error / destructive action / `Non-Commercial` restriction |
| `status_info` | `--status-info` | Informational callout / active selection cue |

---

## 3. Window Chrome & Interactive Multi-Pane Behavior

Every `sol.vin` window (`.solvin-window` / `.terminal-window` on Web, `SolvinWindow` in Godot) shares identical anatomy and interactive semantics:

```
+-----------------------------------------------------------------------+
| [icon] WINDOW TITLE                          [slots]  [-]  [口]  [X]  |--+
+-----------------------------------------------------------------------+  |
|                                                                       |  | 5px-6px
|  Window Body (.window-body / SolvinWindow#body)                       |  | Hard
|                                                                       |  | Shadow
+-----------------------------------------------------------------------+  |
  +------------------------------------------------------------------------+
```

- **Bracketed Controls**: Rendered using `bracket-square.svg` + action icon + `bracket-square-right.svg`:
  - **`[-]` Minimize**:
    - *Vertical mode*: Collapses body height to `0`, leaving only the clickable titlebar.
    - *Rail mode* (`collapse_mode = "rail"` / `data-collapse="rail"`): Collapses horizontal sidebar panes into a compact `38px` vertical rail so adjacent workspace panes expand immediately.
  - **`[口]` Maximize / Restore**:
    - Inside a `.solvin-workspace` / `SolvinWorkspace`, temporarily hides sibling panes so the maximized pane fills 100% of the workspace and swaps icon from `window-maximize.svg` to `window-restore.svg`.
    - On floating modals, toggles full-viewport expansion.
  - **`[X]` Close**:
    - On modals/dialogs, dismisses the overlay.
    - On docked workspace panes, hides the pane and spawns a one-click **`[+ <Window Title>]` Restore Chip** inside the workspace's top `.solvin-restore-strip` / `SolvinWorkspace` restore bar.

---

## 4. Cross-Platform Component Equivalence Matrix

| Component | Web CSS / JS | Lapis Godot Node / DSL | Godot `Theme` Type / Variation |
| :--- | :--- | :--- | :--- |
| Retro Window | `.solvin-window`, `WindowManager` | `SolvinWindow`, `DSL.window` | `PanelContainer` / `Window` |
| Multi-Pane Workspace | `.solvin-workspace`, `.solvin-restore-strip` | `SolvinWorkspace`, `DSL.workspace` | `VBoxContainer` + `HSplitContainer` |
| Action Button | `.solvin-btn`, `.export-btn` | `SolvinButton`, `DSL.button` | `Button`, `SolvinPrimaryButton`, `SolvinGhostButton` |
| Single-Line Text Box | `.solvin-input-wrap`, `.solvin-input` | `SolvinLineInput`, `DSL.line_input` | `LineEdit` |
| Multi-Line Text / Code Box | `.solvin-textarea-box`, `.code-block` | `SolvinTextBox`, `DSL.text_box` | `TextEdit`, `CodeEdit` |
| Palette Switcher & Modal | `#palette-swap-btn`, `PaletteEngine` | `SolvinPaletteButton`, `SolvinPaletteModal` | `OptionButton` + Modal `SolvinWindow` |
| 3D Isometric Cube | `#header-cube-app`, `wireframe_cube.js` | `SolvinWireframeCube` | Custom `_draw` `Control` |
| Wordmark Logo | `.terminal-logo` (CSS mask) | `SolvinLogo` (RGBA buffer tint) | `TextureRect` |
| Telemetry Stats Strip | `.stats-strip`, `.stat-chip` | `SolvinStatsStrip`, `DSL.stats_strip` | `SolvinSurfacePanel` |
| Semantic / License Badge | `.solvin-badge`, `.skill-tag` | `SolvinBadge`, `DSL.badge` | `PanelContainer` chip |
| Tab Strip | `.nav-links`, `.nav-tab-btn` | `SolvinTabs`, `DSL.tabs` | `TabBar`, `TabContainer`, `MainScreenButton` |
| Callout / Alert | `.solvin-callout` (`note`, `warn`, `danger`) | `SolvinCallout`, `DSL.callout` | `PanelContainer` |
| Structural Divider | `.dashed-divider`, `.dotted-divider` | `SolvinDivider`, `DSL.divider` | `HSeparator` |
