require "spec"
require "../src/main"

describe "DesignBible Godot ClassRegistry & Nodes" do
  it "registers all 14 custom Solvin* UI nodes as @[Tool] Controls" do
    expected_nodes = {
      "SolvinWireframeCube" => "Control",
      "SolvinLogo"          => "TextureRect",
      "SolvinDivider"       => "ColorRect",
      "SolvinButton"        => "Button",
      "SolvinBadge"         => "PanelContainer",
      "SolvinCallout"       => "PanelContainer",
      "SolvinStatsStrip"    => "PanelContainer",
      "SolvinLineInput"     => "PanelContainer",
      "SolvinTextBox"       => "PanelContainer",
      "SolvinTabs"          => "VBoxContainer",
      "SolvinWindow"        => "PanelContainer",
      "SolvinWorkspace"     => "VBoxContainer",
      "SolvinPaletteModal"  => "PanelContainer",
      "SolvinPaletteButton" => "HBoxContainer",
    }

    expected_nodes.each do |class_name, expected_parent|
      entry = Godot::ClassRegistry.find(class_name)
      entry.should_not be_nil
      info = entry.not_nil!
      info.parent_name.should eq(expected_parent)
      info.is_tool.should be_true
    end
  end

  it "exposes interactive window chrome properties and signals on SolvinWindow" do
    entry = Godot::ClassRegistry.find("SolvinWindow").not_nil!
    props = entry.properties.map(&.name)
    props.should contain("window_title")
    props.should contain("icon_key")
    props.should contain("minimizable")
    props.should contain("maximizable")
    props.should contain("closable")
    props.should contain("collapse_mode")
    props.should contain("draggable_snapback")

    sigs = entry.signals.map(&.name)
    sigs.should contain("window_minimized")
    sigs.should contain("window_maximized")
    sigs.should contain("window_closed")
    sigs.should contain("window_restored")
  end

  it "exposes input properties and signals on SolvinLineInput, SolvinTextBox, and SolvinPaletteModal" do
    line_in = Godot::ClassRegistry.find("SolvinLineInput").not_nil!
    line_in.properties.map(&.name).should contain("placeholder_text")
    line_in.signals.map(&.name).should contain("text_changed")
    line_in.signals.map(&.name).should contain("text_submitted")
    line_in.signals.map(&.name).should contain("cleared")

    text_box = Godot::ClassRegistry.find("SolvinTextBox").not_nil!
    text_box.properties.map(&.name).should contain("lang_badge")
    text_box.signals.map(&.name).should contain("text_changed")

    pal_modal = Godot::ClassRegistry.find("SolvinPaletteModal").not_nil!
    pal_modal.signals.map(&.name).should contain("palette_selected")

    pal_btn = Godot::ClassRegistry.find("SolvinPaletteButton").not_nil!
    pal_btn.signals.map(&.name).should contain("palette_changed")
  end

  it "registers DesignBiblePlugin as an @[Tool] EditorPlugin and DesignBibleShowcaseNode as Control" do
    plugin = Godot::ClassRegistry.find("DesignBiblePlugin")
    plugin.should_not be_nil
    plugin.not_nil!.parent_name.should eq("EditorPlugin")
    plugin.not_nil!.is_tool.should be_true

    showcase = Godot::ClassRegistry.find("DesignBibleShowcaseNode")
    showcase.should_not be_nil
    showcase.not_nil!.parent_name.should eq("Control")
  end
end
