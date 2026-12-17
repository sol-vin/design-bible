module DesignBible
  module Nodes
    # Authentic `sol.vin` Retro OS Window (`.terminal-window` / `.solvin-window`)
    # with functional bracketed FontAwesome `[-]`, `[maximize/restore]`, and `[X]` buttons,
    # hover active-border highlighting, vertical & 38px sidebar-rail minimize modes,
    # workspace/viewport maximize, close-to-restore-chip support, and snap-back dragging.
    @[Tool]
    node SolvinWindow < Godot::PanelContainer do
      @[Export]
      property window_title : String = "SOL.VIN // WINDOW"

      @[Export]
      property icon_key : String = "folder"

      @[Export]
      property minimizable : Bool = true

      @[Export]
      property maximizable : Bool = true

      @[Export]
      property closable : Bool = true

      # "vertical" collapses height to titlebar; "rail" collapses horizontal sidebars to a 38px vertical strip
      @[Export]
      property collapse_mode : String = "vertical"

      @[Export]
      property draggable_snapback : Bool = false

      signal window_minimized(is_minimized : Bool)
      signal window_maximized(is_maximized : Bool)
      signal window_closed
      signal window_restored

      @outer_vbox : Godot::VBoxContainer? = nil
      @header_panel : Godot::PanelContainer? = nil
      @header_hbox : Godot::HBoxContainer? = nil
      @title_icon : Godot::TextureRect? = nil
      @title_lbl : Godot::Label? = nil
      @header_actions : Godot::HBoxContainer? = nil
      @controls_hbox : Godot::HBoxContainer? = nil
      @min_btn : Godot::Button? = nil
      @max_btn : Godot::Button? = nil
      @close_btn : Godot::Button? = nil
      @body_margin : Godot::MarginContainer? = nil
      @body_vbox : Godot::VBoxContainer? = nil

      # Compact 38px rail bar shown when `collapse_mode == "rail"` and `@is_minimized == true`
      @rail_panel : Godot::PanelContainer? = nil
      @rail_vbox : Godot::VBoxContainer? = nil
      @rail_expand_btn : Godot::Button? = nil
      @rail_icon : Godot::TextureRect? = nil
      @rail_lbl : Godot::Label? = nil
      @configured_collapse_mode : String = ""

      @is_minimized : Bool = false
      @is_maximized : Bool = false
      @is_closed : Bool = false
      @hovered : Bool = false
      @saved_min_size : Godot::Vector2 = Godot::Vector2.new(0.0_f32, 0.0_f32)
      @saved_h_flags : Int64 = SIZE_FILL
      @saved_v_flags : Int64 = SIZE_EXPAND_FILL

      # Optional snap-back drag state
      @dragging : Bool = false
      @drag_origin_pos : Godot::Vector2 = Godot::Vector2.new(0.0_f32, 0.0_f32)
      @drag_start_mouse : Godot::Vector2 = Godot::Vector2.new(0.0_f32, 0.0_f32)
      @snapping_back : Bool = false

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

      def _process(delta : Float64) : Void
        if @snapping_back
          cur = get_position
          nx = cur.x + (@drag_origin_pos.x - cur.x) * Math.min(1.0_f32, (delta * 14.0).to_f32)
          ny = cur.y + (@drag_origin_pos.y - cur.y) * Math.min(1.0_f32, (delta * 14.0).to_f32)
          if (nx - @drag_origin_pos.x).abs < 0.5_f32 && (ny - @drag_origin_pos.y).abs < 0.5_f32
            set_position(@drag_origin_pos)
            @snapping_back = false
          else
            set_position(Godot::Vector2.new(nx, ny))
          end
        end
      end

      def configure!(
        title : String,
        icon_name : String = "folder",
        expand_h : Bool = true,
        expand_v : Bool = true,
        min_w : Float32 = 0.0_f32,
        min_h : Float32 = 0.0_f32,
        body_pad : Int32 = 10,
        collapse : String = "vertical",
        can_min : Bool = true,
        can_max : Bool = true,
        can_close : Bool = true,
      ) : Void
        @window_title = title
        @icon_key = icon_name
        @collapse_mode = collapse
        @configured_collapse_mode = collapse
        @minimizable = can_min
        @maximizable = can_max
        @closable = can_close
        @saved_h_flags = expand_h ? SIZE_EXPAND_FILL : SIZE_FILL
        @saved_v_flags = expand_v ? SIZE_EXPAND_FILL : SIZE_FILL
        @saved_min_size = Godot::Vector2.new(min_w, min_h)

        ensure_built!
        set_h_size_flags(@saved_h_flags)
        set_v_size_flags(@saved_v_flags)
        if min_w > 0.0_f32 || min_h > 0.0_f32
          set_custom_minimum_size(@saved_min_size)
        end

        if bm = @body_margin
          bm.add_theme_constant_override("margin_left", body_pad.to_i64)
          bm.add_theme_constant_override("margin_right", body_pad.to_i64)
          bm.add_theme_constant_override("margin_top", body_pad.to_i64)
          bm.add_theme_constant_override("margin_bottom", body_pad.to_i64)
        end

        @title_lbl.try(&.set_text(title))
        @rail_lbl.try(&.set_text(short_rail_title(title)))
        @min_btn.try(&.set_visible(can_min))
        @max_btn.try(&.set_visible(can_max))
        @close_btn.try(&.set_visible(can_close))
        refresh_style!
      end

      def set_title!(new_title : String) : Void
        @window_title = new_title
        ensure_built!
        @title_lbl.try(&.set_text(new_title))
        @rail_lbl.try(&.set_text(short_rail_title(new_title)))
      end

      def title_label : Godot::Label
        ensure_built!
        @title_lbl.not_nil!
      end

      def body : Godot::VBoxContainer
        ensure_built!
        @body_vbox.not_nil!
      end

      def header_actions : Godot::HBoxContainer
        ensure_built!
        @header_actions.not_nil!
      end

      def minimized? : Bool
        @is_minimized
      end

      def maximized? : Bool
        @is_maximized
      end

      def closed? : Bool
        @is_closed
      end

      def toggle_minimize! : Void
        ensure_built!
        if @is_maximized
          set_maximized_state!(false, emit_sig: true)
        end
        @is_minimized = !@is_minimized
        apply_collapse_layout!
        window_minimized.emit(@is_minimized)
      end

      def toggle_maximize! : Void
        ensure_built!
        if @is_minimized
          @is_minimized = false
          apply_collapse_layout!
        end
        set_maximized_state!(!@is_maximized, emit_sig: true)
      end

      def set_maximized_state!(max_state : Bool, emit_sig : Bool = false) : Void
        @is_maximized = max_state
        if max_state
          set_h_size_flags(SIZE_EXPAND_FILL)
          set_v_size_flags(SIZE_EXPAND_FILL)
        else
          set_h_size_flags(@saved_h_flags)
          set_v_size_flags(@saved_v_flags)
          set_custom_minimum_size(@saved_min_size)
        end
        update_control_icons!
        refresh_style!
        window_maximized.emit(@is_maximized) if emit_sig
      end

      def close_window! : Void
        ensure_built!
        if @is_maximized
          set_maximized_state!(false, emit_sig: false)
        end
        @is_closed = true
        set_visible(false)
        window_closed.emit
      end

      def restore_window! : Void
        ensure_built!
        @is_closed = false
        if @is_minimized
          @is_minimized = false
          apply_collapse_layout!
        end
        set_visible(true)
        window_restored.emit
      end

      private def effective_collapse_mode : String
        @configured_collapse_mode.empty? ? @collapse_mode : @configured_collapse_mode
      end

      private def apply_collapse_layout! : Void
        if @is_minimized
          if effective_collapse_mode == "rail"
            @outer_vbox.try(&.set_visible(false))
            @rail_panel.try(&.set_visible(true))
            set_h_size_flags(SIZE_FILL)
            set_custom_minimum_size(Godot::Vector2.new(38.0_f32, @saved_min_size.y))
          else
            @body_margin.try(&.set_visible(false))
            set_v_size_flags(SIZE_FILL)
            set_custom_minimum_size(Godot::Vector2.new(@saved_min_size.x, 0.0_f32))
          end
        else
          @rail_panel.try(&.set_visible(false))
          @outer_vbox.try(&.set_visible(true))
          @body_margin.try(&.set_visible(true))
          set_h_size_flags(@is_maximized ? SIZE_EXPAND_FILL : @saved_h_flags)
          set_v_size_flags(@is_maximized ? SIZE_EXPAND_FILL : @saved_v_flags)
          set_custom_minimum_size(@saved_min_size)
        end
        update_control_icons!
        refresh_style!
      end

      private def short_rail_title(t : String) : String
        clean = t.split("//").first.strip
        chars = clean.upcase.chars.first(18)
        chars.map(&.to_s).join("\n")
      end

      private def ensure_built! : Void
        return if @built
        @built = true

        on mouse_entered do
          @hovered = true
          refresh_style!
        end
        on mouse_exited do
          @hovered = false
          refresh_style!
        end

        # 1. Standard Window Stack (`@outer_vbox`)
        ov = Godot.create(Godot::VBoxContainer)
        ov.set_h_size_flags(SIZE_EXPAND_FILL)
        ov.set_v_size_flags(SIZE_EXPAND_FILL)
        ov.add_theme_constant_override("separation", 0_i64)
        add_child(ov)
        @outer_vbox = ov

        hdr = Godot.create(Godot::PanelContainer)
        on hdr.gui_input do |ev|
          handle_header_gui_input!(ev)
        end
        ov.add_child(hdr)
        @header_panel = hdr

        hh = Godot.create(Godot::HBoxContainer)
        hh.add_theme_constant_override("separation", 6_i64)
        hdr.add_child(hh)
        @header_hbox = hh

        ti = Godot.create(Godot::TextureRect)
        ti.set_custom_minimum_size(Godot::Vector2.new(14.0_f32, 14.0_f32))
        ti.set_expand_mode(1_i64)
        ti.set_stretch_mode(5_i64)
        hh.add_child(ti)
        @title_icon = ti

        tl = Godot.create(Godot::Label)
        tl.set_text(@window_title)
        tl.set_h_size_flags(SIZE_EXPAND_FILL)
        tl.set_text_overrun_behavior(3_i64)
        if fm = Core::AssetLoader.font_mono
          tl.add_theme_font_override("font", fm)
        end
        tl.add_theme_font_size_override("font_size", 12_i64)
        hh.add_child(tl)
        @title_lbl = tl

        ha = Godot.create(Godot::HBoxContainer)
        ha.add_theme_constant_override("separation", 4_i64)
        hh.add_child(ha)
        @header_actions = ha

        ch = Godot.create(Godot::HBoxContainer)
        ch.add_theme_constant_override("separation", 3_i64)
        hh.add_child(ch)
        @controls_hbox = ch

        min_b = make_chrome_btn(ch, "minus", "Minimize / Collapse Window")
        on min_b.pressed do
          toggle_minimize!
        end
        @min_btn = min_b

        max_b = make_chrome_btn(ch, "window-maximize", "Maximize / Restore Window")
        on max_b.pressed do
          toggle_maximize!
        end
        @max_btn = max_b

        cls_b = make_chrome_btn(ch, "xmark", "Close Window")
        on cls_b.pressed do
          close_window!
        end
        @close_btn = cls_b

        bm = Godot.create(Godot::MarginContainer)
        bm.set_h_size_flags(SIZE_EXPAND_FILL)
        bm.set_v_size_flags(SIZE_EXPAND_FILL)
        bm.add_theme_constant_override("margin_left", 10_i64)
        bm.add_theme_constant_override("margin_right", 10_i64)
        bm.add_theme_constant_override("margin_top", 10_i64)
        bm.add_theme_constant_override("margin_bottom", 10_i64)
        ov.add_child(bm)
        @body_margin = bm

        bv = Godot.create(Godot::VBoxContainer)
        bv.set_h_size_flags(SIZE_EXPAND_FILL)
        bv.set_v_size_flags(SIZE_EXPAND_FILL)
        bv.add_theme_constant_override("separation", 8_i64)
        bm.add_child(bv)
        @body_vbox = bv

        # 2. Collapsed 38px Vertical Sidebar Rail (`@rail_panel` -> `@rail_vbox`)
        rp = Godot.create(Godot::PanelContainer)
        rp.set_h_size_flags(SIZE_EXPAND_FILL)
        rp.set_v_size_flags(SIZE_EXPAND_FILL)
        rp.set_visible(false)
        add_child(rp)
        @rail_panel = rp

        rv = Godot.create(Godot::VBoxContainer)
        rv.set_v_size_flags(SIZE_EXPAND_FILL)
        rv.add_theme_constant_override("separation", 8_i64)
        rp.add_child(rv)
        @rail_vbox = rv

        exp_b = make_chrome_btn(rv, "plus", "Expand Sidebar Pane")
        on exp_b.pressed do
          toggle_minimize!
        end
        @rail_expand_btn = exp_b

        ri_center = Godot.create(Godot::HBoxContainer)
        ri_center.set_alignment(1_i64)
        rv.add_child(ri_center)
        ri = Godot.create(Godot::TextureRect)
        ri.set_custom_minimum_size(Godot::Vector2.new(14.0_f32, 14.0_f32))
        ri.set_expand_mode(1_i64)
        ri.set_stretch_mode(5_i64)
        ri_center.add_child(ri)
        @rail_icon = ri

        rl = Godot.create(Godot::Label)
        rl.set_text(short_rail_title(@window_title))
        rl.set_horizontal_alignment(1_i64)
        if fm = Core::AssetLoader.font_mono
          rl.add_theme_font_override("font", fm)
        end
        rl.add_theme_font_size_override("font_size", 10_i64)
        rv.add_child(rl)
        @rail_lbl = rl
      end

      private def make_chrome_btn(parent : Godot::Node, icon_name : String, tip : String) : Godot::Button
        b = Godot.create(Godot::Button)
        b.set_theme_type_variation("SolvinWindowChromeButton")
        b.set_tooltip_text(tip)
        if tex = Core::AssetLoader.icon(icon_name, 11)
          b.set_button_icon(tex)
          b.set_text("")
        else
          b.set_text("[#{icon_name[0]}]")
        end
        parent.add_child(b)
        b
      end

      private def handle_header_gui_input!(event : Godot::InputEvent?) : Void
        return unless ev = event
        if mb = ev.as?(Godot::InputEventMouseButton)
          if mb.get_button_index.value == 1
            if mb.is_double_click && @maximizable
              toggle_maximize!
              return
            end
            if @draggable_snapback
              if mb.is_pressed
                @snapping_back = false
                @dragging = true
                @drag_origin_pos = get_position
                @drag_start_mouse = get_global_mouse_position
              elsif @dragging
                @dragging = false
                @snapping_back = true
              end
            end
          end
        elsif ev.is_a?(Godot::InputEventMouseMotion) && @dragging && @draggable_snapback
          cur_m = get_global_mouse_position
          d = cur_m - @drag_start_mouse
          set_position(Godot::Vector2.new(@drag_origin_pos.x + d.x, @drag_origin_pos.y + d.y))
        end
      end

      private def update_control_icons! : Void
        if mb = @min_btn
          ic = @is_minimized ? "plus" : "minus"
          if tex = Core::AssetLoader.icon(ic, 11)
            mb.set_button_icon(tex)
          end
        end
        if xb = @max_btn
          ic = @is_maximized ? "window-restore" : "window-maximize"
          if tex = Core::AssetLoader.icon(ic, 11)
            xb.set_button_icon(tex)
          end
        end
      end

      def refresh_style! : Void
        ensure_built!
        pal = Core::PaletteCatalog.current
        if @is_minimized && effective_collapse_mode == "rail"
          rail_fill = @hovered ? pal.border_active : pal.border_color
          add_theme_stylebox_override("panel", Core::StyleBoxFactory.flat(rail_fill, pal.border_active, 2, 3, pal.shadow_color, 0, 0))
        else
          add_theme_stylebox_override("panel", Core::StyleBoxFactory.window_panel(pal, @hovered, 5))
        end

        @header_panel.try(&.add_theme_stylebox_override("panel", Core::StyleBoxFactory.window_header(pal, @hovered)))
        @rail_panel.try(&.add_theme_stylebox_override("panel", Core::StyleBoxFactory.flat(@hovered ? pal.border_active : pal.border_color, pal.border_active, 0, 0, pal.shadow_color, 4, 6)))
        @title_lbl.try(&.add_theme_color_override("font_color", pal.bg_color))
        @rail_lbl.try(&.add_theme_color_override("font_color", pal.bg_color))

        if tex = Core::AssetLoader.icon(@icon_key, 14)
          @title_icon.try do |ti|
            ti.set_texture(tex)
            ti.set_modulate(pal.bg_color)
          end
          @rail_icon.try do |ri|
            ri.set_texture(tex)
            ri.set_modulate(pal.bg_color)
          end
        end

        [@min_btn, @max_btn, @close_btn, @rail_expand_btn].each do |btn_opt|
          if b = btn_opt
            wc_norm = Core::StyleBoxFactory.empty(4, 2)
            wc_hov = Core::StyleBoxFactory.flat(pal.bg_color, pal.bg_color, 0, 0, pal.shadow_color, 4, 2)
            b.add_theme_stylebox_override("normal", wc_norm)
            b.add_theme_stylebox_override("focus", wc_norm)
            b.add_theme_stylebox_override("hover", wc_hov)
            b.add_theme_stylebox_override("pressed", wc_hov)
            b.add_theme_color_override("icon_normal_color", pal.bg_color)
            b.add_theme_color_override("icon_focus_color", pal.bg_color)
            b.add_theme_color_override("icon_hover_color", pal.border_active)
            b.add_theme_color_override("icon_pressed_color", pal.border_active)
          end
        end
        update_control_icons!
      end
    end

    # Multi-Pane Workspace Coordinator (`SolvinWorkspace`)
    # Manages docked `SolvinWindow` siblings: handles single-pane Maximize/Restore across the
    # workspace and renders an automatic top `CLOSED PANES // CLICK TO RESTORE:` chip strip!
    @[Tool]
    node SolvinWorkspace < Godot::VBoxContainer do
      @restore_panel : Godot::PanelContainer? = nil
      @restore_flow : Godot::HFlowContainer? = nil
      @panes_hbox : Godot::HBoxContainer? = nil
      @panes : Array(SolvinWindow) = [] of SolvinWindow
      @built : Bool = false
      @syncing : Bool = false
      @sub_id : UInt64 = 0_u64

      def _ready : Void
        ensure_built!
        refresh_style!
        @sub_id = Core::PaletteCatalog.subscribe { |_p| refresh_style! }
      end

      def _exit_tree : Void
        Core::PaletteCatalog.unsubscribe(@sub_id) if @sub_id != 0_u64
      end

      def panes_container : Godot::HBoxContainer
        ensure_built!
        @panes_hbox.not_nil!
      end

      def add_window!(win : SolvinWindow) : SolvinWindow
        ensure_built!
        @panes_hbox.not_nil!.add_child(win)
        @panes << win

        win_ref = win
        on win_ref.window_maximized do |is_max|
          next if @syncing
          handle_child_maximize!(win_ref, is_max)
        end
        on win_ref.window_closed do
          next if @syncing
          sync_workspace_visibility!
        end
        on win_ref.window_restored do
          next if @syncing
          sync_workspace_visibility!
        end
        win
      end

      def reset_all_panes! : Void
        @syncing = true
        @panes.each do |w|
          w.set_maximized_state!(false, emit_sig: false) if w.maximized?
          w.restore_window! if w.closed?
          w.toggle_minimize! if w.minimized?
        end
        @syncing = false
        sync_workspace_visibility!
      end

      private def handle_child_maximize!(target : SolvinWindow, is_max : Bool) : Void
        @syncing = true
        if is_max
          @panes.each do |w|
            if w != target && w.maximized?
              w.set_maximized_state!(false, emit_sig: false)
            end
          end
        end
        @syncing = false
        sync_workspace_visibility!
      end

      private def sync_workspace_visibility! : Void
        ensure_built!
        max_win = @panes.find { |w| w.maximized? && !w.closed? }
        closed_wins = @panes.select(&.closed?)

        @panes.each do |w|
          if w.closed?
            w.set_visible(false)
          elsif mw = max_win
            w.set_visible(w == mw)
          else
            w.set_visible(true)
          end
        end

        if rp = @restore_panel
          rp.set_visible(!closed_wins.empty?)
        end
        if rf = @restore_flow
          while rf.get_child_count > 0
            ch = rf.get_child(0)
            rf.remove_child(ch)
            ch.queue_free
          end

          unless closed_wins.empty?
            pal = Core::PaletteCatalog.current
            lbl = Godot.create(Godot::Label)
            lbl.set_text("CLOSED PANES // RESTORE:")
            if fm = Core::AssetLoader.font_mono
              lbl.add_theme_font_override("font", fm)
            end
            lbl.add_theme_font_size_override("font_size", 11_i64)
            lbl.add_theme_color_override("font_color", pal.text_dim)
            rf.add_child(lbl)

            closed_wins.each do |cw|
              cw_ref = cw
              chip = Godot.create(SolvinButton)
              rf.add_child(chip)
              chip.configure!("+ #{cw_ref.window_title}", cw_ref.icon_key, "Restore #{cw_ref.window_title} pane")
              on chip.pressed do
                cw_ref.restore_window!
              end
            end
          end
        end
      end

      private def ensure_built! : Void
        return if @built
        @built = true
        set_h_size_flags(SIZE_EXPAND_FILL)
        set_v_size_flags(SIZE_EXPAND_FILL)
        add_theme_constant_override("separation", 8_i64)

        rp = Godot.create(Godot::PanelContainer)
        rp.set_visible(false)
        add_child(rp)
        @restore_panel = rp

        rf = Godot.create(Godot::HFlowContainer)
        rf.add_theme_constant_override("h_separation", 6_i64)
        rf.add_theme_constant_override("v_separation", 4_i64)
        rp.add_child(rf)
        @restore_flow = rf

        ph = Godot.create(Godot::HBoxContainer)
        ph.set_h_size_flags(SIZE_EXPAND_FILL)
        ph.set_v_size_flags(SIZE_EXPAND_FILL)
        ph.add_theme_constant_override("separation", 14_i64)
        add_child(ph)
        @panes_hbox = ph
      end

      def refresh_style! : Void
        ensure_built!
        pal = Core::PaletteCatalog.current
        @restore_panel.try(&.add_theme_stylebox_override("panel", Core::StyleBoxFactory.surface_strip(pal, 8, 4)))
        sync_workspace_visibility!
      end
    end
  end
end
