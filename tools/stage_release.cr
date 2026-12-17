require "compress/zip"
require "digest/sha256"
require "file_utils"
require "json"

# ==============================================================================
# sol.vin Design Bible — Multi-Deliverable Release Asset Packager
# Assembles verified, checksummed release archives & direct CDN files:
#   1. solvin-godot-editor-themes.zip        (102 Godot 4.8 Editor .tres + fonts + ps1/sh installers)
#   2. solvin-godot-ui-themes.zip            (102 standalone Game UI .tres + fonts + icons)
#   3. solvin-godot-ui-plugin-<platform>.zip (Per-OS compiled Lapis GDExtension UI plugin)
#   4. solvin-godot-ui-plugin-universal.zip  (Merged multi-platform Lapis GDExtension UI plugin)
#   5. solvin-web-design-system.zip          (Complete Web CSS/JS/HTML/Icons/Fonts package)
#   6. solvin-design-tokens.zip              (102 YAML palettes, JSON, tokens.css, SVGs, SPECIFICATION.md)
#   7. Direct-download CDN files: solvin.css, solvin.min.css, tokens.css, palettes.json
#   8. checksums.txt                         (SHA-256 over all flat files in release_assets/)
# ==============================================================================

module ReleasePackager
  EXCLUDED_PATTERNS = {
    ".pdb", ".exp", ".lib", ".ilk", ".tmp",
  }

  def self.excluded_binary_artifact?(rel_path : String) : Bool
    base = File.basename(rel_path)
    ext = File.extname(base).downcase
    return true if EXCLUDED_PATTERNS.includes?(ext)
    return true if base.includes?("_loaded_")
    return true if base.starts_with?(".lapis_build_")
    return true if rel_path.split('/').includes?(".godot")
    false
  end

  def self.add_file_to_zip!(zip : Compress::Zip::Writer, entry_name : String, disk_path : String) : Void
    clean_entry = entry_name.gsub('\\', '/').lstrip('/')
    return if excluded_binary_artifact?(clean_entry)
    File.open(disk_path, "rb") do |io|
      zip.add(clean_entry, io)
    end
  end

  def self.add_string_to_zip!(zip : Compress::Zip::Writer, entry_name : String, content : String) : Void
    clean_entry = entry_name.gsub('\\', '/').lstrip('/')
    zip.add(clean_entry, content)
  end

  def self.add_dir_to_zip!(zip : Compress::Zip::Writer, zip_prefix : String, dir_path : String) : Int32
    return 0 unless Dir.exists?(dir_path)
    added = 0
    Dir.children(dir_path).sort.each do |child|
      full = File.join(dir_path, child)
      rel = zip_prefix.empty? ? child : "#{zip_prefix}/#{child}"
      if File.directory?(full)
        next if child == ".godot"
        added += add_dir_to_zip!(zip, rel, full)
      elsif File.file?(full)
        next if child.ends_with?(".import") && !zip_prefix.starts_with?("addons/")
        next if excluded_binary_artifact?(rel)
        add_file_to_zip!(zip, rel, full)
        added += 1
      end
    end
    added
  end

  def self.verify_tres_dir!(dir : String, expected_min : Int32, label : String) : Array(String)
    abort "[StageRelease] Missing #{label} directory: #{dir}" unless Dir.exists?(dir)
    files = Dir.children(dir).select(&.ends_with?(".tres")).sort
    if files.size < expected_min
      abort "[StageRelease] Expected at least #{expected_min} .tres files in #{dir}, found #{files.size}"
    end
    files.each do |f|
      full = File.join(dir, f)
      head = File.open(full, "r") { |io| io.gets_to_end.lines.first? || "" }
      unless head.starts_with?("[gd_resource type=\"Theme\"")
        abort "[StageRelease] Invalid Godot Theme resource header in #{full}: #{head}"
      end
    end
    files
  end

  def self.editor_install_guide(version : String) : String
    <<-MD
    # `sol.vin` Godot 4.8 Editor Theme Pack (`#{version}`)

    Transforms the **Godot 4.8 Editor** into the `sol.vin` Retro OS design language (`0px` corners, `2px` crisp borders, inverted active tabs, `Quicksand` UI font, `FiraCode` code font, and palette-matched Script Editor syntax highlighting) across all **102 official `sol.vin` palettes**.

    ## One-Command Installation (Auto-Backs Up `editor_settings-4.8.tres`)

    ### Windows (PowerShell)
    ```powershell
    .\\apply-godot-editor-theme.ps1 -Palette warm_paper
    # Dark palette examples:
    .\\apply-godot-editor-theme.ps1 -Palette vampire_count
    .\\apply-godot-editor-theme.ps1 -Palette monokai

    # Restore original Godot 4.8 settings anytime:
    .\\restore-godot-editor-theme.ps1
    ```

    ### Linux & macOS (Bash)
    ```bash
    chmod +x apply-godot-editor-theme.sh restore-godot-editor-theme.sh
    ./apply-godot-editor-theme.sh warm_paper
    # Dark palette examples:
    ./apply-godot-editor-theme.sh vampire_count
    ./apply-godot-editor-theme.sh monokai

    # Restore original Godot 4.8 settings anytime:
    ./restore-godot-editor-theme.sh
    ```

    ## Manual Selection in Godot 4.8
    1. Open **Editor -> Editor Settings -> Interface -> Theme**.
    2. Set **Preset** to `Custom` and **Custom Theme** to any `.tres` file in `editor_themes/solvin_editor_<palette_id>.tres`.
    3. Optionally set **Interface -> Editor -> Main Font** to `fonts/Quicksand-500.ttf`, **Main Font Bold** to `fonts/Quicksand-700.ttf`, and **Code Font** to `fonts/FiraCode-Regular.ttf`.
    MD
  end

  def self.ui_themes_guide(version : String) : String
    <<-MD
    # `sol.vin` Standalone Godot 4.8 Game UI `.tres` Themes (`#{version}`)

    Contains all **102 official `sol.vin` runtime `Theme` resources** (`ui_themes/solvin_ui_<palette_id>.tres`), **4 fonts** (`Quicksand`, `FiraCode`, `Miracode`), and **104 FontAwesome SVG icons** for pure GDScript or C# Godot 4.8 projects (no GDExtension required).

    - Assign any `ui_themes/solvin_ui_<palette_id>.tres` to your root `Control.theme` or `Project Settings -> GUI -> Theme -> Custom`.
    - For full interactive custom nodes (`SolvinWindow` with `[-]` 38px rail collapse / `[maximize]` / `[X]` restore chips, `SolvinWorkspace`, `SolvinLineInput`, `SolvinTextBox`, `SolvinPaletteModal`, `SolvinWireframeCube`, and live in-editor toolbar switching), install `solvin-godot-ui-plugin-universal.zip` (`addons/design_bible/`).
    MD
  end
end

repo_root = Dir.current
out_dir = File.join(repo_root, "release_assets")
staging_dir = ""
version_tag = "v0.1.0"

idx = 0
while idx < ARGV.size
  case ARGV[idx]
  when "--repo"
    repo_root = ARGV[idx + 1]? || repo_root
    idx += 2
  when "--out"
    out_dir = ARGV[idx + 1]? || out_dir
    idx += 2
  when "--staging"
    staging_dir = ARGV[idx + 1]? || ""
    idx += 2
  when "--version"
    version_tag = ARGV[idx + 1]? || version_tag
    idx += 2
  else
    idx += 1
  end
end

FileUtils.rm_rf(out_dir) if Dir.exists?(out_dir)
FileUtils.mkdir_p(out_dir)

dist_dir = File.join(repo_root, "dist")
editor_themes_dir = File.join(dist_dir, "godot", "editor_themes")
ui_themes_dir = File.join(dist_dir, "godot", "ui_themes")
rsrc_dir = File.join(repo_root, "addons", "design_bible", "rsrc")
fonts_dir = File.join(rsrc_dir, "fonts")
icons_dir = File.join(rsrc_dir, "icons")

# Verify SSOT compiled files & 204 .tres themes
["palettes.json", "solvin.css", "solvin.min.css", "tokens.css"].each do |req|
  p = File.join(dist_dir, req)
  abort "[StageRelease] Missing required compiled file #{p} — run compile_tokens.cr first" unless File.file?(p)
end
editor_tres = ReleasePackager.verify_tres_dir!(editor_themes_dir, 102, "Godot Editor .tres themes")
ui_tres = ReleasePackager.verify_tres_dir!(ui_themes_dir, 102, "Godot Game UI .tres themes")

# ------------------------------------------------------------------------------
# 1. Direct-Download CDN / Web / Token Assets
# ------------------------------------------------------------------------------
["solvin.css", "solvin.min.css", "tokens.css", "palettes.json"].each do |fname|
  FileUtils.cp(File.join(dist_dir, fname), File.join(out_dir, fname))
end

# ------------------------------------------------------------------------------
# 2. Godot 4.8 Editor Theme Pack (solvin-godot-editor-themes.zip)
# ------------------------------------------------------------------------------
editor_zip_path = File.join(out_dir, "solvin-godot-editor-themes.zip")
File.open(editor_zip_path, "wb") do |file|
  Compress::Zip::Writer.open(file) do |zip|
    pfx = "solvin-godot-editor-themes"
    ReleasePackager.add_string_to_zip!(zip, "#{pfx}/INSTALL.md", ReleasePackager.editor_install_guide(version_tag))
    ReleasePackager.add_file_to_zip!(zip, "#{pfx}/palettes.json", File.join(dist_dir, "palettes.json"))
    ["apply-godot-editor-theme.ps1", "restore-godot-editor-theme.ps1", "apply-godot-editor-theme.sh", "restore-godot-editor-theme.sh"].each do |scr|
      ReleasePackager.add_file_to_zip!(zip, "#{pfx}/#{scr}", File.join(repo_root, "scripts", scr))
    end
    ReleasePackager.add_dir_to_zip!(zip, "#{pfx}/fonts", fonts_dir)
    editor_tres.each do |tf|
      ReleasePackager.add_file_to_zip!(zip, "#{pfx}/editor_themes/#{tf}", File.join(editor_themes_dir, tf))
    end
  end
end

# ------------------------------------------------------------------------------
# 3. Standalone Godot 4.8 Game UI .tres Themes Pack (solvin-godot-ui-themes.zip)
# ------------------------------------------------------------------------------
ui_zip_path = File.join(out_dir, "solvin-godot-ui-themes.zip")
File.open(ui_zip_path, "wb") do |file|
  Compress::Zip::Writer.open(file) do |zip|
    pfx = "solvin-godot-ui-themes"
    ReleasePackager.add_string_to_zip!(zip, "#{pfx}/README.md", ReleasePackager.ui_themes_guide(version_tag))
    ReleasePackager.add_file_to_zip!(zip, "#{pfx}/palettes.json", File.join(dist_dir, "palettes.json"))
    ReleasePackager.add_file_to_zip!(zip, "#{pfx}/solvin_logo.png", File.join(rsrc_dir, "solvin_logo.png"))
    ReleasePackager.add_dir_to_zip!(zip, "#{pfx}/fonts", fonts_dir)
    ReleasePackager.add_dir_to_zip!(zip, "#{pfx}/icons", icons_dir)
    ui_tres.each do |tf|
      ReleasePackager.add_file_to_zip!(zip, "#{pfx}/ui_themes/#{tf}", File.join(ui_themes_dir, tf))
    end
  end
end

# ------------------------------------------------------------------------------
# 4. Web CSS, HTML & JS Design System Archive (solvin-web-design-system.zip)
# ------------------------------------------------------------------------------
web_zip_path = File.join(out_dir, "solvin-web-design-system.zip")
File.open(web_zip_path, "wb") do |file|
  Compress::Zip::Writer.open(file) do |zip|
    pfx = "solvin-web-design-system"
    ReleasePackager.add_dir_to_zip!(zip, pfx, File.join(repo_root, "web"))
    ["solvin.css", "solvin.min.css", "tokens.css", "palettes.json"].each do |df|
      ReleasePackager.add_file_to_zip!(zip, "#{pfx}/dist/#{df}", File.join(dist_dir, df))
    end
    ReleasePackager.add_file_to_zip!(zip, "#{pfx}/SPECIFICATION.md", File.join(repo_root, "docs", "SPECIFICATION.md"))
    ReleasePackager.add_file_to_zip!(zip, "#{pfx}/README.md", File.join(repo_root, "README.md"))
  end
end

# ------------------------------------------------------------------------------
# 5. Design Tokens, Palettes & Visual Spec Archive (solvin-design-tokens.zip)
# ------------------------------------------------------------------------------
tokens_zip_path = File.join(out_dir, "solvin-design-tokens.zip")
File.open(tokens_zip_path, "wb") do |file|
  Compress::Zip::Writer.open(file) do |zip|
    pfx = "solvin-design-tokens"
    ReleasePackager.add_dir_to_zip!(zip, "#{pfx}/palettes", File.join(repo_root, "palettes"))
    ReleasePackager.add_file_to_zip!(zip, "#{pfx}/palettes.json", File.join(dist_dir, "palettes.json"))
    ReleasePackager.add_file_to_zip!(zip, "#{pfx}/tokens.css", File.join(dist_dir, "tokens.css"))
    ReleasePackager.add_file_to_zip!(zip, "#{pfx}/SPECIFICATION.md", File.join(repo_root, "docs", "SPECIFICATION.md"))
    ReleasePackager.add_file_to_zip!(zip, "#{pfx}/solvin_logo.png", File.join(rsrc_dir, "solvin_logo.png"))
    ReleasePackager.add_dir_to_zip!(zip, "#{pfx}/fonts", fonts_dir)
    ReleasePackager.add_dir_to_zip!(zip, "#{pfx}/icons", icons_dir)
  end
end

# ------------------------------------------------------------------------------
# 6. Godot 4.8 Lapis UI Elements Plugin Archives (Per-Platform + Universal)
# ------------------------------------------------------------------------------
platform_specs = [
  {"windows", "solvin-godot-ui-plugin-windows-x86_64.zip"},
  {"linux", "solvin-godot-ui-plugin-linux-x86_64.zip"},
  {"macos", "solvin-godot-ui-plugin-macos-universal.zip"},
  {"web", "solvin-godot-ui-plugin-web-wasm32.zip"},
  {"android", "solvin-godot-ui-plugin-android.zip"},
]

universal_bin_staging = File.join(out_dir, "_univ_addon_stage")
FileUtils.mkdir_p(File.join(universal_bin_staging, "addons", "design_bible"))
# Base clean addon tree from repo (plugin.cfg, plugin.gd, design_bible.gdextension, rsrc/)
base_addon_dir = File.join(repo_root, "addons", "design_bible")

def copy_clean_tree!(src_dir : String, dst_dir : String) : Int32
  return 0 unless Dir.exists?(src_dir)
  FileUtils.mkdir_p(dst_dir)
  copied = 0
  Dir.children(src_dir).sort.each do |ch|
    s = File.join(src_dir, ch)
    d = File.join(dst_dir, ch)
    if File.directory?(s)
      next if ch == ".godot" || ch == "crystal_integration"
      copied += copy_clean_tree!(s, d)
    elsif File.file?(s)
      next if ReleasePackager.excluded_binary_artifact?(s)
      FileUtils.cp(s, d)
      copied += 1
    end
  end
  copied
end

copy_clean_tree!(base_addon_dir, File.join(universal_bin_staging, "addons", "design_bible"))

built_any_platform = false

if !staging_dir.empty? && Dir.exists?(staging_dir)
  platform_specs.each do |(plat_key, zip_filename)|
    plat_src = File.join(staging_dir, plat_key)
    next unless Dir.exists?(plat_src)

    plat_stage = File.join(out_dir, "_stage_#{plat_key}")
    copy_clean_tree!(base_addon_dir, File.join(plat_stage, "addons", "design_bible"))

    # Merge any compiled binaries from staging/<plat>/addons/design_bible/bin or extracted zips
    cand_addon = File.join(plat_src, "addons", "design_bible")
    if Dir.exists?(cand_addon)
      copy_clean_tree!(cand_addon, File.join(plat_stage, "addons", "design_bible"))
      copy_clean_tree!(cand_addon, File.join(universal_bin_staging, "addons", "design_bible"))
    end

    # Also inspect any zip inside staging/<plat> (e.g. design_bible-web.zip or design_bible-android.zip)
    Dir.children(plat_src).select(&.ends_with?(".zip")).sort.each do |zname|
      File.open(File.join(plat_src, zname), "rb") do |zio|
        Compress::Zip::Reader.open(zio) do |zr|
          zr.each_entry do |entry|
            next unless entry.file?
            ename = entry.filename.gsub('\\', '/').lstrip('/')
            next unless ename.starts_with?("addons/design_bible/")
            next if ReleasePackager.excluded_binary_artifact?(ename)
            dest1 = File.join(plat_stage, ename)
            dest2 = File.join(universal_bin_staging, ename)
            FileUtils.mkdir_p(File.dirname(dest1))
            FileUtils.mkdir_p(File.dirname(dest2))
            bytes = entry.io.getb_to_end
            File.write(dest1, bytes)
            File.write(dest2, bytes)
          end
        end
      end
    end

    # Verify platform bin directory actually received compiled binaries
    plat_bin = File.join(plat_stage, "addons", "design_bible", "bin")
    has_bins = Dir.exists?(plat_bin) && Dir.glob(File.join(plat_bin, "**", "*").gsub('\\', '/')).any? { |f|
      File.file?(f) && !File.basename(f).starts_with?(".")
    }

    if has_bins
      built_any_platform = true
      plat_zip = File.join(out_dir, zip_filename)
      File.open(plat_zip, "wb") do |zf|
        Compress::Zip::Writer.open(zf) do |zw|
          ReleasePackager.add_dir_to_zip!(zw, "addons/design_bible", File.join(plat_stage, "addons", "design_bible"))
          ReleasePackager.add_file_to_zip!(zw, "src/design_bible.cr", File.join(repo_root, "src", "design_bible.cr"))
          ReleasePackager.add_dir_to_zip!(zw, "src/design_bible", File.join(repo_root, "src", "design_bible"))
          ReleasePackager.add_file_to_zip!(zw, "README.md", File.join(repo_root, "README.md"))
        end
      end
    end

    FileUtils.rm_rf(plat_stage)
  end
end

# Local fallback (when running stage_release.cr locally without --staging)
if !built_any_platform
  local_bin = File.join(base_addon_dir, "bin")
  if Dir.exists?(local_bin)
    copy_clean_tree!(local_bin, File.join(universal_bin_staging, "addons", "design_bible", "bin"))
    local_zip_name = {% if flag?(:win32) %}
                       "solvin-godot-ui-plugin-windows-x86_64.zip"
                     {% elsif flag?(:darwin) %}
                       "solvin-godot-ui-plugin-macos-universal.zip"
                     {% else %}
                       "solvin-godot-ui-plugin-linux-x86_64.zip"
                     {% end %}
    local_zip = File.join(out_dir, local_zip_name)
    File.open(local_zip, "wb") do |zf|
      Compress::Zip::Writer.open(zf) do |zw|
        ReleasePackager.add_dir_to_zip!(zw, "addons/design_bible", File.join(universal_bin_staging, "addons", "design_bible"))
        ReleasePackager.add_file_to_zip!(zw, "src/design_bible.cr", File.join(repo_root, "src", "design_bible.cr"))
        ReleasePackager.add_dir_to_zip!(zw, "src/design_bible", File.join(repo_root, "src", "design_bible"))
        ReleasePackager.add_file_to_zip!(zw, "README.md", File.join(repo_root, "README.md"))
      end
    end
  end
end

# Always emit solvin-godot-ui-plugin-universal.zip
univ_zip = File.join(out_dir, "solvin-godot-ui-plugin-universal.zip")
File.open(univ_zip, "wb") do |zf|
  Compress::Zip::Writer.open(zf) do |zw|
    ReleasePackager.add_dir_to_zip!(zw, "addons/design_bible", File.join(universal_bin_staging, "addons", "design_bible"))
    ReleasePackager.add_file_to_zip!(zw, "src/design_bible.cr", File.join(repo_root, "src", "design_bible.cr"))
    ReleasePackager.add_dir_to_zip!(zw, "src/design_bible", File.join(repo_root, "src", "design_bible"))
    ReleasePackager.add_file_to_zip!(zw, "shard.yml", File.join(repo_root, "shard.yml"))
    ReleasePackager.add_file_to_zip!(zw, "README.md", File.join(repo_root, "README.md"))
  end
end
FileUtils.rm_rf(universal_bin_staging)

# ------------------------------------------------------------------------------
# 7. Compute Flat SHA-256 checksums.txt
# ------------------------------------------------------------------------------
release_files = Dir.children(out_dir)
  .select { |f| f != "checksums.txt" && File.file?(File.join(out_dir, f)) }
  .sort

checksum_lines = release_files.map do |fname|
  full = File.join(out_dir, fname)
  digest = Digest::SHA256.new
  File.open(full, "rb") do |io|
    buf = Bytes.new(65536)
    while (n = io.read(buf)) > 0
      digest.update(buf[0, n])
    end
  end
  "#{digest.hexfinal}  #{fname}"
end

File.write(File.join(out_dir, "checksums.txt"), checksum_lines.join("\n") + "\n")

puts "[StageRelease] Packaged #{release_files.size + 1} release deliverables into #{out_dir}:"
(release_files + ["checksums.txt"]).each do |f|
  sz_kb = (File.size(File.join(out_dir, f)) / 1024.0).round(1)
  puts "  - #{f.ljust(44)} (#{sz_kb} KB)"
end
