module DesignBible
  # Declarative Two-Tier Crystal DSL for composing `sol.vin` Retro OS Godot interfaces.
  module DSL
    SIZE_FILL        = Nodes::SIZE_FILL
    SIZE_EXPAND      = Nodes::SIZE_EXPAND
    SIZE_EXPAND_FILL = Nodes::SIZE_EXPAND_FILL

    def self.init!(preferred_palette_id : String = "warm_paper", rsrc_root : String = "") : Core::Palette
      Core::AssetLoader.add_search_root!(rsrc_root) unless rsrc_root.empty?
      Core::PaletteCatalog.init!(preferred_palette_id)
    end

    def self.theme(pal : Core::Palette = Core::PaletteCatalog.current) : Godot::Theme
      Core::ThemeBuilder.build(pal)
    end

    def self.workspace(parent : Godot::Node) : Nodes::SolvinWorkspace
      ws = Godot.create(Nodes::SolvinWorkspace)
      parent.add_child(ws)
      ws
    end

    def self.workspace(parent : Godot::Node, &block : Nodes::SolvinWorkspace ->) : Nodes::SolvinWorkspace
      ws = workspace(parent)
      yield ws
      ws
    end

    def self.window(
      parent : Godot::Node,
      title : String,
      icon_name : String = "folder",
      expand_h : Bool = true,
      expand_v : Bool = true,
      min_w : Float32 = 0.0_f32,
      min_h : Float32 = 0.0_f32,
      body_pad : Int32 = 10,
      collapse_mode : String = "vertical",
      minimizable : Bool = true,
      maximizable : Bool = true,
      closable : Bool = true,
    ) : Nodes::SolvinWindow
      win = Godot.create(Nodes::SolvinWindow)
      if ws = parent.as?(Nodes::SolvinWorkspace)
        ws.add_window!(win)
      else
        parent.add_child(win)
      end
      win.configure!(
        title: title,
        icon_name: icon_name,
        expand_h: expand_h,
        expand_v: expand_v,
        min_w: min_w,
        min_h: min_h,
        body_pad: body_pad,
        collapse: collapse_mode,
        can_min: minimizable,
        can_max: maximizable,
        can_close: closable
      )
      win
    end

    def self.window(
      parent : Godot::Node,
      title : String,
      icon_name : String = "folder",
      expand_h : Bool = true,
      expand_v : Bool = true,
      min_w : Float32 = 0.0_f32,
      min_h : Float32 = 0.0_f32,
      body_pad : Int32 = 10,
      collapse_mode : String = "vertical",
      minimizable : Bool = true,
      maximizable : Bool = true,
      closable : Bool = true,
      &block : Nodes::SolvinWindow ->
    ) : Nodes::SolvinWindow
      win = window(parent, title, icon_name, expand_h, expand_v, min_w, min_h, body_pad, collapse_mode, minimizable, maximizable, closable)
      yield win
      win
    end

    def self.button(
      parent : Godot::Node,
      text : String,
      icon_name : String = "",
      tooltip : String = "",
      expand_h : Bool = false,
      align_left : Bool = false,
      variant : String = "default",
      active : Bool = false,
    ) : Nodes::SolvinButton
      btn = Godot.create(Nodes::SolvinButton)
      btn.set_h_size_flags(expand_h ? SIZE_EXPAND_FILL : SIZE_FILL)
      btn.set_text_alignment(0_i64) if align_left
      parent.add_child(btn)
      btn.configure!(text, icon_name, tooltip, variant, active)
      btn
    end

    def self.set_button_active!(btn : Godot::Button, active : Bool) : Void
      if sb = btn.as?(Nodes::SolvinButton)
        sb.set_active!(active)
      else
        pal = Core::PaletteCatalog.current
        if active
          abox = Core::StyleBoxFactory.active_button(pal)
          btn.add_theme_stylebox_override("normal", abox)
          btn.add_theme_stylebox_override("hover", abox)
          btn.add_theme_stylebox_override("focus", abox)
          btn.add_theme_color_override("font_color", pal.bg_color)
          btn.add_theme_color_override("font_focus_color", pal.bg_color)
          btn.add_theme_color_override("font_hover_color", pal.bg_color)
          btn.add_theme_color_override("icon_normal_color", pal.bg_color)
          btn.add_theme_color_override("icon_focus_color", pal.bg_color)
          btn.add_theme_color_override("icon_hover_color", pal.bg_color)
        else
          ["normal", "hover", "focus"].each { |k| btn.remove_theme_stylebox_override(k) }
          ["font_color", "font_focus_color", "font_hover_color", "icon_normal_color", "icon_focus_color", "icon_hover_color"].each { |k| btn.remove_theme_color_override(k) }
        end
      end
    end

    def self.line_input(
      parent : Godot::Node,
      placeholder : String = "",
      text : String = "",
      icon_name : String = "",
      clearable : Bool = true,
      expand_h : Bool = true,
    ) : Nodes::SolvinLineInput
      inp = Godot.create(Nodes::SolvinLineInput)
      inp.set_h_size_flags(expand_h ? SIZE_EXPAND_FILL : SIZE_FILL)
      parent.add_child(inp)
      inp.configure!(placeholder, text, icon_name, clearable)
      inp
    end

    def self.text_box(
      parent : Godot::Node,
      text : String = "",
      placeholder : String = "",
      lang : String = "",
      editable : Bool = true,
      toolbar : Bool = true,
      wrap : Bool = true,
      min_height : Float32 = 110.0_f32,
      expand_v : Bool = false,
    ) : Nodes::SolvinTextBox
      tb = Godot.create(Nodes::SolvinTextBox)
      tb.set_h_size_flags(SIZE_EXPAND_FILL)
      tb.set_v_size_flags(expand_v ? SIZE_EXPAND_FILL : SIZE_FILL)
      parent.add_child(tb)
      tb.configure!(text, placeholder, lang, editable, toolbar, wrap, min_height)
      tb
    end

    def self.palette_selector(parent : Godot::Node, modal_host : Godot::Node) : Tuple(Nodes::SolvinPaletteButton, Nodes::SolvinPaletteModal)
      btn = Godot.create(Nodes::SolvinPaletteButton)
      parent.add_child(btn)
      modal = Godot.create(Nodes::SolvinPaletteModal)
      modal_host.add_child(modal)
      btn.bind_modal!(modal)
      {btn, modal}
    end

    def self.wireframe_cube(parent : Godot::Node) : Nodes::SolvinWireframeCube
      c = Godot.create(Nodes::SolvinWireframeCube)
      parent.add_child(c)
      c
    end

    def self.logo(parent : Godot::Node, min_w : Float32 = 298.0_f32, min_h : Float32 = 70.0_f32) : Nodes::SolvinLogo
      l = Godot.create(Nodes::SolvinLogo)
      l.set_custom_minimum_size(Godot::Vector2.new(min_w, min_h))
      parent.add_child(l)
      l
    end

    def self.stats_strip(parent : Godot::Node, left : String = "", right : String = "") : Nodes::SolvinStatsStrip
      st = Godot.create(Nodes::SolvinStatsStrip)
      parent.add_child(st)
      st.set_left_text!(left) unless left.empty?
      st.set_right_text!(right) unless right.empty?
      st
    end

    def self.badge(parent : Godot::Node, text : String, kind : String = "neutral", icon_name : String = "") : Nodes::SolvinBadge
      b = Godot.create(Nodes::SolvinBadge)
      parent.add_child(b)
      b.configure!(text, kind, icon_name)
      b
    end

    def self.license_badge(parent : Godot::Node, license : String) : Nodes::SolvinBadge
      b = Godot.create(Nodes::SolvinBadge)
      parent.add_child(b)
      b.configure_license!(license)
      b
    end

    def self.callout(parent : Godot::Node, title : String, message : String, kind : String = "info", icon_name : String = "") : Nodes::SolvinCallout
      c = Godot.create(Nodes::SolvinCallout)
      parent.add_child(c)
      c.configure!(title, message, kind, icon_name)
      c
    end

    def self.divider(parent : Godot::Node) : Nodes::SolvinDivider
      d = Godot.create(Nodes::SolvinDivider)
      parent.add_child(d)
      d
    end

    def self.mono_label(
      parent : Godot::Node,
      text : String,
      size : Int32 = 12,
      dim : Bool = false,
      expand_h : Bool = false,
    ) : Godot::Label
      pal = Core::PaletteCatalog.current
      lbl = Godot.create(Godot::Label)
      lbl.set_text(text)
      if fm = Core::AssetLoader.font_mono
        lbl.add_theme_font_override("font", fm)
      end
      lbl.add_theme_font_size_override("font_size", size.to_i64)
      lbl.add_theme_color_override("font_color", dim ? pal.text_dim : pal.text_color)
      if expand_h
        lbl.set_h_size_flags(SIZE_EXPAND_FILL)
        lbl.set_text_overrun_behavior(3_i64)
      end
      parent.add_child(lbl)
      lbl
    end
  end
end
