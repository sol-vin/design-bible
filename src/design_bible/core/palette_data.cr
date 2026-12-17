require "json"
require "./baked_palettes"

module DesignBible
  module Core
    struct PaletteRecord
      include JSON::Serializable

      property id : String
      property name : String
      property is_dark : Bool
      property bg_color : String
      property bg_window : String
      property surface_color : String
      property code_bg : String
      property text_color : String
      property text_dim : String
      property link_color : String
      property border_color : String
      property border_active : String
      property accent_color : String
      property accent_secondary : String
      property accent_tertiary : String
      property accent_quaternary : String
      property shadow_color : String
      property cube : String
      property cube_hover : String
      property status_ok : String
      property status_warn : String
      property status_danger : String
      property status_info : String
      property variables : Hash(String, String) = {} of String => String

      def dark? : Bool
        @is_dark
      end
    end

    module PaletteData
      def self.parse_all(json_text : String? = nil) : Array(PaletteRecord)
        src = (json_text && !json_text.strip.empty?) ? json_text : BAKED_PALETTES_JSON
        Array(PaletteRecord).from_json(src)
      end

      def self.hex_to_rgba_u8(hex_str : String) : Tuple(UInt8, UInt8, UInt8, UInt8)
        s = hex_str.strip
        if s.starts_with?('#')
          h = s.lstrip('#')
          if h.size == 3
            r = (h[0].to_s * 2).to_u8(16)
            g = (h[1].to_s * 2).to_u8(16)
            b = (h[2].to_s * 2).to_u8(16)
            return {r, g, b, 255_u8}
          elsif h.size == 6
            return {h[0, 2].to_u8(16), h[2, 2].to_u8(16), h[4, 2].to_u8(16), 255_u8}
          elsif h.size == 8
            return {h[0, 2].to_u8(16), h[2, 2].to_u8(16), h[4, 2].to_u8(16), h[6, 2].to_u8(16)}
          end
        elsif m = s.match(/rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)(?:\s*,\s*([0-9.]+))?\s*\)/)
          r = m[1].to_i.clamp(0, 255).to_u8
          g = m[2].to_i.clamp(0, 255).to_u8
          b = m[3].to_i.clamp(0, 255).to_u8
          a = m[4]? ? (m[4].to_f * 255.0).round.to_i.clamp(0, 255).to_u8 : 255_u8
          return {r, g, b, a}
        end
        {28_u8, 28_u8, 30_u8, 255_u8}
      rescue
        {28_u8, 28_u8, 30_u8, 255_u8}
      end

      # Semantic badge tuple `{bg_hex, fg_hex, border_hex}` for license strings
      def self.license_badge_hex(rec : PaletteRecord, license : String) : Tuple(String, String, String)
        lc = license.strip.downcase
        if lc.empty? || lc == "unknown-license" || lc == "unknown"
          rec.dark? ? {"#451a03", "#fbbf24", "#f59e0b"} : {"#fef3c7", "#92400e", "#b45309"}
        elsif lc.includes?("non-commercial")
          rec.dark? ? {"#4c0519", "#fda4af", "#fb7185"} : {"#ffe4e6", "#9f1239", "#be123c"}
        elsif lc.starts_with?("cc0") || lc == "mit" || lc.starts_with?("ofl")
          rec.dark? ? {"#052e16", "#86efac", "#4ade80"} : {"#dcfce7", "#166534", "#15803d"}
        else
          {rec.surface_color, rec.text_color, rec.border_color}
        end
      end
    end
  end
end
