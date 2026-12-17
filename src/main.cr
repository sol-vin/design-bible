require "./design_bible"
require "./design_bible/editor/design_bible_plugin"

{% unless flag?(:release) || flag?(:no_doc) || flag?(:wasm) || flag?(:web) %}
  require "./docs"
{% end %}

# Interactive Godot 4.8 Showcase & CLI Theme Exporter Node for `sol-vin/design-bible`
node DesignBibleShowcaseNode < Godot::Control do
  @bg_rect : Godot::ColorRect? = nil
  @root_margin : Godot::MarginContainer? = nil
  @stats_strip : DesignBible::Nodes::SolvinStatsStrip? = nil
  @palette_modal : DesignBible::Nodes::SolvinPaletteModal? = nil
  @left_sidebar : DesignBible::Nodes::SolvinWindow? = nil
  @frame_cnt : Int32 = 0
  @shot_path : String = ""
  @export_dir : String = ""
  @demo_rail : Bool = false
  @demo_modal : Bool = false

  def _ready : Void
    parse_cli_args!

    if !@export_dir.empty?
      count = DesignBible::Editor::EditorThemeBuilder.export_all_tres!(@export_dir)
      Godot.print("[DesignBible] Exported #{count} editor .tres themes + #{count} game UI .tres themes to #{@export_dir}")
      get_tree.quit(0_i64)
      return
    end

    vp_sz = get_viewport_rect.size
    set_anchors_and_offsets_preset(15_i64)
    set_size(vp_sz) if vp_sz.x > 10.0_f32

    build_showcase_ui!

    DesignBible::Core::PaletteCatalog.subscribe do |pal|
      set_theme(DesignBible::DSL.theme(pal))
      @bg_rect.try(&.set_color(pal.bg_color))
      @stats_strip.try(&.set_right_text!("ACTIVE PALETTE: #{pal.id} (#{pal.dark? ? "DARK" : "LIGHT"})"))
    end

    if @demo_rail
      @left_sidebar.try(&.toggle_minimize!)
    end
    if @demo_modal
      @palette_modal.try(&.open_modal!)
    end
  end

  def _process(_delta : Float64) : Void
    vp_sz = get_viewport_rect.size
    if vp_sz.x > 10.0_f32
      set_size(vp_sz)
      @bg_rect.try(&.set_size(vp_sz))
      @root_margin.try(&.set_size(vp_sz))
    end

    if !@shot_path.empty?
      @frame_cnt += 1
      if @frame_cnt == 18
        @palette_modal.try(&.center_in_viewport!) if @demo_modal
      elsif @frame_cnt == 22
        vtex = get_viewport.get_texture
        vimg = vtex.get_image
        vimg.save_png(@shot_path)
        get_tree.quit(0_i64)
      end
    end
  end

  private def parse_cli_args! : Void
    all_args = [] of String
    u_args = Godot::OS.get_cmdline_user_args
    (0...u_args.size).each { |i| all_args << u_args[i] }
    c_args = Godot::OS.get_cmdline_args
    (0...c_args.size).each { |i| all_args << c_args[i] }

    init_pal = "warm_paper"
    all_args.each_with_index do |arg, idx|
      if arg == "--export-themes" && (ed = all_args[idx + 1]?)
        @export_dir = ed
      elsif arg == "--screenshot" && (sp = all_args[idx + 1]?)
        @shot_path = sp
      elsif arg == "--palette" && (pl = all_args[idx + 1]?)
        init_pal = pl
      elsif arg == "--demo-rail"
        @demo_rail = true
      elsif arg == "--demo-modal"
        @demo_modal = true
      end
    end
    DesignBible::DSL.init!(init_pal)
  end

  private def build_showcase_ui! : Void
    pal = DesignBible::Core::PaletteCatalog.current
    set_theme(DesignBible::DSL.theme(pal))
    vp_sz = get_viewport_rect.size

    bg = Godot.create(Godot::ColorRect)
    bg.set_color(pal.bg_color)
    add_child(bg)
    bg.set_anchors_and_offsets_preset(15_i64)
    bg.set_size(vp_sz) if vp_sz.x > 10.0_f32
    @bg_rect = bg

    m = Godot.create(Godot::MarginContainer)
    m.add_theme_constant_override("margin_left", 16_i64)
    m.add_theme_constant_override("margin_right", 16_i64)
    m.add_theme_constant_override("margin_top", 12_i64)
    m.add_theme_constant_override("margin_bottom", 16_i64)
    add_child(m)
    m.set_anchors_and_offsets_preset(15_i64)
    m.set_size(vp_sz) if vp_sz.x > 10.0_f32
    @root_margin = m

    vbox = Godot.create(Godot::VBoxContainer)
    vbox.set_h_size_flags(DesignBible::DSL::SIZE_EXPAND_FILL)
    vbox.set_v_size_flags(DesignBible::DSL::SIZE_EXPAND_FILL)
    vbox.add_theme_constant_override("separation", 10_i64)
    m.add_child(vbox)

    # Top Header
    hdr = Godot.create(Godot::HBoxContainer)
    hdr.add_theme_constant_override("separation", 14_i64)
    vbox.add_child(hdr)

    left_hb = Godot.create(Godot::HBoxContainer)
    left_hb.set_h_size_flags(DesignBible::DSL::SIZE_EXPAND_FILL)
    left_hb.add_theme_constant_override("separation", 10_i64)
    hdr.add_child(left_hb)

    DesignBible::DSL.wireframe_cube(left_hb)
    title_vb = Godot.create(Godot::VBoxContainer)
    left_hb.add_child(title_vb)
    DesignBible::DSL.mono_label(title_vb, "sol.vin // DESIGN BIBLE SHOWCASE", 14, false)
    DesignBible::DSL.mono_label(title_vb, "ian@sol.vin:~/design-bible$ lapis run", 11, true)

    DesignBible::DSL.logo(hdr)

    right_hb = Godot.create(Godot::HBoxContainer)
    right_hb.set_h_size_flags(DesignBible::DSL::SIZE_EXPAND_FILL)
    right_hb.set_alignment(2_i64)
    right_hb.add_theme_constant_override("separation", 8_i64)
    hdr.add_child(right_hb)

    _p_btn, p_modal = DesignBible::DSL.palette_selector(right_hb, self)
    @palette_modal = p_modal

    @stats_strip = DesignBible::DSL.stats_strip(
      vbox,
      "SSOT: 102 PALETTES  |  14 CUSTOM NODES  |  104 FONTAWESOME SVGS  |  0px RADIUS",
      "ACTIVE PALETTE: #{pal.id} (#{pal.dark? ? "DARK" : "LIGHT"})"
    )

    # 3-Pane Interactive Workspace
    ws = DesignBible::DSL.workspace(vbox)
    rst_btn = DesignBible::DSL.button(right_hb, "Reset Panes", "rotate-right", "Restore all workspace windows")
    on rst_btn.pressed do
      ws.reset_all_panes!
    end

    left_win = DesignBible::DSL.window(ws, "COMPONENTS & RAIL", "layer-group", expand_h: false, min_w: 255.0_f32, collapse_mode: "rail") do |win|
      DesignBible::DSL.button(win.body, "SolvinWindow", "window-maximize", "", expand_h: true, align_left: true, active: true)
      DesignBible::DSL.button(win.body, "SolvinWorkspace", "table-cells", "", expand_h: true, align_left: true)
      DesignBible::DSL.button(win.body, "SolvinLineInput", "magnifying-glass", "", expand_h: true, align_left: true)
      DesignBible::DSL.button(win.body, "SolvinTextBox", "code", "", expand_h: true, align_left: true)
      DesignBible::DSL.button(win.body, "SolvinPaletteModal", "palette", "", expand_h: true, align_left: true)
      DesignBible::DSL.divider(win.body)
      DesignBible::DSL.callout(win.body, "INTERACTIVE CHROME", "Click [-] to collapse into a 38px sidebar rail, [maximize] to fill workspace, or [X] to test restore chips.", "ok")
    end
    @left_sidebar = left_win

    DesignBible::DSL.window(ws, "TEXT BOXES, BADGES & INPUT SPECIMENS", "terminal", expand_h: true) do |win|
      badges_hb = Godot.create(Godot::HBoxContainer)
      badges_hb.add_theme_constant_override("separation", 6_i64)
      win.body.add_child(badges_hb)
      DesignBible::DSL.badge(badges_hb, "CC0-1.0", "ok", "shield-halved")
      DesignBible::DSL.badge(badges_hb, "unknown-license", "warn", "triangle-exclamation")
      DesignBible::DSL.badge(badges_hb, "Non-Commercial", "danger", "circle-xmark")
      DesignBible::DSL.badge(badges_hb, "LLVM -O3", "inverted", "bolt")

      DesignBible::DSL.line_input(win.body, "Single-line command / search input with [X] clear...", "require \"design_bible\"", "magnifying-glass", true)

      sample_md = "# sol.vin Design Bible (SSOT)\n- 102 official color palettes\n- Web CSS/HTML + Lapis Godot 4.8 custom nodes\n- Live Godot 4.8 Editor theme replacement"
      DesignBible::DSL.text_box(win.body, sample_md, "", "MARKDOWN // SPEC", editable: true, toolbar: true, wrap: true, min_height: 180.0_f32, expand_v: true)
    end

    DesignBible::DSL.window(ws, "GODOT EDITOR THEME", "sliders", expand_h: false, min_w: 285.0_f32, collapse_mode: "rail") do |win|
      DesignBible::DSL.callout(win.body, "EDITOR INTEGRATION", "EditorThemeBuilder generates 102 .tres editor themes + matching syntax highlighting.", "info")
      DesignBible::DSL.button(win.body, "Open 102-Palette Modal", "palette", "", expand_h: true, variant: "primary").tap do |b|
        on b.pressed do
          @palette_modal.try(&.open_modal!)
        end
      end
    end
  end
end
