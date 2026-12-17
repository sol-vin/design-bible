module DesignBible
  module Nodes
    SIZE_FILL        = 1_i64
    SIZE_EXPAND      = 2_i64
    SIZE_EXPAND_FILL = 3_i64

    # Authentic 3D projected isometric wireframe cube matching `sol.vin`'s `#header-cube-app` (`cube.js`).
    @[Tool]
    node SolvinWireframeCube < Godot::Control do
      @angle_x : Float64 = Math::PI / 4.0
      @angle_y : Float64 = Math::PI / 4.0
      @angle_z : Float64 = 0.0
      @vel_x : Float64 = 0.008
      @vel_y : Float64 = 0.012
      @dragging : Bool = false
      @hovered : Bool = false
      @centering : Bool = false
      @hold_timer : Float64 = 2.0
      @sub_id : UInt64 = 0_u64

      CUBE_VERTS = [
        {-1.0, -1.0, -1.0}, {1.0, -1.0, -1.0}, {1.0, 1.0, -1.0}, {-1.0, 1.0, -1.0},
        {-1.0, -1.0, 1.0}, {1.0, -1.0, 1.0}, {1.0, 1.0, 1.0}, {-1.0, 1.0, 1.0},
      ]
      CUBE_EDGES = [
        {0, 1}, {1, 2}, {2, 3}, {3, 0},
        {4, 5}, {5, 6}, {6, 7}, {7, 4},
        {0, 4}, {1, 5}, {2, 6}, {3, 7},
      ]

      def _ready : Void
        if get_custom_minimum_size.x < 10.0_f32
          set_custom_minimum_size(Godot::Vector2.new(56.0_f32, 56.0_f32))
        end
        set_tooltip_text("Left-click: Fast Spin | Right-click: Center 45 deg | Drag: Orbit")
        on mouse_entered do
          @hovered = true
          queue_redraw
        end
        on mouse_exited do
          @hovered = false
          queue_redraw
        end
        @sub_id = Core::PaletteCatalog.subscribe { |_p| queue_redraw }
      end

      def _exit_tree : Void
        Core::PaletteCatalog.unsubscribe(@sub_id) if @sub_id != 0_u64
      end

      def _process(delta : Float64) : Void
        if @hold_timer > 0.0
          @hold_timer -= delta
          return
        end
        if @centering
          target = Math::PI / 4.0
          dx = target - @angle_x
          dy = target - @angle_y
          @angle_x += dx * Math.min(1.0, delta * 8.0)
          @angle_y += dy * Math.min(1.0, delta * 8.0)
          if dx.abs < 0.005 && dy.abs < 0.005
            @angle_x = target
            @angle_y = target
            @centering = false
            @hold_timer = 3.0
          end
          queue_redraw
        elsif !@dragging
          @vel_x *= 0.985
          @vel_y *= 0.985
          spd = Math.hypot(@vel_x, @vel_y)
          if spd < 0.007
            @vel_x = 0.005
            @vel_y = 0.008
          end
          @angle_x += @vel_x * (delta * 60.0)
          @angle_y += @vel_y * (delta * 60.0)
          queue_redraw
        end
      end

      def _gui_input(event : Godot::InputEvent?) : Void
        return unless ev = event
        if mb = ev.as?(Godot::InputEventMouseButton)
          btn = mb.get_button_index.value
          if btn == 1
            @dragging = mb.is_pressed
            if mb.is_pressed
              @hold_timer = 0.0
              @centering = false
              nudge_spin!(0.14, 0.21)
            end
          elsif btn == 2 && mb.is_pressed
            @dragging = false
            @centering = true
            @vel_x = 0.0
            @vel_y = 0.0
          end
        elsif mm = ev.as?(Godot::InputEventMouseMotion)
          rel = mm.get_relative
          if @dragging
            @vel_y = rel.x.to_f64 * 0.016
            @vel_x = -rel.y.to_f64 * 0.016
            @angle_y += @vel_y
            @angle_x += @vel_x
            queue_redraw
          elsif @hovered && @hold_timer <= 0.0 && !@centering
            @vel_y = (@vel_y + rel.x.to_f64 * 0.0018).clamp(-0.18, 0.18)
            @vel_x = (@vel_x - rel.y.to_f64 * 0.0018).clamp(-0.18, 0.18)
          end
        end
      end

      def nudge_spin!(dx : Float64 = 0.14, dy : Float64 = 0.20) : Void
        @hold_timer = 0.0
        @centering = false
        @vel_x = dx * 0.35
        @vel_y = dy * 0.35
        @angle_x += dx
        @angle_y += dy
        queue_redraw
      end

      def _draw : Void
        sz = get_size
        return if sz.x < 4.0_f32 || sz.y < 4.0_f32
        cx = sz.x * 0.5_f32
        cy = sz.y * 0.5_f32
        radius = Math.min(sz.x, sz.y) * 0.30_f32
        pal = Core::PaletteCatalog.current
        col = @hovered ? pal.cube_hover : pal.cube

        cos_x = Math.cos(@angle_x)
        sin_x = Math.sin(@angle_x)
        cos_y = Math.cos(@angle_y)
        sin_y = Math.sin(@angle_y)

        pts = Array(Godot::Vector2).new(8)
        CUBE_VERTS.each do |vx, vy, vz|
          x1 = vx * cos_y - vz * sin_y
          z1 = vx * sin_y + vz * cos_y
          y2 = vy * cos_x - z1 * sin_x
          z2 = vy * sin_x + z1 * cos_x
          persp = 3.2 / (3.2 - z2 * 0.45)
          px = cx + (x1 * persp * radius).to_f32
          py = cy + (y2 * persp * radius).to_f32
          pts << Godot::Vector2.new(px, py)
        end

        CUBE_EDGES.each do |a, b|
          draw_line(pts[a], pts[b], col, 1.75_f32, true)
        end
      end
    end

    # Dynamically re-tinted 425x100 `SOLVIN` wireframe ASCII wordmark.
    @[Tool]
    node SolvinLogo < Godot::TextureRect do
      @sub_id : UInt64 = 0_u64

      def _ready : Void
        if get_custom_minimum_size.x < 10.0_f32
          set_custom_minimum_size(Godot::Vector2.new(298.0_f32, 70.0_f32))
        end
        set_expand_mode(1_i64)
        set_stretch_mode(5_i64)
        set_texture_filter(2_i64)
        refresh_tint!
        @sub_id = Core::PaletteCatalog.subscribe { |_p| refresh_tint! }
      end

      def _exit_tree : Void
        Core::PaletteCatalog.unsubscribe(@sub_id) if @sub_id != 0_u64
      end

      def refresh_tint! : Void
        if tex = Core::AssetLoader.tinted_logo
          set_texture(tex)
        end
      end
    end

    # Horizontal divider line matching `.dashed-divider` / `.dotted-divider`.
    @[Tool]
    node SolvinDivider < Godot::ColorRect do
      @sub_id : UInt64 = 0_u64

      def _ready : Void
        set_custom_minimum_size(Godot::Vector2.new(0.0_f32, 1.0_f32))
        set_h_size_flags(SIZE_EXPAND_FILL)
        refresh_style!
        @sub_id = Core::PaletteCatalog.subscribe { |_p| refresh_style! }
      end

      def _exit_tree : Void
        Core::PaletteCatalog.unsubscribe(@sub_id) if @sub_id != 0_u64
      end

      def refresh_style! : Void
        c = Core::PaletteCatalog.current.border_color
        set_color(Godot::Color.new(c.r, c.g, c.b, 0.38_f32))
      end
    end

    # Brutalist `sol.vin` Button with FontAwesome SVG icon & active/primary/ghost states.
    @[Tool]
    node SolvinButton < Godot::Button do
      @[Export]
      property icon_key : String = ""

      @[Export]
      property variant : String = "default"

      @is_active : Bool = false
      @sub_id : UInt64 = 0_u64

      def _ready : Void
        apply_icon!
        refresh_style!
        @sub_id = Core::PaletteCatalog.subscribe { |_p| refresh_style! }
      end

      def _exit_tree : Void
        Core::PaletteCatalog.unsubscribe(@sub_id) if @sub_id != 0_u64
      end

      def configure!(text_val : String, icon_name : String = "", tooltip : String = "", variant_name : String = "default", active : Bool = false) : Void
        set_text(text_val)
        @icon_key = icon_name
        @variant = variant_name
        @is_active = active
        set_tooltip_text(tooltip) unless tooltip.empty?
        apply_icon!
        refresh_style!
      end

      def set_active!(active : Bool) : Void
        return if @is_active == active
        @is_active = active
        refresh_style!
      end

      def active? : Bool
        @is_active
      end

      def apply_icon! : Void
        if !@icon_key.empty?
          if tex = Core::AssetLoader.icon(@icon_key, 14)
            set_button_icon(tex)
          end
        end
      end

      def refresh_style! : Void
        pal = Core::PaletteCatalog.current
        if @is_active || @variant == "primary"
          active_box = Core::StyleBoxFactory.active_button(pal)
          hov_box = Core::StyleBoxFactory.flat(pal.border_active, pal.border_active, 1, 2, pal.border_active, 8, 5)
          add_theme_stylebox_override("normal", active_box)
          add_theme_stylebox_override("hover", hov_box)
          add_theme_stylebox_override("pressed", hov_box)
          add_theme_stylebox_override("focus", active_box)
          add_theme_color_override("font_color", pal.bg_color)
          add_theme_color_override("font_focus_color", pal.bg_color)
          add_theme_color_override("font_hover_color", pal.bg_color)
          add_theme_color_override("font_pressed_color", pal.bg_color)
          add_theme_color_override("icon_normal_color", pal.bg_color)
          add_theme_color_override("icon_focus_color", pal.bg_color)
          add_theme_color_override("icon_hover_color", pal.bg_color)
          add_theme_color_override("icon_pressed_color", pal.bg_color)
        elsif @variant == "ghost"
          set_theme_type_variation("SolvinGhostButton")
        else
          set_theme_type_variation("")
          ["normal", "hover", "pressed", "focus"].each { |k| remove_theme_stylebox_override(k) }
          [
            "font_color", "font_focus_color", "font_hover_color", "font_pressed_color",
            "icon_normal_color", "icon_focus_color", "icon_hover_color", "icon_pressed_color",
          ].each { |k| remove_theme_color_override(k) }
        end
      end
    end

    # Semantic status / license badge chip (`.solvin-badge` / `.skill-tag`).
    @[Tool]
    node SolvinBadge < Godot::PanelContainer do
      @[Export]
      property badge_text : String = "BADGE"

      @[Export]
      property icon_key : String = ""

      # "neutral" | "ok" | "warn" | "danger" | "info" | "inverted" | "license"
      @[Export]
      property kind : String = "neutral"

      @icon_rect : Godot::TextureRect? = nil
      @text_lbl : Godot::Label? = nil
      @built : Bool = false
      @sub_id : UInt64 = 0_u64

      def _ready : Void
        ensure_built!
        refresh_style!
        @sub_id = Core::PaletteCatalog.subscribe { |_p| refresh_style! }
      end

      def _exit_tree : Void
        Core::PaletteCatalog.unsubscribe(@sub_id) if @sub_id != 0_u64
      end

      def configure!(text_val : String, kind_val : String = "neutral", icon_name : String = "") : Void
        @badge_text = text_val
        @kind = kind_val
        @icon_key = icon_name
        ensure_built!
        refresh_style!
      end

      def configure_license!(license : String) : Void
        lic = license.strip.empty? ? "unknown-license" : license.strip
        ic = (lic == "unknown-license") ? "triangle-exclamation" : "shield-halved"
        configure!(lic, "license", ic)
      end

      private def ensure_built! : Void
        return if @built
        @built = true
        hb = Godot.create(Godot::HBoxContainer)
        hb.add_theme_constant_override("separation", 4_i64)
        add_child(hb)

        tr = Godot.create(Godot::TextureRect)
        tr.set_custom_minimum_size(Godot::Vector2.new(11.0_f32, 11.0_f32))
        tr.set_expand_mode(1_i64)
        tr.set_stretch_mode(5_i64)
        hb.add_child(tr)
        @icon_rect = tr

        lbl = Godot.create(Godot::Label)
        if fm = Core::AssetLoader.font_mono
          lbl.add_theme_font_override("font", fm)
        end
        lbl.add_theme_font_size_override("font_size", 11_i64)
        hb.add_child(lbl)
        @text_lbl = lbl
      end

      def refresh_style! : Void
        ensure_built!
        pal = Core::PaletteCatalog.current
        bg, fg, bd = case @kind
                     when "license"
                       pal.license_badge_colors(@badge_text)
                     when "ok"
                       {pal.surface_color, pal.status_ok, pal.status_ok}
                     when "warn"
                       {pal.surface_color, pal.status_warn, pal.status_warn}
                     when "danger"
                       {pal.surface_color, pal.status_danger, pal.status_danger}
                     when "info"
                       {pal.surface_color, pal.status_info, pal.status_info}
                     when "inverted"
                       {pal.border_color, pal.bg_color, pal.border_color}
                     else
                       {pal.surface_color, pal.text_color, pal.border_color}
                     end

        add_theme_stylebox_override("panel", Core::StyleBoxFactory.flat(bg, bd, 1, 0, bd, 6, 2))
        if tr = @icon_rect
          if !@icon_key.empty? && (tex = Core::AssetLoader.icon(@icon_key, 11))
            tr.set_texture(tex)
            tr.set_modulate(fg)
            tr.set_visible(true)
          else
            tr.set_visible(false)
          end
        end
        if lbl = @text_lbl
          lbl.set_text(@badge_text)
          lbl.add_theme_color_override("font_color", fg)
        end
      end
    end

    # Callout / Alert block with 4px left accent bar (`.solvin-callout`).
    @[Tool]
    node SolvinCallout < Godot::PanelContainer do
      @title_lbl : Godot::Label? = nil
      @body_lbl : Godot::Label? = nil
      @icon_rect : Godot::TextureRect? = nil
      @kind : String = "info"
      @icon_key : String = "circle-info"
      @built : Bool = false
      @sub_id : UInt64 = 0_u64

      def _ready : Void
        ensure_built!
        refresh_style!
        @sub_id = Core::PaletteCatalog.subscribe { |_p| refresh_style! }
      end

      def _exit_tree : Void
        Core::PaletteCatalog.unsubscribe(@sub_id) if @sub_id != 0_u64
      end

      def configure!(title : String, message : String, kind_val : String = "info", icon_name : String = "") : Void
        ensure_built!
        @kind = kind_val
        @icon_key = if !icon_name.empty?
                      icon_name
                    else
                      case kind_val
                      when "ok"     then "circle-check"
                      when "warn"   then "triangle-exclamation"
                      when "danger" then "circle-xmark"
                      else               "circle-info"
                      end
                    end
        @title_lbl.try(&.set_text(title))
        @body_lbl.try(&.set_text(message))
        refresh_style!
      end

      private def ensure_built! : Void
        return if @built
        @built = true
        set_h_size_flags(SIZE_EXPAND_FILL)
        vb = Godot.create(Godot::VBoxContainer)
        vb.add_theme_constant_override("separation", 4_i64)
        add_child(vb)

        hdr = Godot.create(Godot::HBoxContainer)
        hdr.add_theme_constant_override("separation", 6_i64)
        vb.add_child(hdr)

        tr = Godot.create(Godot::TextureRect)
        tr.set_custom_minimum_size(Godot::Vector2.new(13.0_f32, 13.0_f32))
        tr.set_expand_mode(1_i64)
        tr.set_stretch_mode(5_i64)
        hdr.add_child(tr)
        @icon_rect = tr

        tl = Godot.create(Godot::Label)
        if fm = Core::AssetLoader.font_mono
          tl.add_theme_font_override("font", fm)
        end
        tl.add_theme_font_size_override("font_size", 11_i64)
        hdr.add_child(tl)
        @title_lbl = tl

        bl = Godot.create(Godot::Label)
        bl.set_autowrap_mode(2_i64)
        bl.add_theme_font_size_override("font_size", 12_i64)
        vb.add_child(bl)
        @body_lbl = bl
      end

      def refresh_style! : Void
        ensure_built!
        pal = Core::PaletteCatalog.current
        acc = case @kind
              when "ok"     then pal.status_ok
              when "warn"   then pal.status_warn
              when "danger" then pal.status_danger
              else               pal.border_active
              end
        add_theme_stylebox_override("panel", Core::StyleBoxFactory.sided(pal.surface_color, acc, 4, 1, 1, 1, 10, 8))
        if tr = @icon_rect
          if tex = Core::AssetLoader.icon(@icon_key, 13)
            tr.set_texture(tex)
            tr.set_modulate(acc)
          end
        end
        @title_lbl.try(&.add_theme_color_override("font_color", acc))
        @body_lbl.try(&.add_theme_color_override("font_color", pal.text_color))
      end
    end

    # Telemetry & Status Strip (`.stats-strip`).
    @[Tool]
    node SolvinStatsStrip < Godot::PanelContainer do
      @left_lbl : Godot::Label? = nil
      @right_lbl : Godot::Label? = nil
      @hbox : Godot::HBoxContainer? = nil
      @built : Bool = false
      @sub_id : UInt64 = 0_u64

      def _ready : Void
        ensure_built!
        refresh_style!
        @sub_id = Core::PaletteCatalog.subscribe { |_p| refresh_style! }
      end

      def _exit_tree : Void
        Core::PaletteCatalog.unsubscribe(@sub_id) if @sub_id != 0_u64
      end

      def set_left_text!(txt : String) : Void
        ensure_built!
        @left_lbl.try(&.set_text(txt))
      end

      def set_right_text!(txt : String) : Void
        ensure_built!
        @right_lbl.try(&.set_text(txt))
      end

      def left_label : Godot::Label
        ensure_built!
        @left_lbl.not_nil!
      end

      def right_label : Godot::Label
        ensure_built!
        @right_lbl.not_nil!
      end

      private def ensure_built! : Void
        return if @built
        @built = true
        set_h_size_flags(SIZE_EXPAND_FILL)
        hb = Godot.create(Godot::HBoxContainer)
        hb.add_theme_constant_override("separation", 16_i64)
        add_child(hb)
        @hbox = hb

        ll = Godot.create(Godot::Label)
        ll.set_h_size_flags(SIZE_EXPAND_FILL)
        ll.set_text_overrun_behavior(3_i64)
        if fm = Core::AssetLoader.font_mono
          ll.add_theme_font_override("font", fm)
        end
        ll.add_theme_font_size_override("font_size", 11_i64)
        hb.add_child(ll)
        @left_lbl = ll

        rl = Godot.create(Godot::Label)
        if fm = Core::AssetLoader.font_mono
          rl.add_theme_font_override("font", fm)
        end
        rl.add_theme_font_size_override("font_size", 11_i64)
        hb.add_child(rl)
        @right_lbl = rl
      end

      def refresh_style! : Void
        ensure_built!
        pal = Core::PaletteCatalog.current
        add_theme_stylebox_override("panel", Core::StyleBoxFactory.surface_strip(pal, 10, 4))
        @left_lbl.try(&.add_theme_color_override("font_color", pal.text_color))
        @right_lbl.try(&.add_theme_color_override("font_color", pal.text_dim))
      end
    end
  end
end
