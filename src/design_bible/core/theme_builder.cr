require "file_utils"

module DesignBible
  module Core
    module ThemeBuilder
      # Builds a comprehensive runtime Godot::Theme covering 30+ built-in Control classes
      # and canonical Solvin* theme type variations.
      def self.build(pal : Palette = PaletteCatalog.current, embed_fonts : Bool = true) : Godot::Theme
        theme = Godot.create(Godot::Theme)

        fb = embed_fonts ? AssetLoader.font_body : nil
        fm = embed_fonts ? AssetLoader.font_mono : nil

        if f = fb
          theme.set_default_font(f)
        end
        theme.set_default_font_size(14_i64)

        # ------------------------------------------------------------------
        # 1. Labels, RichTextLabel & Tooltips
        # ------------------------------------------------------------------
        theme.set_color("font_color", "Label", pal.text_color)
        theme.set_color("default_color", "RichTextLabel", pal.text_color)
        if f = fb
          theme.set_font("normal_font", "RichTextLabel", f)
        end
        if f = fm
          theme.set_font("mono_font", "RichTextLabel", f)
        end

        tip_box = StyleBoxFactory.flat(pal.border_color, pal.border_active, 2, 3, pal.shadow_color, 8, 5)
        theme.set_stylebox("panel", "TooltipPanel", tip_box)
        theme.set_color("font_color", "TooltipLabel", pal.bg_color)
        if f = fm
          theme.set_font("font", "TooltipLabel", f)
        end
        theme.set_font_size("font_size", "TooltipLabel", 11_i64)

        # ------------------------------------------------------------------
        # 2. Panels & Windows
        # ------------------------------------------------------------------
        panel_box = StyleBoxFactory.flat(pal.bg_window, pal.border_color, 1, 0, pal.shadow_color, 8, 8)
        theme.set_stylebox("panel", "Panel", panel_box)
        theme.set_stylebox("panel", "PanelContainer", panel_box)

        win_frame = StyleBoxFactory.flat(pal.bg_window, pal.border_color, 2, 6, pal.shadow_color, 10, 10)
        {"Window", "AcceptDialog", "ConfirmationDialog"}.each do |wcls|
          theme.set_stylebox("embedded_border", wcls, win_frame)
          theme.set_stylebox("panel", wcls, panel_box)
          theme.set_color("title_color", wcls, pal.text_color)
        end

        # ------------------------------------------------------------------
        # 3. Buttons, OptionButtons & MenuButtons (.export-btn / .solvin-btn)
        # ------------------------------------------------------------------
        btn_normal = StyleBoxFactory.flat(pal.bg_window, pal.border_color, 1, 2, pal.shadow_color, 8, 5)
        btn_hover = StyleBoxFactory.flat(pal.border_color, pal.border_active, 1, 2, pal.border_active, 8, 5)
        btn_pressed = StyleBoxFactory.flat(pal.border_active, pal.border_active, 1, 1, pal.border_active, 8, 5)
        btn_disabled = StyleBoxFactory.flat(pal.surface_color, pal.text_dim, 1, 0, pal.shadow_color, 8, 5)

        {"Button", "OptionButton", "MenuButton"}.each do |cls|
          theme.set_stylebox("normal", cls, btn_normal)
          theme.set_stylebox("hover", cls, btn_hover)
          theme.set_stylebox("pressed", cls, btn_pressed)
          theme.set_stylebox("hover_pressed", cls, btn_pressed)
          theme.set_stylebox("focus", cls, btn_normal)
          theme.set_stylebox("disabled", cls, btn_disabled)

          theme.set_color("font_color", cls, pal.text_color)
          theme.set_color("font_focus_color", cls, pal.text_color)
          theme.set_color("font_hover_color", cls, pal.bg_color)
          theme.set_color("font_pressed_color", cls, pal.bg_color)
          theme.set_color("font_hover_pressed_color", cls, pal.bg_color)
          theme.set_color("font_disabled_color", cls, pal.text_dim)

          theme.set_color("icon_normal_color", cls, pal.text_color)
          theme.set_color("icon_focus_color", cls, pal.text_color)
          theme.set_color("icon_hover_color", cls, pal.bg_color)
          theme.set_color("icon_pressed_color", cls, pal.bg_color)
          theme.set_color("icon_hover_pressed_color", cls, pal.bg_color)
          theme.set_color("icon_disabled_color", cls, pal.text_dim)

          theme.set_constant("h_separation", cls, 6_i64)
          if f = fm
            theme.set_font("font", cls, f)
          end
          theme.set_font_size("font_size", cls, 12_i64)
        end

        # ------------------------------------------------------------------
        # 4. CheckBox & CheckButton
        # ------------------------------------------------------------------
        cb_empty = StyleBoxFactory.empty(4, 2)
        {"CheckBox", "CheckButton"}.each do |cls|
          theme.set_stylebox("normal", cls, cb_empty)
          theme.set_stylebox("hover", cls, cb_empty)
          theme.set_stylebox("pressed", cls, cb_empty)
          theme.set_stylebox("hover_pressed", cls, cb_empty)
          theme.set_stylebox("focus", cls, cb_empty)
          theme.set_color("font_color", cls, pal.text_color)
          theme.set_color("font_focus_color", cls, pal.text_color)
          theme.set_color("font_hover_color", cls, pal.border_active)
          theme.set_color("font_pressed_color", cls, pal.text_color)
          theme.set_color("font_hover_pressed_color", cls, pal.border_active)
          theme.set_color("font_disabled_color", cls, pal.text_dim)
          if f = fm
            theme.set_font("font", cls, f)
          end
          theme.set_font_size("font_size", cls, 12_i64)
        end

        # ------------------------------------------------------------------
        # 5. PopupMenu & MenuBar
        # ------------------------------------------------------------------
        pop_panel = StyleBoxFactory.flat(pal.bg_window, pal.border_color, 2, 4, pal.shadow_color, 8, 6)
        pop_hover = StyleBoxFactory.flat(pal.border_color, pal.border_active, 0, 0, pal.border_active, 6, 4)
        theme.set_stylebox("panel", "PopupMenu", pop_panel)
        theme.set_stylebox("hover", "PopupMenu", pop_hover)
        theme.set_stylebox("separator", "PopupMenu", StyleBoxFactory.line(pal.border_color, 1, false))
        theme.set_color("font_color", "PopupMenu", pal.text_color)
        theme.set_color("font_hover_color", "PopupMenu", pal.bg_color)
        theme.set_color("font_disabled_color", "PopupMenu", pal.text_dim)
        theme.set_color("font_accelerator_color", "PopupMenu", pal.text_dim)
        if f = fm
          theme.set_font("font", "PopupMenu", f)
        end
        theme.set_font_size("font_size", "PopupMenu", 12_i64)

        # ------------------------------------------------------------------
        # 6. LineEdit, TextEdit, CodeEdit & SpinBox
        # ------------------------------------------------------------------
        inp_normal = StyleBoxFactory.flat(pal.code_bg, pal.border_color, 1, 0, pal.shadow_color, 8, 5)
        inp_focus = StyleBoxFactory.flat(pal.code_bg, pal.border_active, 2, 2, pal.border_active, 8, 5)
        inp_ro = StyleBoxFactory.flat(pal.surface_color, pal.border_color, 1, 0, pal.shadow_color, 8, 5)
        sel_col = Palette.with_alpha(pal.accent_color, 0.30_f32)

        {"LineEdit", "TextEdit", "CodeEdit"}.each do |cls|
          theme.set_stylebox("normal", cls, inp_normal)
          theme.set_stylebox("focus", cls, inp_focus)
          theme.set_stylebox("read_only", cls, inp_ro)
          theme.set_color("font_color", cls, pal.text_color)
          theme.set_color("font_readonly_color", cls, pal.text_color)
          theme.set_color("font_uneditable_color", cls, pal.text_color)
          theme.set_color("font_placeholder_color", cls, pal.text_dim)
          theme.set_color("caret_color", cls, pal.border_active)
          theme.set_color("selection_color", cls, sel_col)
          if f = fm
            theme.set_font("font", cls, f)
          end
          theme.set_font_size("font_size", cls, 12_i64)
        end
        theme.set_color("line_number_color", "CodeEdit", pal.text_dim)
        theme.set_color("current_line_color", "CodeEdit", Palette.with_alpha(pal.border_color, 0.10_f32))

        # ------------------------------------------------------------------
        # 7. TabBar & TabContainer
        # ------------------------------------------------------------------
        tab_sel = StyleBoxFactory.flat(pal.border_color, pal.border_color, 1, 0, pal.shadow_color, 10, 5)
        tab_unsel = StyleBoxFactory.flat(pal.surface_color, pal.border_color, 1, 0, pal.shadow_color, 10, 5)
        tab_hov = StyleBoxFactory.flat(pal.bg_window, pal.border_active, 1, 0, pal.shadow_color, 10, 5)
        tab_panel = StyleBoxFactory.flat(pal.bg_window, pal.border_color, 2, 4, pal.shadow_color, 10, 10)

        {"TabBar", "TabContainer"}.each do |cls|
          theme.set_stylebox("tab_selected", cls, tab_sel)
          theme.set_stylebox("tab_unselected", cls, tab_unsel)
          theme.set_stylebox("tab_hovered", cls, tab_hov)
          theme.set_stylebox("tab_focus", cls, tab_sel)
          theme.set_color("font_selected_color", cls, pal.bg_color)
          theme.set_color("font_unselected_color", cls, pal.text_color)
          theme.set_color("font_hovered_color", cls, pal.border_active)
          theme.set_color("font_disabled_color", cls, pal.text_dim)
          if f = fm
            theme.set_font("font", cls, f)
          end
          theme.set_font_size("font_size", cls, 12_i64)
        end
        theme.set_stylebox("panel", "TabContainer", tab_panel)

        # ------------------------------------------------------------------
        # 8. Tree & ItemList
        # ------------------------------------------------------------------
        tree_bg = StyleBoxFactory.flat(pal.bg_window, pal.border_color, 1, 0, pal.shadow_color, 6, 6)
        tree_sel = StyleBoxFactory.flat(pal.border_color, pal.border_active, 1, 0, pal.shadow_color, 4, 2)
        {"Tree", "ItemList"}.each do |cls|
          theme.set_stylebox("panel", cls, tree_bg)
          theme.set_stylebox("focus", cls, StyleBoxFactory.flat(pal.bg_window, pal.border_active, 2, 0, pal.shadow_color, 6, 6))
          theme.set_stylebox("selected", cls, tree_sel)
          theme.set_stylebox("selected_focus", cls, tree_sel)
          theme.set_color("font_color", cls, pal.text_color)
          theme.set_color("font_selected_color", cls, pal.bg_color)
          theme.set_color("guide_color", cls, Palette.with_alpha(pal.border_color, 0.22_f32))
        end

        # ------------------------------------------------------------------
        # 9. ScrollBars, Sliders, ProgressBar & Separators
        # ------------------------------------------------------------------
        sb_bg = StyleBoxFactory.flat(pal.surface_color, pal.border_color, 1, 0, pal.shadow_color, 3, 3)
        sb_grab = StyleBoxFactory.flat(pal.border_color, pal.border_color, 0, 0, pal.shadow_color, 3, 3)
        sb_grab_h = StyleBoxFactory.flat(pal.border_active, pal.border_active, 0, 0, pal.shadow_color, 3, 3)
        {"VScrollBar", "HScrollBar"}.each do |cls|
          theme.set_stylebox("scroll", cls, sb_bg)
          theme.set_stylebox("grabber", cls, sb_grab)
          theme.set_stylebox("grabber_highlight", cls, sb_grab_h)
          theme.set_stylebox("grabber_pressed", cls, sb_grab_h)
        end

        sl_bg = StyleBoxFactory.flat(pal.code_bg, pal.border_color, 1, 0, pal.shadow_color, 4, 3)
        sl_fill = StyleBoxFactory.flat(pal.border_active, pal.border_active, 0, 0, pal.shadow_color, 4, 3)
        {"HSlider", "VSlider"}.each do |cls|
          theme.set_stylebox("slider", cls, sl_bg)
          theme.set_stylebox("grabber_area", cls, sl_fill)
          theme.set_stylebox("grabber_area_highlight", cls, sl_fill)
        end

        theme.set_stylebox("background", "ProgressBar", sl_bg)
        theme.set_stylebox("fill", "ProgressBar", sl_fill)
        theme.set_color("font_color", "ProgressBar", pal.text_color)

        theme.set_stylebox("separator", "HSeparator", StyleBoxFactory.line(pal.border_color, 1, false))
        theme.set_stylebox("separator", "VSeparator", StyleBoxFactory.line(pal.border_color, 1, true))

        # ------------------------------------------------------------------
        # 10. Canonical Solvin* Theme Type Variations
        # ------------------------------------------------------------------
        theme.set_type_variation("SolvinPrimaryButton", "Button")
        prim_norm = StyleBoxFactory.active_button(pal)
        prim_hov = StyleBoxFactory.flat(pal.border_active, pal.border_active, 1, 2, pal.border_active, 8, 5)
        theme.set_stylebox("normal", "SolvinPrimaryButton", prim_norm)
        theme.set_stylebox("focus", "SolvinPrimaryButton", prim_norm)
        theme.set_stylebox("hover", "SolvinPrimaryButton", prim_hov)
        theme.set_stylebox("pressed", "SolvinPrimaryButton", prim_hov)
        theme.set_color("font_color", "SolvinPrimaryButton", pal.bg_color)
        theme.set_color("font_focus_color", "SolvinPrimaryButton", pal.bg_color)
        theme.set_color("font_hover_color", "SolvinPrimaryButton", pal.bg_color)
        theme.set_color("font_pressed_color", "SolvinPrimaryButton", pal.bg_color)
        theme.set_color("icon_normal_color", "SolvinPrimaryButton", pal.bg_color)
        theme.set_color("icon_focus_color", "SolvinPrimaryButton", pal.bg_color)
        theme.set_color("icon_hover_color", "SolvinPrimaryButton", pal.bg_color)
        theme.set_color("icon_pressed_color", "SolvinPrimaryButton", pal.bg_color)

        theme.set_type_variation("SolvinGhostButton", "Button")
        gh_norm = StyleBoxFactory.empty(6, 4)
        gh_hov = StyleBoxFactory.flat(pal.surface_color, pal.border_color, 1, 0, pal.shadow_color, 6, 4)
        theme.set_stylebox("normal", "SolvinGhostButton", gh_norm)
        theme.set_stylebox("focus", "SolvinGhostButton", gh_norm)
        theme.set_stylebox("hover", "SolvinGhostButton", gh_hov)
        theme.set_stylebox("pressed", "SolvinGhostButton", btn_pressed)
        theme.set_color("font_hover_color", "SolvinGhostButton", pal.text_color)
        theme.set_color("icon_hover_color", "SolvinGhostButton", pal.text_color)

        theme.set_type_variation("SolvinWindowChromeButton", "Button")
        wc_norm = StyleBoxFactory.empty(3, 1)
        wc_hov = StyleBoxFactory.flat(pal.bg_color, pal.bg_color, 0, 0, pal.shadow_color, 3, 1)
        theme.set_stylebox("normal", "SolvinWindowChromeButton", wc_norm)
        theme.set_stylebox("focus", "SolvinWindowChromeButton", wc_norm)
        theme.set_stylebox("hover", "SolvinWindowChromeButton", wc_hov)
        theme.set_stylebox("pressed", "SolvinWindowChromeButton", wc_hov)
        theme.set_color("font_color", "SolvinWindowChromeButton", pal.bg_color)
        theme.set_color("font_focus_color", "SolvinWindowChromeButton", pal.bg_color)
        theme.set_color("font_hover_color", "SolvinWindowChromeButton", pal.border_active)
        theme.set_color("font_pressed_color", "SolvinWindowChromeButton", pal.border_active)
        theme.set_color("icon_normal_color", "SolvinWindowChromeButton", pal.bg_color)
        theme.set_color("icon_focus_color", "SolvinWindowChromeButton", pal.bg_color)
        theme.set_color("icon_hover_color", "SolvinWindowChromeButton", pal.border_active)
        theme.set_color("icon_pressed_color", "SolvinWindowChromeButton", pal.border_active)

        theme.set_type_variation("SolvinSurfacePanel", "PanelContainer")
        theme.set_stylebox("panel", "SolvinSurfacePanel", StyleBoxFactory.surface_strip(pal, 10, 5))

        theme
      end

      def self.save_tres!(theme : Godot::Theme, output_path : String) : Bool
        FileUtils.mkdir_p(File.dirname(output_path)) unless output_path.starts_with?("res://") || output_path.starts_with?("user://")
        rs_ptr = ::Godot::Bridge.get_singleton("ResourceSaver")
        return false if rs_ptr.null?
        saver = ::Godot::ResourceSaver.new(rs_ptr)
        err = saver.save(theme, output_path, 0_i64)
        err.value == 0
      rescue
        false
      end
    end
  end
end
