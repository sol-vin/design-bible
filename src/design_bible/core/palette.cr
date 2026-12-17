module DesignBible
  module Core
    struct Palette
      getter record : PaletteRecord
      getter id : String
      getter name : String
      getter bg_color : Godot::Color
      getter bg_window : Godot::Color
      getter surface_color : Godot::Color
      getter code_bg : Godot::Color
      getter text_color : Godot::Color
      getter text_dim : Godot::Color
      getter link_color : Godot::Color
      getter border_color : Godot::Color
      getter border_active : Godot::Color
      getter accent_color : Godot::Color
      getter accent_secondary : Godot::Color
      getter accent_tertiary : Godot::Color
      getter accent_quaternary : Godot::Color
      getter shadow_color : Godot::Color
      getter cube : Godot::Color
      getter cube_hover : Godot::Color
      getter status_ok : Godot::Color
      getter status_warn : Godot::Color
      getter status_danger : Godot::Color
      getter status_info : Godot::Color

      def initialize(@record : PaletteRecord)
        @id = @record.id
        @name = @record.name
        @bg_color = Palette.parse_color(@record.bg_color)
        @bg_window = Palette.parse_color(@record.bg_window)
        @surface_color = Palette.parse_color(@record.surface_color)
        @code_bg = Palette.parse_color(@record.code_bg)
        @text_color = Palette.parse_color(@record.text_color)
        @text_dim = Palette.parse_color(@record.text_dim)
        @link_color = Palette.parse_color(@record.link_color)
        @border_color = Palette.parse_color(@record.border_color)
        @border_active = Palette.parse_color(@record.border_active)
        @accent_color = Palette.parse_color(@record.accent_color)
        @accent_secondary = Palette.parse_color(@record.accent_secondary)
        @accent_tertiary = Palette.parse_color(@record.accent_tertiary)
        @accent_quaternary = Palette.parse_color(@record.accent_quaternary)
        @shadow_color = Palette.parse_color(@record.shadow_color)
        @cube = Palette.parse_color(@record.cube)
        @cube_hover = Palette.parse_color(@record.cube_hover)
        @status_ok = Palette.parse_color(@record.status_ok)
        @status_warn = Palette.parse_color(@record.status_warn)
        @status_danger = Palette.parse_color(@record.status_danger)
        @status_info = Palette.parse_color(@record.status_info)
      end

      def dark? : Bool
        @record.dark?
      end

      def self.parse_color(hex_str : String) : Godot::Color
        r, g, b, a = PaletteData.hex_to_rgba_u8(hex_str)
        Godot::Color.new(r / 255.0_f32, g / 255.0_f32, b / 255.0_f32, a / 255.0_f32)
      end

      def self.with_alpha(c : Godot::Color, alpha : Float32) : Godot::Color
        Godot::Color.new(c.r, c.g, c.b, alpha)
      end

      def license_badge_colors(license : String) : Tuple(Godot::Color, Godot::Color, Godot::Color)
        bg_h, fg_h, bd_h = PaletteData.license_badge_hex(@record, license)
        {Palette.parse_color(bg_h), Palette.parse_color(fg_h), Palette.parse_color(bd_h)}
      end
    end

    module PaletteCatalog
      @@palettes : Array(Palette) = [] of Palette
      @@current_index : Int32 = 0
      @@listeners : Hash(UInt64, Proc(Palette, Nil)) = {} of UInt64 => Proc(Palette, Nil)
      @@next_listener_id : UInt64 = 1_u64

      def self.ensure_loaded!(custom_json : String? = nil) : Void
        return if !@@palettes.empty? && custom_json.nil?
        records = PaletteData.parse_all(custom_json)
        @@palettes = records.map { |rec| Palette.new(rec) }
        @@current_index = @@current_index.clamp(0, Math.max(0, @@palettes.size - 1))
      end

      def self.init!(preferred_id : String = "warm_paper", custom_json : String? = nil) : Palette
        @@palettes.clear if custom_json
        ensure_loaded!(custom_json)
        select_by_id!(preferred_id, notify: false)
      end

      def self.palettes : Array(Palette)
        ensure_loaded!
        @@palettes
      end

      def self.size : Int32
        palettes.size
      end

      def self.current_index : Int32
        ensure_loaded!
        @@current_index
      end

      def self.current : Palette
        ensure_loaded!
        @@palettes[@@current_index]
      end

      def self.find_by_id(id : String) : Palette?
        norm = id.strip.downcase
        palettes.find { |p| p.id.downcase == norm || p.name.downcase == norm }
      end

      def self.select_by_index!(idx : Int32, notify : Bool = true) : Palette
        ensure_loaded!
        len = @@palettes.size
        @@current_index = ((idx % len) + len) % len
        chosen = @@palettes[@@current_index]
        broadcast!(chosen) if notify
        chosen
      end

      def self.select_by_id!(id : String, notify : Bool = true) : Palette
        ensure_loaded!
        norm = id.strip.downcase
        if idx = @@palettes.index { |p| p.id.downcase == norm || p.name.downcase == norm }
          select_by_index!(idx, notify)
        else
          select_by_index!(@@current_index, notify)
        end
      end

      def self.next!(notify : Bool = true) : Palette
        select_by_index!(@@current_index + 1, notify)
      end

      def self.prev!(notify : Bool = true) : Palette
        select_by_index!(@@current_index - 1, notify)
      end

      def self.random!(notify : Bool = true) : Palette
        ensure_loaded!
        return current if @@palettes.size < 2
        nxt = @@current_index
        while nxt == @@current_index
          nxt = Random.rand(@@palettes.size)
        end
        select_by_index!(nxt, notify)
      end

      def self.reset_default!(notify : Bool = true) : Palette
        select_by_id!("warm_paper", notify)
      end

      def self.subscribe(&block : Palette -> Nil) : UInt64
        lid = @@next_listener_id
        @@next_listener_id += 1_u64
        @@listeners[lid] = block
        lid
      end

      def self.unsubscribe(listener_id : UInt64) : Void
        @@listeners.delete(listener_id)
      end

      private def self.broadcast!(pal : Palette) : Void
        dead = [] of UInt64
        @@listeners.each do |lid, cb|
          begin
            cb.call(pal)
          rescue
            dead << lid
          end
        end
        dead.each { |lid| @@listeners.delete(lid) }
      end
    end
  end
end
