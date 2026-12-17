require "spec"
require "lapis"

include Lapis::Test

# =============================================================================
# Addon In-Editor Test Suite (spec/editor/editor_spec.cr)
# =============================================================================
# Registered into Lapis::Test::Registry and executable live inside the Godot
# Editor through the Crystal Hub dock (Unit Test Runner tab).

test_suite "SolvinNodes" do
  test "SolvinWindow is registered with window chrome exports and signals" do
    entry = Godot::ClassRegistry.find("SolvinWindow")
    assert_not_nil entry, "Expected SolvinWindow to be registered"
    assert_eq entry.not_nil!.parent_name, "PanelContainer"
    props = entry.not_nil!.properties.map(&.name)
    assert_includes props, "window_title"
    assert_includes props, "collapse_mode"
    sigs = entry.not_nil!.signals.map(&.name)
    assert_includes sigs, "window_minimized"
    assert_includes sigs, "window_maximized"
    assert_includes sigs, "window_closed"
  end

  test "SolvinWindow live instantiation, property mutation, and clean destruction" do
    win_ptr = Godot::Bridge.construct_object("SolvinWindow")
    assert_false win_ptr.null?, "SolvinWindow must be constructible"
    win = Godot::PanelContainer.new(win_ptr)
    assert_true win.alive?
    win.call("set", "window_title", "SOL.VIN // TEST")
    assert_eq win.call_str("get", "window_title"), "SOL.VIN // TEST"
    win.destroy
    assert_true win.destroyed?
  end

  test "SolvinLineInput and SolvinTextBox live instantiation" do
    li_ptr = Godot::Bridge.construct_object("SolvinLineInput")
    assert_false li_ptr.null?, "SolvinLineInput must be constructible"
    li = Godot::PanelContainer.new(li_ptr)
    li.destroy
    assert_true li.destroyed?

    tb_ptr = Godot::Bridge.construct_object("SolvinTextBox")
    assert_false tb_ptr.null?, "SolvinTextBox must be constructible"
    tb = Godot::PanelContainer.new(tb_ptr)
    tb.destroy
    assert_true tb.destroyed?
  end
end

test_case "Editor", "DesignBiblePlugin is marked as tool EditorPlugin" do
  entry = Godot::ClassRegistry.find("DesignBiblePlugin")
  assert_not_nil entry, "Expected DesignBiblePlugin to be registered"
  assert_eq entry.not_nil!.parent_name, "EditorPlugin"
  assert_true entry.not_nil!.is_tool, "DesignBiblePlugin must have is_tool == true"
end

describe "Addon In-Editor Test Suite" do
  it "registers Solvin* in-editor tests with Lapis::Test" do
    tests = Registry.all_tests
    tests.should_not be_empty
  end
end
