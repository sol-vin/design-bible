module DesignBible
  module Core
    module StyleBoxFactory
      # Brutalist 0px-corner StyleBoxFlat with configurable border width and hard 45-degree offset shadow.
      def self.flat(
        bg : Godot::Color,
        border : Godot::Color,
        border_w : Int32 = 2,
        shadow_offset : Int32 = 0,
        shadow_col : Godot::Color = Godot::Color.new(0.0_f32, 0.0_f32, 0.0_f32, 1.0_f32),
        pad_x : Int32 = 8,
        pad_y : Int32 = 6,
      ) : Godot::StyleBoxFlat
        sb = Godot.create(Godot::StyleBoxFlat)
        sb.set_bg_color(bg)
        sb.set_border_color(border)
        sb.set_border_width_all(border_w.to_i64)
        sb.set_corner_radius_all(0_i64)
        if shadow_offset > 0
          sb.set_shadow_color(Godot::Color.new(shadow_col.r, shadow_col.g, shadow_col.b, 1.0_f32))
          sb.set_shadow_size(1_i64)
          sb.set_shadow_offset(Godot::Vector2.new(shadow_offset.to_f32, shadow_offset.to_f32))
        else
          sb.set_shadow_size(0_i64)
        end
        sb.set_content_margin(Godot::Side::Left, pad_x.to_f64)
        sb.set_content_margin(Godot::Side::Right, pad_x.to_f64)
        sb.set_content_margin(Godot::Side::Top, pad_y.to_f64)
        sb.set_content_margin(Godot::Side::Bottom, pad_y.to_f64)
        sb
      end

      # Asymmetric border StyleBoxFlat (e.g. callouts with 4px left accent border or bottom-bordered tabs)
      def self.sided(
        bg : Godot::Color,
        border : Godot::Color,
        left_w : Int32 = 0,
        top_w : Int32 = 0,
        right_w : Int32 = 0,
        bottom_w : Int32 = 0,
        pad_x : Int32 = 8,
        pad_y : Int32 = 6,
      ) : Godot::StyleBoxFlat
        sb = Godot.create(Godot::StyleBoxFlat)
        sb.set_bg_color(bg)
        sb.set_border_color(border)
        sb.set_border_width(Godot::Side::Left, left_w.to_i64)
        sb.set_border_width(Godot::Side::Top, top_w.to_i64)
        sb.set_border_width(Godot::Side::Right, right_w.to_i64)
        sb.set_border_width(Godot::Side::Bottom, bottom_w.to_i64)
        sb.set_corner_radius_all(0_i64)
        sb.set_shadow_size(0_i64)
        sb.set_content_margin(Godot::Side::Left, pad_x.to_f64)
        sb.set_content_margin(Godot::Side::Right, pad_x.to_f64)
        sb.set_content_margin(Godot::Side::Top, pad_y.to_f64)
        sb.set_content_margin(Godot::Side::Bottom, pad_y.to_f64)
        sb
      end

      def self.empty(pad_x : Int32 = 4, pad_y : Int32 = 2) : Godot::StyleBoxEmpty
        sb = Godot.create(Godot::StyleBoxEmpty)
        sb.set_content_margin(Godot::Side::Left, pad_x.to_f64)
        sb.set_content_margin(Godot::Side::Right, pad_x.to_f64)
        sb.set_content_margin(Godot::Side::Top, pad_y.to_f64)
        sb.set_content_margin(Godot::Side::Bottom, pad_y.to_f64)
        sb
      end

      def self.line(col : Godot::Color, thickness : Int32 = 1, vertical : Bool = false) : Godot::StyleBoxLine
        sb = Godot.create(Godot::StyleBoxLine)
        sb.set_color(col)
        sb.set_thickness(thickness.to_i64)
        sb.set_vertical(vertical)
        sb
      end

      def self.window_panel(pal : Palette = PaletteCatalog.current, hovered : Bool = false, shadow_px : Int32 = 5) : Godot::StyleBoxFlat
        bd = hovered ? pal.border_active : pal.border_color
        sh = hovered ? pal.border_active : pal.shadow_color
        flat(pal.bg_window, bd, 2, shadow_px, sh, 0, 0)
      end

      def self.window_header(pal : Palette = PaletteCatalog.current, hovered : Bool = false) : Godot::StyleBoxFlat
        fill = hovered ? pal.border_active : pal.border_color
        flat(fill, fill, 0, 0, fill, 10, 6)
      end

      def self.active_button(pal : Palette = PaletteCatalog.current) : Godot::StyleBoxFlat
        flat(pal.border_color, pal.border_active, 1, 2, pal.border_active, 8, 5)
      end

      def self.surface_strip(pal : Palette = PaletteCatalog.current, pad_x : Int32 = 10, pad_y : Int32 = 4) : Godot::StyleBoxFlat
        flat(pal.surface_color, pal.border_color, 1, 2, pal.shadow_color, pad_x, pad_y)
      end
    end
  end
end
