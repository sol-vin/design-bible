module DesignBible
  module Core
    module AssetLoader
      @@search_roots : Array(String) = [] of String
      @@font_body : Godot::FontFile? = nil
      @@font_bold : Godot::FontFile? = nil
      @@font_mono : Godot::FontFile? = nil
      @@font_pixel : Godot::FontFile? = nil
      @@icon_cache : Hash(String, Godot::ImageTexture) = {} of String => Godot::ImageTexture
      @@logo_raw_img : Godot::Image? = nil
      @@logo_tint_cache : Hash(String, Godot::ImageTexture) = {} of String => Godot::ImageTexture

      # Compile-time library source directory fallback (`.../src/design_bible/core` -> `.../addons/design_bible/rsrc`)
      COMPILE_TIME_RSRC = Path.new(__DIR__, "..", "..", "..", "addons", "design_bible", "rsrc").expand.to_s

      def self.add_search_root!(dir : String) : Void
        return if dir.empty?
        norm = dir.gsub('\\', '/')
        @@search_roots.unshift(norm) unless @@search_roots.includes?(norm)
      end

      def self.clear_caches! : Void
        @@icon_cache.clear
        @@logo_tint_cache.clear
      end

      def self.read_bytes(rel_path : String) : Bytes?
        rel_norm = rel_path.gsub('\\', '/').lstrip('/')

        # 1. Explicit registered disk roots
        @@search_roots.each do |root|
          cand = File.join(root, rel_norm)
          if File.file?(cand)
            return File.open(cand, "rb") { |io| io.getb_to_end }
          end
        end

        # 2. Godot res:// virtual filesystem (works inside standalone embedded .pck builds AND Godot Editor!)
        [
          "res://addons/design_bible/rsrc/#{rel_norm}",
          "res://rsrc/#{rel_norm}",
        ].each do |res_uri|
          if Godot::FileAccess.file_exists(res_uri)
            pba = Godot::FileAccess.get_file_as_bytes(res_uri)
            sz = pba.size.to_i32
            if sz > 0
              result_bytes = Bytes.new(sz)
              sz.times { |i| result_bytes[i] = pba[i].to_u8 }
              return result_bytes
            end
          end
        end

        # 3. Compile-time shard rsrc path on developer machine
        dev_cand = File.join(COMPILE_TIME_RSRC, rel_norm)
        if File.file?(dev_cand)
          return File.open(dev_cand, "rb") { |io| io.getb_to_end }
        end

        nil
      rescue
        nil
      end

      def self.read_text(rel_path : String) : String?
        if b = read_bytes(rel_path)
          String.new(b)
        else
          nil
        end
      end

      def self.ensure_fonts_loaded! : Void
        @@font_body ||= load_font_file("fonts/Quicksand-500.ttf")
        @@font_bold ||= load_font_file("fonts/Quicksand-700.ttf")
        @@font_mono ||= load_font_file("fonts/FiraCode-Regular.ttf")
        @@font_pixel ||= load_font_file("fonts/Miracode.ttf")
      end

      def self.font_body : Godot::FontFile?
        ensure_fonts_loaded!
        @@font_body
      end

      def self.font_bold : Godot::FontFile?
        ensure_fonts_loaded!
        @@font_bold
      end

      def self.font_mono : Godot::FontFile?
        ensure_fonts_loaded!
        @@font_mono
      end

      def self.font_pixel : Godot::FontFile?
        ensure_fonts_loaded!
        @@font_pixel
      end

      private def self.load_font_file(rel : String) : Godot::FontFile?
        if bytes = read_bytes(rel)
          ff = Godot.create(Godot::FontFile)
          ff.set_data(bytes)
          return ff
        end
        nil
      rescue
        nil
      end

      # Rasterizes an unmodified FontAwesome SVG in pure white (`#ffffff`) so Godot `modulate` / `icon_*_color`
      # tints it cleanly to any foreground or inverted hover color at runtime.
      def self.icon(name : String, px_size : Int32 = 16) : Godot::ImageTexture?
        return nil if name.empty?
        clean_name = name.ends_with?(".svg") ? File.basename(name, ".svg") : name
        cache_key = "#{clean_name}_#{px_size}"
        if cached = @@icon_cache[cache_key]?
          return cached
        end

        raw_svg = read_text("icons/#{clean_name}.svg")
        return nil unless raw_svg

        white_svg = if raw_svg.includes?("fill=")
                      raw_svg.gsub(/fill="[^"]*"/, "fill=\"#ffffff\"")
                    else
                      raw_svg.sub("<svg ", "<svg fill=\"#ffffff\" ")
                    end

        img = Godot.create(Godot::Image)
        scale = (px_size.to_f64 / 512.0_f64) * 32.0_f64
        err = img.load_svg_from_string(white_svg, scale.clamp(0.05, 4.0))
        return nil if err.value != 0 || img.is_empty?

        img.resize(px_size.to_i64, px_size.to_i64, Godot::Image::Interpolation::InterpolateLanczos)
        tex = Godot::ImageTexture.create_from_image(img)
        @@icon_cache[cache_key] = tex
        tex
      rescue
        nil
      end

      # Dynamically re-tints the official 425x100 `SOLVIN` wireframe ASCII logo PNG to `pal.text_color`
      def self.tinted_logo(pal : Palette = PaletteCatalog.current) : Godot::ImageTexture?
        if cached = @@logo_tint_cache[pal.id]?
          return cached
        end

        if @@logo_raw_img.nil?
          if bytes = read_bytes("solvin_logo.png")
            raw = Godot.create(Godot::Image)
            if raw.load_png_from_buffer(bytes).value == 0 && !raw.is_empty?
              raw.convert(Godot::Image::Format::FormatRgba8)
              @@logo_raw_img = raw
            end
          end
        end

        src = @@logo_raw_img
        return nil unless src

        w = src.get_width
        h = src.get_height
        src_pba = src.get_data
        total_len = src_pba.size.to_i32
        return nil if total_len < (w * h * 4)

        result_bytes = Bytes.new(total_len)
        tr = (pal.text_color.r * 255.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
        tg = (pal.text_color.g * 255.0_f32).clamp(0.0_f32, 255.0_f32).to_u8
        tb = (pal.text_color.b * 255.0_f32).clamp(0.0_f32, 255.0_f32).to_u8

        px_count = (w * h).to_i32
        px_count.times do |i|
          off = i * 4
          r = src_pba[off].to_u8
          g = src_pba[off + 1].to_u8
          b = src_pba[off + 2].to_u8
          a = src_pba[off + 3].to_u8
          if a > 8_u8
            lum = (r.to_i32 + g.to_i32 + b.to_i32) // 3
            stroke_alpha = (a > 240_u8 && lum > 235) ? 0_u8 : ((255 - lum) * a.to_i32 // 255).clamp(0, 255).to_u8
            final_a = lum < 128 ? a : stroke_alpha
            result_bytes[off] = tr
            result_bytes[off + 1] = tg
            result_bytes[off + 2] = tb
            result_bytes[off + 3] = final_a
          else
            result_bytes[off] = 0_u8
            result_bytes[off + 1] = 0_u8
            result_bytes[off + 2] = 0_u8
            result_bytes[off + 3] = 0_u8
          end
        end

        tinted = Godot::Image.create_from_buffer(w, h, Godot::Image::Format::FormatRgba8, result_bytes)
        tex = Godot::ImageTexture.create_from_image(tinted)
        @@logo_tint_cache[pal.id] = tex
        tex
      rescue
        nil
      end
    end
  end
end
