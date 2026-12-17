require "spec"
require "../src/main"

describe DesignBibleBanner do
  it "registers with Godot ClassRegistry as Control" do
    entry = Godot::ClassRegistry.find("DesignBibleBanner")
    entry.should_not be_nil
    entry.not_nil!.parent_name.should eq("Control")
  end

  it "declares exported properties" do
    entry = Godot::ClassRegistry.find("DesignBibleBanner")
    props = entry.not_nil!.properties.map(&.name)
    props.should contain("message")
    props.should contain("text_color")
  end

  it "declares banner_clicked signal" do
    entry = Godot::ClassRegistry.find("DesignBibleBanner")
    sigs = entry.not_nil!.signals.map(&.name)
    sigs.should contain("banner_clicked")
  end
end

describe DesignBiblePlugin do
  it "registers with Godot ClassRegistry as EditorPlugin" do
    entry = Godot::ClassRegistry.find("DesignBiblePlugin")
    entry.should_not be_nil
    entry.not_nil!.parent_name.should eq("EditorPlugin")
  end

  it "is marked as tool node for editor execution" do
    entry = Godot::ClassRegistry.find("DesignBiblePlugin")
    entry.should_not be_nil
    entry.not_nil!.is_tool.should be_true
  end
end
