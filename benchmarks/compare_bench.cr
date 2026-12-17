require "lapis"
require "../src/design_bible/core/palette_data"

count = (ARGV[0]? || "10000").to_i
records = DesignBible::Core::PaletteData.parse_all
indexed = records.each_with_object({} of String => DesignBible::Core::PaletteRecord) { |r, h| h[r.id] = r }

Lapis::Benchmark.group "PaletteLookupAndBadgeResolution" do |g|
  g.description("Comparing linear palette scan vs indexed hash lookup across 102 sol.vin palettes")
  g.category(:engine)
  g.kind(:runtime)
  g.charts(:bar, :speedup, :ratio, :log)

  g.subgroup "PaletteLookup" do |sg|
    sg.benchmark "LinearScan102" do |_iter|
      hits = 0
      count.times do |i|
        target = (i & 1) == 0 ? "vampire_count" : "warm_paper"
        if rec = records.find { |r| r.id == target }
          hits += rec.dark? ? 1 : 2
        end
      end
      Lapis::Benchmark.report_metric("hits", hits.to_f64)
    end

    sg.benchmark "HashIndexed102" do |_iter|
      hits = 0
      count.times do |i|
        target = (i & 1) == 0 ? "vampire_count" : "warm_paper"
        if rec = indexed[target]?
          hits += rec.dark? ? 1 : 2
        end
      end
      Lapis::Benchmark.report_metric("hits", hits.to_f64)
    end
  end

  g.baseline("LinearScan102")
end

results = Lapis::Benchmark.run_all_groups(iterations: 3)
results.each do |grp|
  puts "Group: #{grp.group_name} [#{grp.category.display_name}]"
  grp.targets.each do |t|
    puts "  %-20s %6.2f ms" % [t.name, t.median_ms]
  end
end
