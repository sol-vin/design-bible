require "file_utils"

module DesignBible
  module Editor
    module EditorThemeBuilder
      # Builds a complete Godot 4.8 Editor Replacement `Godot::Theme` styled in the `sol.vin` Retro OS aesthetic.
      def self.build(pal : Core::Palette = Core::PaletteCatalog.current, embed_fonts : Bool = false) : Godot::Theme
        theme = Core::ThemeBuilder.build(pal, embed_fonts: embed_fonts)

        # ------------------------------------------------------------------
        # 1. Core `Editor` Theme Colors
        # ------------------------------------------------------------------
        theme.set_color("base_color", "Editor", pal.bg_window)
        theme.set_color("dark_color_1", "Editor", pal.bg_color)
        theme.set_color("dark_color_2", "Editor", pal.surface_color)
        theme.set_color("dark_color_3", "Editor", pal.code_bg)
        theme.set_color("contrast_color_1", "Editor", pal.border_color)
        theme.set_color("contrast_color_2", "Editor", pal.border_active)
        theme.set_color("accent_color", "Editor", pal.accent_color)
        theme.set_color("font_color", "Editor", pal.text_color)
        theme.set_color("font_focus_color", "Editor", pal.text_color)
        theme.set_color("font_hover_color", "Editor", pal.border_active)
        theme.set_color("font_pressed_color", "Editor", pal.bg_color)
        theme.set_color("font_disabled_color", "Editor", pal.text_dim)
        theme.set_color("readonly_font_color", "Editor", pal.text_dim)
        theme.set_color("highlighted_font_color", "Editor", pal.border_active)
        theme.set_color("prop_category", "Editor", pal.surface_color)
        theme.set_color("prop_section", "Editor", pal.surface_color)
        theme.set_color("prop_subsection", "Editor", pal.bg_window)
        theme.set_color("box_selection_fill_color", "Editor", Core::Palette.with_alpha(pal.accent_color, 0.22_f32))
        theme.set_color("box_selection_stroke_color", "Editor", pal.border_active)
        theme.set_color("success_color", "Editor", pal.status_ok)
        theme.set_color("warning_color", "Editor", pal.status_warn)
        theme.set_color("error_color", "Editor", pal.status_danger)

        # ------------------------------------------------------------------
        # 2. `EditorStyles` Structural Surfaces & Docks
        # ------------------------------------------------------------------
        bg_canvas = Core::StyleBoxFactory.flat(pal.bg_color, pal.border_color, 0, 0, pal.shadow_color, 6, 6)
        content_frame = Core::StyleBoxFactory.flat(pal.bg_window, pal.border_color, 2, 0, pal.shadow_color, 6, 6)
        fg_panel = Core::StyleBoxFactory.flat(pal.bg_window, pal.border_color, 1, 0, pal.shadow_color, 6, 6)
        menu_panel = Core::StyleBoxFactory.sided(pal.bg_window, pal.border_color, 0, 0, 0, 2, 6, 4)
        menu_hover = Core::StyleBoxFactory.flat(pal.border_color, pal.border_active, 1, 0, pal.shadow_color, 6, 4)
        launchpad = Core::StyleBoxFactory.flat(pal.bg_window, pal.border_color, 2, 2, pal.shadow_color, 6, 2)
        launchpad_movie = Core::StyleBoxFactory.flat(pal.surface_color, pal.border_active, 2, 2, pal.border_active, 6, 2)
        focus_ring = Core::StyleBoxFactory.flat(Core::Palette.with_alpha(pal.bg_window, 0.0_f32), pal.border_active, 2, 0, pal.shadow_color, 0, 0)
        bottom_panel = Core::StyleBoxFactory.flat(pal.bg_window, pal.border_color, 2, 3, pal.shadow_color, 6, 6)
        script_panel = Core::StyleBoxFactory.flat(pal.code_bg, pal.border_color, 1, 0, pal.shadow_color, 4, 4)

        theme.set_stylebox("Background", "EditorStyles", bg_canvas)
        theme.set_stylebox("Content", "EditorStyles", content_frame)
        theme.set_stylebox("PanelForeground", "EditorStyles", fg_panel)
        theme.set_stylebox("MenuPanel", "EditorStyles", menu_panel)
        theme.set_stylebox("MenuHover", "EditorStyles", menu_hover)
        theme.set_stylebox("LaunchPadNormal", "EditorStyles", launchpad)
        theme.set_stylebox("LaunchPadMovieMode", "EditorStyles", launchpad_movie)
        theme.set_stylebox("Focus", "EditorStyles", focus_ring)
        theme.set_stylebox("FocusViewport", "EditorStyles", focus_ring)
        theme.set_stylebox("BottomPanel", "EditorStyles", bottom_panel)
        theme.set_stylebox("ScriptEditorPanel", "EditorStyles", content_frame)
        theme.set_stylebox("ScriptEditor", "EditorStyles", script_panel)
        theme.set_stylebox("Information3dViewport", "EditorStyles", Core::StyleBoxFactory.flat(Core::Palette.with_alpha(pal.bg_window, 0.90_f32), pal.border_color, 1, 2, pal.shadow_color, 6, 4))

        # ------------------------------------------------------------------
        # 3. Top Workspace Buttons (`2D` | `3D` | `Script` | `Game` | `AssetLib` | `Crystal`)
        # ------------------------------------------------------------------
        ms_norm = Core::StyleBoxFactory.empty(10, 4)
        ms_hov = Core::StyleBoxFactory.flat(pal.surface_color, pal.border_active, 1, 0, pal.shadow_color, 10, 4)
        ms_sel = Core::StyleBoxFactory.flat(pal.border_color, pal.border_active, 1, 2, pal.border_active, 10, 4)

        theme.set_stylebox("normal", "MainScreenButton", ms_norm)
        theme.set_stylebox("normal_mirrored", "MainScreenButton", ms_norm)
        theme.set_stylebox("hover", "MainScreenButton", ms_hov)
        theme.set_stylebox("hover_mirrored", "MainScreenButton", ms_hov)
        theme.set_stylebox("pressed", "MainScreenButton", ms_sel)
        theme.set_stylebox("pressed_mirrored", "MainScreenButton", ms_sel)
        theme.set_stylebox("hover_pressed", "MainScreenButton", ms_sel)
        theme.set_color("font_color", "MainScreenButton", pal.text_color)
        theme.set_color("font_hover_color", "MainScreenButton", pal.border_active)
        theme.set_color("font_pressed_color", "MainScreenButton", pal.bg_color)
        theme.set_color("font_hover_pressed_color", "MainScreenButton", pal.bg_color)
        theme.set_color("icon_normal_color", "MainScreenButton", pal.text_color)
        theme.set_color("icon_hover_color", "MainScreenButton", pal.border_active)
        theme.set_color("icon_pressed_color", "MainScreenButton", pal.bg_color)
        theme.set_color("icon_hover_pressed_color", "MainScreenButton", pal.bg_color)

        # ------------------------------------------------------------------
        # 4. Flat Toolbar & Menu Buttons (`FlatButton`, `FlatMenuButton`, `MenuBar`, `EditorLogFilterButton`)
        # ------------------------------------------------------------------
        fl_norm = Core::StyleBoxFactory.empty(6, 4)
        fl_hov = Core::StyleBoxFactory.flat(pal.border_color, pal.border_active, 1, 0, pal.shadow_color, 6, 4)
        fl_press = Core::StyleBoxFactory.flat(pal.border_active, pal.border_active, 1, 0, pal.shadow_color, 6, 4)

        {"FlatButton", "FlatMenuButton", "MenuBar", "EditorLogFilterButton", "InspectorActionButton"}.each do |cls|
          theme.set_stylebox("normal", cls, fl_norm)
          theme.set_stylebox("hover", cls, fl_hov)
          theme.set_stylebox("pressed", cls, fl_press)
          theme.set_stylebox("hover_pressed", cls, fl_press)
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
        end

        # ------------------------------------------------------------------
        # 5. Dock Windows (`TabContainer`, `TabBar`) & Inspector Categories
        # ------------------------------------------------------------------
        dock_panel = Core::StyleBoxFactory.flat(pal.bg_window, pal.border_color, 2, 4, pal.shadow_color, 8, 8)
        dock_tab_sel = Core::StyleBoxFactory.flat(pal.border_color, pal.border_active, 1, 0, pal.shadow_color, 10, 5)
        dock_tab_unsel = Core::StyleBoxFactory.flat(pal.surface_color, pal.border_color, 1, 0, pal.shadow_color, 10, 5)
        dock_tab_hov = Core::StyleBoxFactory.flat(pal.bg_window, pal.border_active, 1, 0, pal.shadow_color, 10, 5)

        {"TabContainer", "TabBar"}.each do |cls|
          theme.set_stylebox("tab_selected", cls, dock_tab_sel)
          theme.set_stylebox("tab_unselected", cls, dock_tab_unsel)
          theme.set_stylebox("tab_hovered", cls, dock_tab_hov)
          theme.set_stylebox("tab_focus", cls, dock_tab_sel)
          theme.set_color("font_selected_color", cls, pal.bg_color)
          theme.set_color("font_unselected_color", cls, pal.text_color)
          theme.set_color("font_hovered_color", cls, pal.border_active)
          theme.set_color("icon_selected_color", cls, pal.bg_color)
          theme.set_color("icon_unselected_color", cls, pal.text_color)
          theme.set_color("icon_hovered_color", cls, pal.border_active)
        end
        theme.set_stylebox("panel", "TabContainer", dock_panel)
        theme.set_stylebox("tabbar_background", "TabContainer", Core::StyleBoxFactory.empty(0, 0))

        # Inspector category box: 4px left accent bar + 1px border on surface_color so Godot's text_color is 100% legible!
        insp_cat = Core::StyleBoxFactory.sided(pal.surface_color, pal.border_active, 4, 1, 1, 1, 8, 5)
        theme.set_stylebox("bg", "EditorInspectorCategory", insp_cat)
        theme.set_color("font_color", "EditorInspectorSection", pal.text_color)
        theme.set_color("property_color", "EditorProperty", pal.text_color)

        # SplitContainer grabber lines & GraphEdit
        theme.set_constant("separation", "HSplitContainer", 6_i64)
        theme.set_constant("separation", "VSplitContainer", 6_i64)
        theme.set_stylebox("panel", "GraphEdit", Core::StyleBoxFactory.flat(pal.code_bg, pal.border_color, 2, 0, pal.shadow_color, 4, 4))
        theme.set_color("grid_major", "GraphEdit", Core::Palette.with_alpha(pal.border_color, 0.25_f32))
        theme.set_color("grid_minor", "GraphEdit", Core::Palette.with_alpha(pal.border_color, 0.10_f32))

        theme
      end

      # Exports both `editor_themes/solvin_editor_<id>.tres` and `ui_themes/solvin_ui_<id>.tres`
      # for all 102 official `sol.vin` palettes into `dist_godot_dir`.
      def self.export_all_tres!(dist_godot_dir : String) : Int32
        ed_dir = File.join(dist_godot_dir, "editor_themes")
        ui_dir = File.join(dist_godot_dir, "ui_themes")
        FileUtils.mkdir_p(ed_dir)
        FileUtils.mkdir_p(ui_dir)

        exported = 0
        Core::PaletteCatalog.palettes.each do |pal|
          ed_theme = build(pal, embed_fonts: false)
          ed_path = File.join(ed_dir, "solvin_editor_#{pal.id}.tres").gsub('\\', '/')
          if Core::ThemeBuilder.save_tres!(ed_theme, ed_path)
            exported += 1
          end

          ui_theme = Core::ThemeBuilder.build(pal, embed_fonts: false)
          ui_path = File.join(ui_dir, "solvin_ui_#{pal.id}.tres").gsub('\\', '/')
          Core::ThemeBuilder.save_tres!(ui_theme, ui_path)
        end
        exported
      end

      # Applies `pal` live to the running Godot 4.8 Editor via `EditorInterface.get_editor_settings`!
      def self.apply_to_live_editor!(pal : Core::Palette, custom_theme_tres_path : String, fonts_dir : String = "") : Bool
        return false if Godot::EditorInterface.singleton_ptr.null?
        ed_iface = Godot::EditorInterface.new(Godot::EditorInterface.singleton_ptr)
        ed_settings = ed_iface.get_editor_settings
        return false if ed_settings.pointer.null?

        tres_norm = custom_theme_tres_path.gsub('\\', '/')
        ed_theme = build(pal, embed_fonts: false)
        Core::ThemeBuilder.save_tres!(ed_theme, tres_norm)

        ed_settings.call("set_setting", "interface/theme/follow_system_theme", false)
        ed_settings.call("set_setting", "interface/theme/use_system_accent_color", false)
        ed_settings.call("set_setting", "interface/theme/preset", "Custom")
        ed_settings.call("set_setting", "interface/theme/color_preset", "Custom") rescue nil
        ed_settings.call("set_setting", "interface/theme/base_color", pal.bg_window)
        ed_settings.call("set_setting", "interface/theme/accent_color", pal.accent_color)
        ed_settings.call("set_setting", "interface/theme/contrast", pal.dark? ? 0.25_f64 : -0.20_f64)
        ed_settings.call("set_setting", "interface/theme/border_size", 2_i64)
        ed_settings.call("set_setting", "interface/theme/corner_radius", 0_i64)
        ed_settings.call("set_setting", "interface/theme/draw_extra_borders", true)
        # 1 = Light icons/fonts (for dark backgrounds), 2 = Dark icons/fonts (for light backgrounds like Warm Paper)
        icon_mode = pal.dark? ? 2_i64 : 1_i64
        # Note: In Godot 4 EditorSettings `interface/theme/icon_and_font_color`: 0 = Auto, 1 = Dark, 2 = Light!
        # Setting 0 (Auto) lets Godot compute exact contrast against `base_color` automatically!
        ed_settings.call("set_setting", "interface/theme/icon_and_font_color", 0_i64)
        _ = icon_mode
        ed_settings.call("set_setting", "interface/theme/custom_theme", tres_norm)

        if !fonts_dir.empty? && Dir.exists?(fonts_dir)
          f_norm = fonts_dir.gsub('\\', '/')
          main_f = "#{f_norm}/Quicksand-500.ttf"
          bold_f = "#{f_norm}/Quicksand-700.ttf"
          code_f = "#{f_norm}/FiraCode-Regular.ttf"
          ed_settings.call("set_setting", "interface/editor/fonts/main_font", main_f) if File.file?(main_f)
          ed_settings.call("set_setting", "interface/editor/fonts/main_font_bold", bold_f) if File.file?(bold_f)
          ed_settings.call("set_setting", "interface/editor/fonts/code_font", code_f) if File.file?(code_f)
        end

        apply_syntax_colors!(ed_settings, pal)
        true
      rescue
        false
      end

      def self.apply_syntax_colors!(ed_settings : Godot::EditorSettings, pal : Core::Palette) : Void
        ed_settings.call("set_setting", "text_editor/theme/color_theme", "Custom")
        ed_settings.call("set_setting", "text_editor/theme/highlighting/background_color", pal.code_bg)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/text_color", pal.text_color)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/caret_color", pal.border_active)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/current_line_color", Core::Palette.with_alpha(pal.border_color, 0.10_f32))
        ed_settings.call("set_setting", "text_editor/theme/highlighting/selection_color", Core::Palette.with_alpha(pal.accent_color, 0.28_f32))
        ed_settings.call("set_setting", "text_editor/theme/highlighting/line_number_color", pal.text_dim)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/safe_line_number_color", pal.status_ok)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/comment_color", pal.text_dim)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/doc_comment_color", pal.accent_tertiary)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/keyword_color", pal.accent_color)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/control_flow_keyword_color", pal.border_active)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/function_color", pal.accent_secondary)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/member_variable_color", pal.text_color)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/string_color", pal.status_ok)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/number_color", pal.accent_tertiary)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/symbol_color", pal.border_color)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/engine_type_color", pal.accent_secondary)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/user_type_color", pal.accent_quaternary)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/base_type_color", pal.accent_color)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/warning_color", pal.status_warn)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/completion_background_color", pal.bg_window)
        ed_settings.call("set_setting", "text_editor/theme/highlighting/completion_selected_color", Core::Palette.with_alpha(pal.border_color, 0.25_f32))
        ed_settings.call("set_setting", "text_editor/theme/highlighting/completion_font_color", pal.text_color)
      rescue
      end
    end
  end
end
