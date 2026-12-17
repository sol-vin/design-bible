require "spec"
require "json"
require "../src/design_bible/core/palette_data"

include DesignBible::Core

describe "DesignBible::Core SSOT" do
  it "compiles all 102 official sol.vin palettes with valid #RRGGBB tokens and light/dark classification" do
    palettes = PaletteData.parse_all
    palettes.size.should eq(102)

    warm = palettes.find { |p| p.id == "warm_paper" }.not_nil!
    warm.bg_color.should eq("#faf6ee")
    warm.text_color.should eq("#1c1c1e")
    warm.dark?.should be_false

    vamp = palettes.find { |p| p.id == "vampire_count" }.not_nil!
    vamp.dark?.should be_true
    vamp.bg_color.should eq("#282a36")

    hex_re = /^#[0-9a-f]{6}([0-9a-f]{2})?$/i
    palettes.each do |p|
      p.bg_color.matches?(hex_re).should be_true
      p.bg_window.matches?(hex_re).should be_true
      p.surface_color.matches?(hex_re).should be_true
      p.code_bg.matches?(hex_re).should be_true
      p.text_color.matches?(hex_re).should be_true
      p.border_color.matches?(hex_re).should be_true
      p.border_active.matches?(hex_re).should be_true
      p.accent_color.matches?(hex_re).should be_true
      p.shadow_color.matches?(hex_re).should be_true
    end
  end

  it "resolves high-contrast semantic license badge colors across light and dark palettes" do
    palettes = PaletteData.parse_all
    warm = palettes.find { |p| p.id == "warm_paper" }.not_nil!
    vamp = palettes.find { |p| p.id == "vampire_count" }.not_nil!

    PaletteData.license_badge_hex(warm, "CC0-1.0")[1].should eq("#166534")
    PaletteData.license_badge_hex(vamp, "CC0-1.0")[1].should eq("#86efac")
    PaletteData.license_badge_hex(warm, "unknown-license")[1].should eq("#92400e")
    PaletteData.license_badge_hex(vamp, "Non-Commercial")[1].should eq("#fda4af")
  end

  it "generates balanced full & minified CSS bundles, tokens.css, FontAwesome SVGs, and interactive HTML showcase" do
    repo_root = Path.new(__DIR__, "..").expand.to_s
    bundle_css_path = File.join(repo_root, "dist", "solvin.css")
    min_css_path = File.join(repo_root, "dist", "solvin.min.css")
    tokens_css_path = File.join(repo_root, "dist", "tokens.css")
    pal_json_path = File.join(repo_root, "dist", "palettes.json")

    File.exists?(bundle_css_path).should be_true
    File.exists?(min_css_path).should be_true
    File.exists?(tokens_css_path).should be_true
    File.exists?(pal_json_path).should be_true

    css = File.read(bundle_css_path)
    min_css = File.read(min_css_path)
    css.count('{').should eq(css.count('}'))
    min_css.count('{').should eq(min_css.count('}'))
    min_css.bytesize.should be < css.bytesize
    css.count('{').should be > 140
    css.includes?("[data-palette=\"warm_paper\"]").should be_true
    css.includes?("[data-palette=\"vampire_count\"]").should be_true
    min_css.includes?("[data-palette=\"warm_paper\"]").should be_true

    icons_dir = File.join(repo_root, "addons", "design_bible", "rsrc", "icons")
    Dir.children(icons_dir).count(&.ends_with?(".svg")).should be >= 100
    ["bracket-square.svg", "window-maximize.svg", "window-restore.svg", "minus.svg", "xmark.svg", "palette.svg"].each do |req_svg|
      File.exists?(File.join(icons_dir, req_svg)).should be_true
    end

    html_path = File.join(repo_root, "web", "index.html")
    File.exists?(html_path).should be_true
    html = File.read(html_path)
    html.includes?("SolvinWindowManager.init").should be_true
    html.includes?("PaletteEngine.init").should be_true
  end

  it "includes all 102 Godot Editor .tres themes and 102 Game UI .tres themes" do
    repo_root = Path.new(__DIR__, "..").expand.to_s
    ed_dir = File.join(repo_root, "dist", "godot", "editor_themes")
    ui_dir = File.join(repo_root, "dist", "godot", "ui_themes")
    Dir.exists?(ed_dir).should be_true
    Dir.exists?(ui_dir).should be_true

    ed_files = Dir.children(ed_dir).select(&.ends_with?(".tres"))
    ui_files = Dir.children(ui_dir).select(&.ends_with?(".tres"))
    ed_files.size.should eq(102)
    ui_files.size.should eq(102)

    File.read(File.join(ed_dir, "solvin_editor_warm_paper.tres")).starts_with?("[gd_resource type=\"Theme\"").should be_true
    File.read(File.join(ui_dir, "solvin_ui_warm_paper.tres")).starts_with?("[gd_resource type=\"Theme\"").should be_true
  end
end
