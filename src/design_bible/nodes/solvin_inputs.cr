module DesignBible
  module Nodes
    # Brutalist single-line input box (`.solvin-input-wrap`) with leading FontAwesome SVG icon,
    # inner `Godot::LineEdit`, active `2px` focus shadow, and built-in `[X]` clear button.
    @[Tool]
    node SolvinLineInput < Godot::PanelContainer do
      @[Export]
      property placeholder_text : String = ""

      @[Export]
      property icon_key : String = ""

      @[Export]
      property show_clear_button : Bool = true

      signal text_changed(new_text : String)
      signal text_submitted(submitted_text : String)
      signal cleared

      @icon_rect : Godot::TextureRect? = nil
      @line_edit : Godot::LineEdit? = nil
      @clear_btn : Godot::Button? = nil
      @focused : Bool = false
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

      def configure!(placeholder : String = "", initial_text : String = "", icon_name : String = "", clearable : Bool = true) : Void
        @placeholder_text = placeholder
        @icon_key = icon_name
        @show_clear_button = clearable
        ensure_built!
        if le = @line_edit
          le.set_placeholder(placeholder)
          le.set_text(initial_text)
        end
        sync_clear_visibility!
        refresh_style!
      end

      def get_text : String
        ensure_built!
        @line_edit.try(&.get_text) || ""
      end

      def set_text(val : String) : Void
        ensure_built!
        @line_edit.try(&.set_text(val))
        sync_clear_visibility!
      end

      def set_placeholder(val : String) : Void
        @placeholder_text = val
        ensure_built!
        @line_edit.try(&.set_placeholder(val))
      end

      def set_editable(ed : Bool) : Void
        ensure_built!
        @line_edit.try(&.set_editable(ed))
      end

      def inner_line_edit : Godot::LineEdit
        ensure_built!
        @line_edit.not_nil!
      end

      private def ensure_built! : Void
        return if @built
        @built = true

        hb = Godot.create(Godot::HBoxContainer)
        hb.add_theme_constant_override("separation", 6_i64)
        add_child(hb)

        ic = Godot.create(Godot::TextureRect)
        ic.set_custom_minimum_size(Godot::Vector2.new(13.0_f32, 13.0_f32))
        ic.set_expand_mode(1_i64)
        ic.set_stretch_mode(5_i64)
        ic.set_visible(false)
        hb.add_child(ic)
        @icon_rect = ic

        le = Godot.create(Godot::LineEdit)
        le.set_h_size_flags(SIZE_EXPAND_FILL)
        le.set_placeholder(@placeholder_text)
        if fm = Core::AssetLoader.font_mono
          le.add_theme_font_override("font", fm)
        end
        le.add_theme_font_size_override("font_size", 12_i64)
        empty_sb = Core::StyleBoxFactory.empty(2, 3)
        le.add_theme_stylebox_override("normal", empty_sb)
        le.add_theme_stylebox_override("focus", empty_sb)
        le.add_theme_stylebox_override("read_only", empty_sb)

        on le.focus_entered do
          @focused = true
          refresh_style!
        end
        on le.focus_exited do
          @focused = false
          refresh_style!
        end
        on le.text_changed do |txt|
          sync_clear_visibility!
          text_changed.emit(txt)
        end
        on le.text_submitted do |txt|
          text_submitted.emit(txt)
        end
        hb.add_child(le)
        @line_edit = le

        cb = Godot.create(Godot::Button)
        cb.set_flat(true)
        cb.set_tooltip_text("Clear input")
        if x_tex = Core::AssetLoader.icon("xmark", 12)
          cb.set_button_icon(x_tex)
        else
          cb.set_text("x")
        end
        on cb.pressed do
          if l = @line_edit
            l.set_text("")
            sync_clear_visibility!
            text_changed.emit("")
            cleared.emit
            l.grab_focus
          end
        end
        hb.add_child(cb)
        @clear_btn = cb
        sync_clear_visibility!
      end

      private def sync_clear_visibility! : Void
        if cb = @clear_btn
          has_txt = !(@line_edit.try(&.get_text) || "").empty?
          cb.set_visible(@show_clear_button && has_txt)
        end
      end

      def refresh_style! : Void
        ensure_built!
        pal = Core::PaletteCatalog.current
        box = if @focused
                Core::StyleBoxFactory.flat(pal.code_bg, pal.border_active, 2, 2, pal.border_active, 6, 2)
              else
                Core::StyleBoxFactory.flat(pal.code_bg, pal.border_color, 1, 0, pal.shadow_color, 7, 3)
              end
        add_theme_stylebox_override("panel", box)

        if ic = @icon_rect
          if !@icon_key.empty? && (tex = Core::AssetLoader.icon(@icon_key, 13))
            ic.set_texture(tex)
            ic.set_modulate(@focused ? pal.border_active : pal.text_dim)
            ic.set_visible(true)
          else
            ic.set_visible(false)
          end
        end

        if le = @line_edit
          le.add_theme_color_override("font_color", pal.text_color)
          le.add_theme_color_override("font_placeholder_color", pal.text_dim)
          le.add_theme_color_override("caret_color", pal.border_active)
          le.add_theme_color_override("selection_color", Core::Palette.with_alpha(pal.accent_color, 0.30_f32))
        end

        if cb = @clear_btn
          cb.add_theme_color_override("icon_normal_color", pal.text_dim)
          cb.add_theme_color_override("icon_hover_color", pal.border_active)
        end
      end
    end

    # Multi-line retro text/markdown/code box (`.solvin-textarea-box`) with optional `.code-lang`
    # top header strip, live line/word metrics, `[Wrap]` toggle, and `[Copy]` clipboard button.
    @[Tool]
    node SolvinTextBox < Godot::PanelContainer do
      @[Export]
      property lang_badge : String = ""

      @[Export]
      property show_toolbar : Bool = true

      @[Export]
      property editable_text : Bool = true

      signal text_changed

      @toolbar_panel : Godot::PanelContainer? = nil
      @lang_panel : Godot::PanelContainer? = nil
      @lang_lbl : Godot::Label? = nil
      @metrics_lbl : Godot::Label? = nil
      @wrap_cb : Godot::CheckBox? = nil
      @copy_btn : SolvinButton? = nil
      @text_edit : Godot::TextEdit? = nil
      @action_slot : Godot::HBoxContainer? = nil
      @focused : Bool = false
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

      def configure!(
        initial_text : String = "",
        placeholder : String = "",
        lang : String = "",
        editable : Bool = true,
        toolbar : Bool = true,
        wrap : Bool = true,
        min_height : Float32 = 120.0_f32,
      ) : Void
        @lang_badge = lang
        @editable_text = editable
        @show_toolbar = toolbar
        ensure_built!
        @toolbar_panel.try(&.set_visible(toolbar))
        if lp = @lang_panel
          lp.set_visible(!lang.empty?)
          @lang_lbl.try(&.set_text(lang))
        end
        if te = @text_edit
          te.set_editable(editable)
          te.set_placeholder(placeholder) unless placeholder.empty?
          te.set_line_wrapping_mode(wrap ? 1_i64 : 0_i64)
          te.set_custom_minimum_size(Godot::Vector2.new(0.0_f32, min_height))
          te.set_text(initial_text)
        end
        @wrap_cb.try(&.set_pressed(wrap))
        refresh_metrics!
        refresh_style!
      end

      def set_lang_badge!(lang : String) : Void
        @lang_badge = lang
        ensure_built!
        if lp = @lang_panel
          lp.set_visible(!lang.empty?)
          @lang_lbl.try(&.set_text(lang))
        end
      end

      def get_text : String
        ensure_built!
        @text_edit.try(&.get_text) || ""
      end

      def set_text(val : String) : Void
        ensure_built!
        @text_edit.try(&.set_text(val))
        refresh_metrics!
      end

      def set_placeholder(val : String) : Void
        ensure_built!
        @text_edit.try(&.set_placeholder(val))
      end

      def set_editable(ed : Bool) : Void
        @editable_text = ed
        ensure_built!
        @text_edit.try(&.set_editable(ed))
      end

      def inner_text_edit : Godot::TextEdit
        ensure_built!
        @text_edit.not_nil!
      end

      def toolbar_actions : Godot::HBoxContainer
        ensure_built!
        @action_slot.not_nil!
      end

      private def ensure_built! : Void
        return if @built
        @built = true

        vb = Godot.create(Godot::VBoxContainer)
        vb.set_h_size_flags(SIZE_EXPAND_FILL)
        vb.set_v_size_flags(SIZE_EXPAND_FILL)
        vb.add_theme_constant_override("separation", 0_i64)
        add_child(vb)

        tb_panel = Godot.create(Godot::PanelContainer)
        tb_panel.set_visible(@show_toolbar)
        vb.add_child(tb_panel)
        @toolbar_panel = tb_panel

        tb_hb = Godot.create(Godot::HBoxContainer)
        tb_hb.add_theme_constant_override("separation", 6_i64)
        tb_panel.add_child(tb_hb)

        lp = Godot.create(Godot::PanelContainer)
        lp.set_visible(!@lang_badge.empty?)
        tb_hb.add_child(lp)
        @lang_panel = lp

        ll = Godot.create(Godot::Label)
        ll.set_text(@lang_badge)
        if fm = Core::AssetLoader.font_mono
          ll.add_theme_font_override("font", fm)
        end
        ll.add_theme_font_size_override("font_size", 10_i64)
        lp.add_child(ll)
        @lang_lbl = ll

        ml = Godot.create(Godot::Label)
        ml.set_h_size_flags(SIZE_EXPAND_FILL)
        ml.set_text_overrun_behavior(3_i64)
        if fm = Core::AssetLoader.font_mono
          ml.add_theme_font_override("font", fm)
        end
        ml.add_theme_font_size_override("font_size", 10_i64)
        tb_hb.add_child(ml)
        @metrics_lbl = ml

        slot = Godot.create(Godot::HBoxContainer)
        slot.add_theme_constant_override("separation", 4_i64)
        tb_hb.add_child(slot)
        @action_slot = slot

        wcb = Godot.create(Godot::CheckBox)
        wcb.set_text("Wrap")
        wcb.set_pressed(true)
        on wcb.toggled do |st|
          @text_edit.try(&.set_line_wrapping_mode(st ? 1_i64 : 0_i64))
        end
        tb_hb.add_child(wcb)
        @wrap_cb = wcb

        cp_btn = Godot.create(SolvinButton)
        tb_hb.add_child(cp_btn)
        cp_btn.configure!("Copy", "copy", "Copy contents to system clipboard")
        on cp_btn.pressed do
          copy_to_clipboard!
        end
        @copy_btn = cp_btn

        te = Godot.create(Godot::TextEdit)
        te.set_h_size_flags(SIZE_EXPAND_FILL)
        te.set_v_size_flags(SIZE_EXPAND_FILL)
        te.set_editable(@editable_text)
        te.set_line_wrapping_mode(1_i64)
        te.set_custom_minimum_size(Godot::Vector2.new(0.0_f32, 90.0_f32))
        if fm = Core::AssetLoader.font_mono
          te.add_theme_font_override("font", fm)
        end
        te.add_theme_font_size_override("font_size", 12_i64)
        empty_pad = Core::StyleBoxFactory.empty(8, 6)
        te.add_theme_stylebox_override("normal", empty_pad)
        te.add_theme_stylebox_override("focus", empty_pad)
        te.add_theme_stylebox_override("read_only", empty_pad)

        on te.focus_entered do
          @focused = true
          refresh_style!
        end
        on te.focus_exited do
          @focused = false
          refresh_style!
        end
        on te.text_changed do
          refresh_metrics!
          text_changed.emit
        end
        vb.add_child(te)
        @text_edit = te
        refresh_metrics!
      end

      private def copy_to_clipboard! : Void
        txt = get_text
        if !Godot::DisplayServer.singleton_ptr.null?
          ds = Godot::DisplayServer.new(Godot::DisplayServer.singleton_ptr)
          ds.call("clipboard_set", txt) rescue nil
        end
        @copy_btn.try(&.set_text("Copied"))
      rescue
      end

      def refresh_metrics! : Void
        return unless ml = @metrics_lbl
        txt = @text_edit.try(&.get_text) || ""
        lines = txt.empty? ? 0 : txt.lines.size
        words = txt.strip.empty? ? 0 : txt.split(/\s+/).reject(&.empty?).size
        ml.set_text("  #{lines} lines | #{words} words")
      end

      def refresh_style! : Void
        ensure_built!
        pal = Core::PaletteCatalog.current
        outer = if @focused
                  Core::StyleBoxFactory.flat(pal.code_bg, pal.border_active, 2, 2, pal.border_active, 0, 0)
                else
                  Core::StyleBoxFactory.flat(pal.code_bg, pal.border_color, 1, 0, pal.shadow_color, 0, 0)
                end
        add_theme_stylebox_override("panel", outer)

        if tbp = @toolbar_panel
          tbp.add_theme_stylebox_override("panel", Core::StyleBoxFactory.sided(pal.surface_color, pal.border_color, 0, 0, 0, 1, 4, 3))
        end
        if lp = @lang_panel
          lp.add_theme_stylebox_override("panel", Core::StyleBoxFactory.flat(pal.accent_quaternary, pal.border_color, 0, 0, pal.shadow_color, 8, 3))
        end
        @lang_lbl.try(&.add_theme_color_override("font_color", pal.bg_window))
        @metrics_lbl.try(&.add_theme_color_override("font_color", pal.text_dim))

        if te = @text_edit
          te.add_theme_color_override("font_color", pal.text_color)
          te.add_theme_color_override("font_readonly_color", pal.text_color)
          te.add_theme_color_override("font_placeholder_color", pal.text_dim)
          te.add_theme_color_override("caret_color", pal.border_active)
          te.add_theme_color_override("selection_color", Core::Palette.with_alpha(pal.accent_color, 0.30_f32))
        end
      end
    end

    # Authentic `sol.vin` `.nav-bar-container` tab strip + switched content stack.
    @[Tool]
    node SolvinTabs < Godot::VBoxContainer do
      signal tab_changed(tab_id : String)

      @nav_panel : Godot::PanelContainer? = nil
      @tabs_hbox : Godot::HBoxContainer? = nil
      @content_stack : Godot::VBoxContainer? = nil
      @tab_buttons : Hash(String, SolvinButton) = {} of String => SolvinButton
      @tab_panes : Hash(String, Godot::Control) = {} of String => Godot::Control
      @active_tab : String = ""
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

      def add_tab!(id : String, label : String, icon_name : String = "") : Godot::VBoxContainer
        ensure_built!
        btn = Godot.create(SolvinButton)
        @tabs_hbox.not_nil!.add_child(btn)
        btn.configure!(label, icon_name)
        id_copy = id
        on btn.pressed do
          select_tab!(id_copy)
        end
        @tab_buttons[id] = btn

        pane = Godot.create(Godot::VBoxContainer)
        pane.set_h_size_flags(SIZE_EXPAND_FILL)
        pane.set_v_size_flags(SIZE_EXPAND_FILL)
        pane.add_theme_constant_override("separation", 8_i64)
        @content_stack.not_nil!.add_child(pane)
        @tab_panes[id] = pane

        if @active_tab.empty?
          select_tab!(id, emit_sig: false)
        else
          pane.set_visible(false)
        end
        pane
      end

      def select_tab!(id : String, emit_sig : Bool = true) : Void
        return unless @tab_panes.has_key?(id)
        @active_tab = id
        @tab_buttons.each { |k, b| b.set_active!(k == id) }
        @tab_panes.each { |k, p| p.set_visible(k == id) }
        tab_changed.emit(id) if emit_sig
      end

      private def ensure_built! : Void
        return if @built
        @built = true
        set_h_size_flags(SIZE_EXPAND_FILL)
        set_v_size_flags(SIZE_EXPAND_FILL)
        add_theme_constant_override("separation", 10_i64)

        np = Godot.create(Godot::PanelContainer)
        add_child(np)
        @nav_panel = np

        hb = Godot.create(Godot::HBoxContainer)
        hb.add_theme_constant_override("separation", 6_i64)
        np.add_child(hb)
        @tabs_hbox = hb

        st = Godot.create(Godot::VBoxContainer)
        st.set_h_size_flags(SIZE_EXPAND_FILL)
        st.set_v_size_flags(SIZE_EXPAND_FILL)
        add_child(st)
        @content_stack = st
      end

      def refresh_style! : Void
        ensure_built!
        pal = Core::PaletteCatalog.current
        @nav_panel.try(&.add_theme_stylebox_override("panel", Core::StyleBoxFactory.flat(pal.bg_window, pal.border_color, 2, 4, pal.shadow_color, 8, 6)))
      end
    end
  end
end
