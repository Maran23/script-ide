## Checks of the override popup: the functions of the super classes, choosing them with the keyboard and generating them.
## -----
## godot --headless --editor --path tests
@tool
extends Check

const OverridePopup := preload("uid://c4w55j4jswg2t")

func check_override_generates_function() -> void:
	await open(A)
	var code_edit: CodeEdit = editors[A].get_base_editor()
	var source: String = code_edit.text

	var popup: OverridePopup = await open_override()
	check("the popup is shown", popup.visible, true)
	check("the popup lists the functions of the super classes", get_functions(popup).has("_ready()"), true)
	check("the popup lists no function of the script", get_functions(popup).has("a_func()"), false)

	popup.filter_txt.text = "_ready"
	popup.filter_txt.text_changed.emit(popup.filter_txt.text)
	await frames(2)

	var down: InputEventKey = InputEventKey.new()
	down.keycode = KEY_DOWN
	for attempt: int in 5:
		if (get_cursor_text(popup) == "_ready()"):
			break
		await press(down)
	check("down moves the cursor to the function", get_cursor_text(popup), "_ready()")

	var space: InputEventKey = InputEventKey.new()
	space.keycode = KEY_SPACE
	await press(space)
	check("space selects the function", popup.selections.keys(), ["_ready()"])
	check("ok can be pressed", popup.ok_btn.disabled, false)

	var enter: InputEventKey = InputEventKey.new()
	enter.keycode = KEY_ENTER
	await press(enter)

	check("enter generates the function", code_edit.text.ends_with("\nfunc _ready() -> void:\n\tpass\n"), true)
	check("the popup is hidden", popup.visible, false)

	code_edit.text = source
	code_edit.tag_saved_version()
	await frames(2)

#region Helper
func open_override() -> OverridePopup:
	script_ide.open_override_popup()
	await frames(4)

	return script_ide.override_popup

## The text of every function in the tree.
func get_functions(popup: OverridePopup) -> Array[String]:
	var functions: Array[String] = []
	for class_item: TreeItem in popup.class_func_tree.get_root().get_children():
		for func_item: TreeItem in class_item.get_children():
			functions.push_back(func_item.get_text(0))

	return functions

func get_cursor_text(popup: OverridePopup) -> String:
	var item: TreeItem = popup.class_func_tree.get_selected()
	if (item == null):
		return ""

	return item.get_text(0)
#endregion
