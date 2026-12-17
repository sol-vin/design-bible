require "yaml"
require "json"
require "file_utils"

struct CompiledPalette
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
  property variables : Hash(String, String)

  def initialize(
    @id, @name, @is_dark,
    @bg_color, @bg_window, @surface_color, @code_bg,
    @text_color, @text_dim, @link_color,
    @border_color, @border_active,
    @accent_color, @accent_secondary, @accent_tertiary, @accent_quaternary,
    @shadow_color, @cube, @cube_hover,
    @status_ok, @status_warn, @status_danger, @status_info,
    @variables,
  )
  end
end

def parse_rgb(hex_or_rgb : String) : Tuple(Int32, Int32, Int32)
  s = hex_or_rgb.strip
  if s.starts_with?("#")
    h = s.lstrip('#')
    if h.size == 3
      r = (h[0].to_s * 2).to_i(16)
      g = (h[1].to_s * 2).to_i(16)
      b = (h[2].to_s * 2).to_i(16)
      return {r, g, b}
    elsif h.size >= 6
      return {h[0, 2].to_i(16), h[2, 2].to_i(16), h[4, 2].to_i(16)}
    end
  elsif m = s.match(/rgba?\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)/)
    return {m[1].to_i, m[2].to_i, m[3].to_i}
  end
  {28, 28, 30}
rescue
  {28, 28, 30}
end

def to_hex(r : Int32, g : Int32, b : Int32) : String
  sprintf("#%02x%02x%02x", r.clamp(0, 255), g.clamp(0, 255), b.clamp(0, 255))
end

def mix_hex(a : String, b : String, t : Float64) : String
  ar, ag, ab = parse_rgb(a)
  br, bg, bb = parse_rgb(b)
  r = (ar * (1.0 - t) + br * t).round.to_i
  g = (ag * (1.0 - t) + bg * t).round.to_i
  bl = (ab * (1.0 - t) + bb * t).round.to_i
  to_hex(r, g, bl)
end

def luminance(col : String) : Float64
  r, g, b = parse_rgb(col)
  (0.299 * r + 0.587 * g + 0.114 * b) / 255.0
end

def normalize_hex(col : String, fallback : String = "#1c1c1e") : String
  s = col.strip
  return fallback if s.empty?
  if s.starts_with?("#")
    h = s.lstrip('#')
    if h.size == 3
      return "##{h[0]}#{h[0]}#{h[1]}#{h[1]}#{h[2]}#{h[2]}".downcase
    elsif h.size == 6 || h.size == 8
      return "##{h.downcase}"
    end
  elsif s.starts_with?("rgb")
    r, g, b = parse_rgb(s)
    return to_hex(r, g, b)
  end
  fallback
end

repo_root = ARGV[0]? || Dir.current
palettes_dir = File.join(repo_root, "palettes")
abort "Palettes directory not found: #{palettes_dir}" unless Dir.exists?(palettes_dir)

files = Dir.children(palettes_dir).select(&.ends_with?(".yml")).sort
compiled = [] of CompiledPalette
seen_ids = Set(String).new

files.each do |fname|
  full = File.join(palettes_dir, fname)
  doc = YAML.parse(File.read(full))
  id = doc["id"]?.try(&.as_s?) || File.basename(fname, ".yml")
  next if seen_ids.includes?(id)
  seen_ids << id

  name = doc["name"]?.try(&.as_s?) || id
  color_dict = {} of String => String
  if colors_node = doc["colors"]?.try(&.as_h?)
    colors_node.each do |k, v|
      val = v.as_s? || v["value"]?.try(&.as_s?) || ""
      color_dict[k.as_s] = val unless val.empty?
    end
  end

  resolved_vars = {} of String => String
  if vars_node = doc["variables"]?.try(&.as_h?)
    vars_node.each do |k, v|
      raw = v.as_s? || v["value"]?.try(&.as_s?) || ""
      mapped = color_dict[raw]? || raw
      resolved_vars[k.as_s] = normalize_hex(mapped, mapped)
    end
  end

  bg_color = normalize_hex(resolved_vars["bg_color"]? || "#faf6ee", "#faf6ee")
  bg_window = normalize_hex(resolved_vars["bg_window"]? || bg_color, bg_color)
  text_color = normalize_hex(resolved_vars["text_color"]? || "#1c1c1e", "#1c1c1e")
  border_color = normalize_hex(resolved_vars["border_color"]? || text_color, text_color)
  border_active = normalize_hex(resolved_vars["border_active"]? || border_color, border_color)
  accent_color = normalize_hex(resolved_vars["accent_color"]? || border_active, border_active)
  accent_secondary = normalize_hex(resolved_vars["accent_secondary"]? || mix_hex(accent_color, text_color, 0.35), accent_color)
  accent_tertiary = normalize_hex(resolved_vars["accent_tertiary"]? || mix_hex(text_color, bg_window, 0.38), text_color)
  accent_quaternary = normalize_hex(resolved_vars["accent_quaternary"]? || accent_secondary, accent_secondary)
  link_color = normalize_hex(resolved_vars["link_color"]? || accent_color, accent_color)
  shadow_color = normalize_hex(resolved_vars["shadow_color"]? || border_color, border_color)

  raw_dim = resolved_vars["text_dim"]? || ""
  text_dim = if raw_dim.empty? || normalize_hex(raw_dim) == text_color
               mix_hex(text_color, bg_window, 0.42)
             else
               normalize_hex(raw_dim, mix_hex(text_color, bg_window, 0.42))
             end

  dark = luminance(bg_window) < 0.45
  surface_color = normalize_hex(resolved_vars["surface_color"]? || mix_hex(bg_window, text_color, dark ? 0.08 : 0.055))
  code_bg = normalize_hex(resolved_vars["code_bg"]? || mix_hex(bg_color, bg_window, 0.5))
  cube = normalize_hex(resolved_vars["cube"]? || text_color, text_color)
  cube_hover = normalize_hex(resolved_vars["cube_hover"]? || border_active, border_active)

  status_ok = dark ? "#4ade80" : "#15803d"
  status_warn = dark ? "#fbbf24" : "#b45309"
  status_danger = dark ? "#fb7185" : "#be123c"
  status_info = dark ? "#38bdf8" : "#0369a1"

  # Ensure canonical keys are present in variables dictionary for Web PaletteEngine
  resolved_vars["bg_color"] = bg_color
  resolved_vars["bg_window"] = bg_window
  resolved_vars["surface_color"] = surface_color
  resolved_vars["code_bg"] = code_bg
  resolved_vars["text_color"] = text_color
  resolved_vars["text_dim"] = text_dim
  resolved_vars["link_color"] = link_color
  resolved_vars["border_color"] = border_color
  resolved_vars["border_active"] = border_active
  resolved_vars["accent_color"] = accent_color
  resolved_vars["accent_secondary"] = accent_secondary
  resolved_vars["accent_tertiary"] = accent_tertiary
  resolved_vars["accent_quaternary"] = accent_quaternary
  resolved_vars["shadow_color"] = shadow_color
  resolved_vars["cube"] = cube
  resolved_vars["cube_hover"] = cube_hover
  resolved_vars["status_ok"] = status_ok
  resolved_vars["status_warn"] = status_warn
  resolved_vars["status_danger"] = status_danger
  resolved_vars["status_info"] = status_info

  compiled << CompiledPalette.new(
    id: id,
    name: name,
    is_dark: dark,
    bg_color: bg_color,
    bg_window: bg_window,
    surface_color: surface_color,
    code_bg: code_bg,
    text_color: text_color,
    text_dim: text_dim,
    link_color: link_color,
    border_color: border_color,
    border_active: border_active,
    accent_color: accent_color,
    accent_secondary: accent_secondary,
    accent_tertiary: accent_tertiary,
    accent_quaternary: accent_quaternary,
    shadow_color: shadow_color,
    cube: cube,
    cube_hover: cube_hover,
    status_ok: status_ok,
    status_warn: status_warn,
    status_danger: status_danger,
    status_info: status_info,
    variables: resolved_vars
  )
end

json_pretty = compiled.to_pretty_json
json_compact = compiled.to_json

# 1. Write JSON manifests for Web, Addon, and Dist
[
  File.join(repo_root, "dist", "palettes.json"),
  File.join(repo_root, "addons", "design_bible", "rsrc", "palettes.json"),
  File.join(repo_root, "web", "js", "palettes_data.json"),
].each do |out_p|
  FileUtils.mkdir_p(File.dirname(out_p))
  File.write(out_p, json_pretty)
end

# Write JS global bundle for zero-server `file://` HTML viewing
web_pal_js = "window.SITE_PALETTES = #{json_compact};\nwindow.SOLVIN_PALETTES = window.SITE_PALETTES;\n"
File.write(File.join(repo_root, "web", "js", "palettes_data.js"), web_pal_js)

# 2. Write compile-time baked Crystal source fallback so shard consumers work with zero disk setup
baked_cr = String.build do |io|
  io << "# AUTO-GENERATED BY tools/compile_tokens.cr — DO NOT EDIT MANUALLY\n"
  io << "module DesignBible\n"
  io << "  module Core\n"
  io << "    BAKED_PALETTES_JSON = " << json_compact.inspect << "\n"
  io << "  end\n"
  io << "end\n"
end
baked_path = File.join(repo_root, "src", "design_bible", "core", "baked_palettes.cr")
FileUtils.mkdir_p(File.dirname(baked_path))
File.write(baked_path, baked_cr)

# 3. Write Web CSS tokens.css (:root default + [data-palette="<id>"] rules for all 102 palettes)
default_pal = compiled.find { |p| p.id == "warm_paper" } || compiled.first
tokens_css = String.build do |io|
  io << "/* ==========================================================================\n"
  io << " * sol.vin Design Bible — Canonical CSS Design Tokens (#{compiled.size} Official Palettes)\n"
  io << " * Auto-generated from palettes/*.yml by tools/compile_tokens.cr\n"
  io << " * ========================================================================== */\n\n"
  io << ":root {\n"
  io << "  --font-body: 'Quicksand', -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif;\n"
  io << "  --font-mono: 'FiraCode', 'Miracode', 'JetBrains Mono', 'Consolas', monospace;\n"
  io << "  --border-width-window: 2px;\n"
  io << "  --border-width-control: 1px;\n"
  io << "  --corner-radius: 0px;\n"
  io << "  --shadow-window: 6px 6px 0px var(--shadow-color);\n"
  io << "  --shadow-window-hover: 6px 6px 0px var(--border-active);\n"
  io << "  --shadow-control: 2px 2px 0px var(--shadow-color);\n"
  io << "  --shadow-control-lg: 3px 3px 0px var(--shadow-color);\n"
  default_pal.variables.to_a.sort_by(&.[0]).each do |k, v|
    css_k = k.gsub('_', '-')
    io << "  --#{css_k}: #{v};\n"
  end
  io << "}\n\n"

  compiled.each do |p|
    io << "[data-palette=\"#{p.id}\"] {\n"
    io << "  color-scheme: #{p.is_dark ? "dark" : "light"};\n"
    p.variables.to_a.sort_by(&.[0]).each do |k, v|
      css_k = k.gsub('_', '-')
      io << "  --#{css_k}: #{v};\n"
    end
    io << "}\n\n"
  end
end

FileUtils.mkdir_p(File.join(repo_root, "web", "css"))
FileUtils.mkdir_p(File.join(repo_root, "dist", "css"))
File.write(File.join(repo_root, "web", "css", "tokens.css"), tokens_css)
File.write(File.join(repo_root, "dist", "css", "tokens.css"), tokens_css)

# 4. Emit web/js/icons_data.js from unmodified FontAwesome SVGs in web/icons/*.svg
icons_dir = File.join(repo_root, "web", "icons")
if Dir.exists?(icons_dir)
  icon_map = {} of String => String
  Dir.children(icons_dir).select(&.ends_with?(".svg")).sort.each do |svg_file|
    key = File.basename(svg_file, ".svg")
    icon_map[key] = File.read(File.join(icons_dir, svg_file)).strip
  end
  File.write(File.join(repo_root, "web", "js", "icons_data.js"), "window.SOLVIN_ICONS = #{icon_map.to_json};\n")
end

# 5. Bundle standalone single-file dist/solvin.css
css_parts = [
  File.join(repo_root, "web", "css", "tokens.css"),
  File.join(repo_root, "web", "css", "base.css"),
  File.join(repo_root, "web", "css", "components", "window.css"),
  File.join(repo_root, "web", "css", "components", "buttons.css"),
  File.join(repo_root, "web", "css", "components", "inputs.css"),
  File.join(repo_root, "web", "css", "components", "data_display.css"),
]
if css_parts.all? { |p| File.exists?(p) }
  bundle_css = css_parts.map { |p| File.read(p) }.join("\n\n")
  File.write(File.join(repo_root, "dist", "solvin.css"), bundle_css)
end

puts "[DesignBible] Compiled #{compiled.size} palettes -> dist/palettes.json, dist/solvin.css, web/js/icons_data.js, src/design_bible/core/baked_palettes.cr"
