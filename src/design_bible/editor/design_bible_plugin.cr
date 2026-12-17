# Native Godot 4.8 EditorPlugin (`addons/design_bible/plugin.gd` extends `DesignBiblePlugin`).
# Adds a live `[ PALETTE: sol.vin ]` toolbar switcher inside the Godot 4.8 Editor so the developer
# can switch the entire Godot Editor UI across all 102 `sol.vin` palettes on the fly!
@[Tool]
node DesignBiblePlugin < Godot::EditorPlugin do
  CONTAINER_TOOLBAR = 0_i64

  @toolbar_btn : DesignBible::Nodes::SolvinButton? = nil
  @modal : DesignBible::Nodes::SolvinPaletteModal? = nil
  @shot_frames : Int32 = 0
  @editor_shot_path : String = ""

  def _enter_tree : Void
    DesignBible::Core::PaletteCatalog.ensure_loaded!
    Godot.print("[DesignBible] sol.vin Design Bible Plugin activated (102 palettes + 14 custom nodes).")
    return unless Godot.editor_hint?

    if sp = ::ENV["SOLVIN_EDITOR_SCREENSHOT"]?
      if !sp.empty?
        @editor_shot_path = sp
        set_process(true)
      end
    end

    if !Godot::DisplayServer.singleton_ptr.null?
      ds = Godot::DisplayServer.new(Godot::DisplayServer.singleton_ptr)
      return if ds.call_str("get_name") == "headless" && @editor_shot_path.empty?
    end

    sync_initial_palette_from_editor_settings!
    mount_editor_toolbar_switcher!
  end

  def _process(_delta : Float64) : Void
    return if @editor_shot_path.empty?
    @shot_frames += 1
    if @shot_frames == 36
      if !Godot::EditorInterface.singleton_ptr.null?
        ed_iface = Godot::EditorInterface.new(Godot::EditorInterface.singleton_ptr)
        base = ed_iface.get_base_control
        if !base.pointer.null?
          vtex = base.get_viewport.get_texture
          vimg = vtex.get_image
          vimg.save_png(@editor_shot_path)
          Godot.print("[DesignBible] Saved Godot Editor screenshot to #{@editor_shot_path}")
        end
      end
      get_tree.quit(0_i64)
    end
  end

  def _exit_tree : Void
    if btn = @toolbar_btn
      remove_control_from_container(CONTAINER_TOOLBAR, btn)
      btn.queue_free
      @toolbar_btn = nil
    end
    if m = @modal
      if parent = m.get_parent
        parent.remove_child(m)
      end
      m.queue_free
      @modal = nil
    end
  end

  private def sync_initial_palette_from_editor_settings! : Void
    return if Godot::EditorInterface.singleton_ptr.null?
    ed_iface = Godot::EditorInterface.new(Godot::EditorInterface.singleton_ptr)
    ed_settings = ed_iface.get_editor_settings
    return if ed_settings.pointer.null?
    cur_tres = ed_settings.call_str("get_setting", "interface/theme/custom_theme")
    if m = cur_tres.match(/solvin_editor_([a-z0-9_\-]+)\.tres/i)
      DesignBible::Core::PaletteCatalog.select_by_id!(m[1], notify: false)
    end
  rescue
  end

  private def mount_editor_toolbar_switcher! : Void
    return if Godot::EditorInterface.singleton_ptr.null?
    ed_iface = Godot::EditorInterface.new(Godot::EditorInterface.singleton_ptr)
    base = ed_iface.get_base_control
    return if base.pointer.null?

    btn = Godot.create(DesignBible::Nodes::SolvinButton)
    cur = DesignBible::Core::PaletteCatalog.current
    btn.configure!("[ sol.vin: #{cur.name} ]", "palette", "Switch Godot 4.8 Editor across all 102 sol.vin Retro OS palettes")
    add_control_to_container(CONTAINER_TOOLBAR, btn)
    @toolbar_btn = btn

    modal = Godot.create(DesignBible::Nodes::SolvinPaletteModal)
    base.add_child(modal)
    @modal = modal

    on btn.pressed do
      modal.open_modal!
    end

    on modal.palette_selected do |pid|
      if chosen = DesignBible::Core::PaletteCatalog.find_by_id(pid)
        btn.set_text("[ sol.vin: #{chosen.name} ]")
        user_tres = Godot::ProjectSettings.new(Godot::ProjectSettings.singleton_ptr).globalize_path("user://solvin_editor_#{chosen.id}.tres")
        rsrc_fonts = DesignBible::Core::AssetLoader::COMPILE_TIME_RSRC.gsub('\\', '/') + "/fonts"
        DesignBible::Editor::EditorThemeBuilder.apply_to_live_editor!(chosen, user_tres, rsrc_fonts)
      end
    end
  rescue
  end
end
