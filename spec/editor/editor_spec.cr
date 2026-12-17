require "spec"
require "lapis"

include Lapis::Test

# =============================================================================
# Addon In-Editor Test Suite (spec/editor/editor_spec.cr)
# =============================================================================
# These tests are registered into Lapis::Test::Registry and executed live
# inside the Godot Editor through the Crystal Hub dock (Unit Test Runner tab)
# without opening or switching scenes.

test_suite "Nodes" do
  test "DesignBibleBanner is registered as Control" do
    entry = Godot::ClassRegistry.find("DesignBibleBanner")
    assert_not_nil entry, "Expected DesignBibleBanner to be registered"
    assert_eq entry.not_nil!.parent_name, "Control"
    props = entry.not_nil!.properties.map(&.name)
    assert_includes props, "message"
    assert_includes props, "text_color"
    assert_includes props, "banner_scale"
    sigs = entry.not_nil!.signals.map(&.name)
    assert_includes sigs, "banner_clicked"
  end

  test "DesignBibleBanner instantiation, property mutation, and clean destruction" do
    banner_ptr = Godot::Bridge.construct_object("DesignBibleBanner")
    assert_false banner_ptr.null?, "DesignBibleBanner must be constructible"
    banner = Godot::Control.new(banner_ptr)
    assert_true banner.alive?
    assert_eq banner.call_str("get", "message"), "Hello from Compiled Crystal Addon!"

    banner.call("set", "message", "Custom Message")
    assert_eq banner.call_str("get", "message"), "Custom Message"

    banner.destroy
    assert_true banner.destroyed?
  end
end

test_case "Editor", "DesignBiblePlugin is marked as tool" do
  entry = Godot::ClassRegistry.find("DesignBiblePlugin")
  assert_not_nil entry, "Expected DesignBiblePlugin to be registered"
  assert_true entry.not_nil!.is_tool, "DesignBiblePlugin must have is_tool == true"
end

describe "Addon In-Editor Test Suite" do
  it "registers addon in-editor tests with Lapis::Test" do
    tests = Registry.all_tests
    tests.should_not be_empty
  end
end
