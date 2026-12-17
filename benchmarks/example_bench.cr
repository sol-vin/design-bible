require "lapis"
require "../src/design_bible/core/palette_data"

count = (ARGV[0]? || "500").to_i

Lapis::Benchmark.register("SolvinPaletteParsing", category: Lapis::Benchmark::Category::Engine, description: "Parse and validate 102 sol.vin palettes from baked SSOT JSON") do |iter|
  start_time = Time.instant
  total_colors = 0
  (count // 50).clamp(1, 500).times do
    recs = DesignBible::Core::PaletteData.parse_all
    recs.each do |r|
      rgba = DesignBible::Core::PaletteData.hex_to_rgba_u8(r.bg_window)
      total_colors += rgba[0].to_i
    end
  end
  elapsed = (Time.instant - start_time).total_milliseconds

  Lapis::Benchmark.report_elapsed_ms(elapsed)
  Lapis::Benchmark.report_metric("decoded_channels", total_colors.to_f64)

  if iter == 0
    puts "SolvinPaletteParsing: decoded=#{total_colors} in #{elapsed.round(2)} ms"
    puts "METRIC: decoded_channels=#{total_colors}"
    puts "ELAPSED_MS: #{elapsed.round(2)}"
  end
end

results = Lapis::Benchmark.run_all(iterations: 3)
if res = results.first?
  puts "Result: #{res.name} median: #{res.median_ms.round(2)} ms"
end
