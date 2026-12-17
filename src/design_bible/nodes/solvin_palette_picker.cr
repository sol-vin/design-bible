module DesignBible
  module Nodes
    # Searchable 102-Palette Catalog Modal (`SolvinPaletteModal`) matching `sol.vin`'s
    # `#palette-picker-modal-overlay` with 5-color swatch cards, `[RANDOM PALETTE]`, and `[WARM PAPER]`.
    @[Tool]
    node SolvinPaletteModal < Godot::PanelContainer do
      signal palette_selected(palette_id : String)

      @window : SolvinWindow? = nil
      @search_input : SolvinLineInput? = nil
      @grid_scroll : Godot::ScrollContainer? = nil
      @grid : Godot::GridContainer? = nil
      @search_query : String = ""
      @built : Bool = false
      @sub_id : UInt64 = 0_u64

      def _ready : Void
        ensure_built!
        refresh_style!
        @sub_id = Core::PaletteCatalog.subscribe do |_p|
          refresh_style!
          populate_grid! if is_visible
        end
      end

      def _exit_tree : Void
        Core::PaletteCatalog.unsubscribe(@sub_id) if @sub_id != 0_u64
      end

      def open_modal! : Void
        ensure_built!
        @window.try(&.restore_window!)
        set_visible(true)
        center_in_viewport!
        populate_grid!
      end

      def close_modal! : Void
        set_visible(false)
      end

      def center_in_viewport! : Void
        vp = get_viewport_rect.size
        if vp.x > 100.0_f32 && vp.y > 100.0_f32
          w = Math.min(860.0_f32, vp.x - 40.0_f32)
          h = Math.min(560.0_f32, vp.y - 40.0_f32)
          set_custom_minimum_size(Godot::Vector2.new(w, h))
          set_size(Godot::Vector2.new(w, h))
          set_position(Godot::Vector2.new((vp.x - w) * 0.5_f32, (vp.y - h) * 0.5_f32))
        end
      end

      private def ensure_built! : Void
        return if @built
        @built = true
        set_visible(false)
        set_z_index(200_i64)
        set_custom_minimum_size(Godot::Vector2.new(840.0_f32, 540.0_f32))

        win = Godot.create(SolvinWindow)
        add_child(win)
        win.configure!(
          title: "THEME // PALETTE CATALOG (#{Core::PaletteCatalog.size} PALETTES)",
          icon_name: "palette",
          expand_h: true,
          expand_v: true,
          can_min: false,
          can_max: false,
          can_close: true
        )
        on win.window_closed do
          close_modal!
        end
        @window = win

        body = win.body

        top_bar = Godot.create(Godot::HBoxContainer)
        top_bar.add_theme_constant_override("separation", 8_i64)
        body.add_child(top_bar)

        s_in = Godot.create(SolvinLineInput)
        s_in.set_h_size_flags(SIZE_EXPAND_FILL)
        top_bar.add_child(s_in)
        s_in.configure!("Search 102 palettes (Warm Paper, Vampire Count, Monokai, GameStation, Amigo...)", "", "magnifying-glass", true)
        on s_in.text_changed do |q|
          @search_query = q
          populate_grid!
        end
        @search_input = s_in

        rnd_btn = Godot.create(SolvinButton)
        top_bar.add_child(rnd_btn)
        rnd_btn.configure!("Random Palette", "dice", "Pick a random sol.vin palette")
        on rnd_btn.pressed do
          chosen = Core::PaletteCatalog.random!(notify: true)
          palette_selected.emit(chosen.id)
        end

        rst_btn = Godot.create(SolvinButton)
        top_bar.add_child(rst_btn)
        rst_btn.configure!("Warm Paper", "rotate-right", "Reset to Warm Paper (Default)")
        on rst_btn.pressed do
          chosen = Core::PaletteCatalog.reset_default!(notify: true)
          palette_selected.emit(chosen.id)
        end

        sc = Godot.create(Godot::ScrollContainer)
        sc.set_h_size_flags(SIZE_EXPAND_FILL)
        sc.set_v_size_flags(SIZE_EXPAND_FILL)
        sc.set_horizontal_scroll_mode(0_i64)
        body.add_child(sc)
        @grid_scroll = sc

        gr = Godot.create(Godot::GridContainer)
        gr.set_columns(3_i64)
        gr.set_h_size_flags(SIZE_EXPAND_FILL)
        gr.add_theme_constant_override("h_separation", 8_i64)
        gr.add_theme_constant_override("v_separation", 8_i64)
        sc.add_child(gr)
        @grid = gr
      end

      def populate_grid! : Void
        gr = @grid
        return unless gr
        while gr.get_child_count > 0
          ch = gr.get_child(0)
          gr.remove_child(ch)
          ch.queue_free
        end

        q = @search_query.strip.downcase
        cur_id = Core::PaletteCatalog.current.id

        Core::PaletteCatalog.palettes.each do |p|
          if !q.empty?
            next unless p.name.downcase.includes?(q) || p.id.downcase.includes?(q)
          end

          is_sel = (p.id == cur_id)
          card = Godot.create(Godot::PanelContainer)
          card.set_h_size_flags(SIZE_EXPAND_FILL)
          bd_w = is_sel ? 2 : 1
          bd_c = is_sel ? p.border_active : p.border_color
          card.add_theme_stylebox_override("panel", Core::StyleBoxFactory.flat(p.bg_window, bd_c, bd_w, 2, p.shadow_color, 8, 6))

          vb = Godot.create(Godot::VBoxContainer)
          vb.add_theme_constant_override("separation", 5_i64)
          card.add_child(vb)

          p_id = p.id
          sel_btn = Godot.create(Godot::Button)
          sel_btn.set_text("#{is_sel ? "* " : ""}#{p.name}")
          sel_btn.set_text_alignment(0_i64)
          sel_btn.set_text_overrun_behavior(3_i64)
          sel_btn.set_h_size_flags(SIZE_EXPAND_FILL)
          btn_sb = Core::StyleBoxFactory.flat(is_sel ? p.border_color : p.bg_window, p.border_color, 1, 0, p.shadow_color, 6, 3)
          btn_hov = Core::StyleBoxFactory.flat(p.border_active, p.border_active, 1, 0, p.shadow_color, 6, 3)
          sel_btn.add_theme_stylebox_override("normal", btn_sb)
          sel_btn.add_theme_stylebox_override("focus", btn_sb)
          sel_btn.add_theme_stylebox_override("hover", btn_hov)
          sel_btn.add_theme_stylebox_override("pressed", btn_hov)
          fg_norm = is_sel ? p.bg_color : p.text_color
          sel_btn.add_theme_color_override("font_color", fg_norm)
          sel_btn.add_theme_color_override("font_focus_color", fg_norm)
          sel_btn.add_theme_color_override("font_hover_color", p.bg_color)
          sel_btn.add_theme_color_override("font_pressed_color", p.bg_color)
          if fm = Core::AssetLoader.font_mono
            sel_btn.add_theme_font_override("font", fm)
          end
          sel_btn.add_theme_font_size_override("font_size", 11_i64)
          on sel_btn.pressed do
            chosen = Core::PaletteCatalog.select_by_id!(p_id, notify: true)
            palette_selected.emit(chosen.id)
          end
          vb.add_child(sel_btn)

          # 5-Color Swatch Strip
          sw_row = Godot.create(Godot::HBoxContainer)
          sw_row.add_theme_constant_override("separation", 2_i64)
          vb.add_child(sw_row)

          [p.bg_color, p.bg_window, p.border_color, p.accent_color, p.accent_secondary].each do |col|
            cr = Godot.create(Godot::ColorRect)
            cr.set_color(col)
            cr.set_h_size_flags(SIZE_EXPAND_FILL)
            cr.set_custom_minimum_size(Godot::Vector2.new(12.0_f32, 12.0_f32))
            sw_row.add_child(cr)
          end

          gr.add_child(card)
        end
      end

      def refresh_style! : Void
        ensure_built!
        add_theme_stylebox_override("panel", Core::StyleBoxFactory.empty(0, 0))
      end
    end

    # Compact Header `[ PALETTE: <Name> ]` Trigger + `[Catalog]` Modal Opener (`SolvinPaletteButton`).
    @[Tool]
    node SolvinPaletteButton < Godot::HBoxContainer do
      signal palette_changed(palette_id : String)

      @cycle_btn : SolvinButton? = nil
      @catalog_btn : SolvinButton? = nil
      @modal : SolvinPaletteModal? = nil
      @built : Bool = false
      @sub_id : UInt64 = 0_u64

      def _ready : Void
        ensure_built!
        refresh_label!
        @sub_id = Core::PaletteCatalog.subscribe { |_p| refresh_label! }
      end

      def _exit_tree : Void
        Core::PaletteCatalog.unsubscribe(@sub_id) if @sub_id != 0_u64
      end

      def bind_modal!(modal_node : SolvinPaletteModal) : Void
        @modal = modal_node
        on modal_node.palette_selected do |pid|
          palette_changed.emit(pid)
        end
      end

      def refresh_label! : Void
        ensure_built!
        cur = Core::PaletteCatalog.current
        @cycle_btn.try(&.set_text("[ PALETTE: #{cur.name} ]"))
      end

      private def ensure_built! : Void
        return if @built
        @built = true
        add_theme_constant_override("separation", 6_i64)

        cb = Godot.create(SolvinButton)
        add_child(cb)
        cb.configure!(
          "[ PALETTE: #{Core::PaletteCatalog.current.name} ]",
          "palette",
          "Left-click: Next Palette | Right-click: Previous Palette"
        )
        on cb.pressed do
          chosen = Core::PaletteCatalog.next!(notify: true)
          palette_changed.emit(chosen.id)
        end
        on cb.gui_input do |ev|
          if (mb = ev.try(&.as?(Godot::InputEventMouseButton))) && mb.get_button_index.value == 2 && mb.is_pressed
            chosen = Core::PaletteCatalog.prev!(notify: true)
            palette_changed.emit(chosen.id)
          end
        end
        @cycle_btn = cb

        cat_b = Godot.create(SolvinButton)
        add_child(cat_b)
        cat_b.configure!("Catalog (#{Core::PaletteCatalog.size})", "table-cells", "Open searchable 102-palette visual catalog")
        on cat_b.pressed do
          @modal.try(&.open_modal!)
        end
        @catalog_btn = cat_b
      end
    end
  end
end
