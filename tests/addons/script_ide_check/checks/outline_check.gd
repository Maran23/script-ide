## Checks of the outline: the members of the current script, going to them, and filtering them by type.
## -----
## godot --headless --editor --path tests
@tool
extends Check

func check_outline_shows_members() -> void:
	await open(A)

	check("the outline shows the members of the script", get_outline_texts(), ["a_func()", "color"])

func check_outline_follows_pane() -> void:
	await open_split([A, B])

	await focus(B)
	check("the outline shows the clicked split script", get_outline_texts(), ["b_func()", "color"])

	await focus(A)
	check("the outline shows the clicked main script", get_outline_texts(), ["a_func()", "color"])

func check_outline_goes_to_member() -> void:
	await open(A)

	var code_edit: CodeEdit = editors[A].get_base_editor()
	var lines: Dictionary[String, String] = {"a_func()": "func a_func() -> void:", "color": "var color: Color = Color(1, 0, 0)"}

	for member: String in lines:
		outline_container.outline.item_selected.emit(get_outline_texts().find(member))
		await frames(2)

		check("the caret is on the line of " + member, code_edit.get_line(code_edit.get_caret_line()), lines[member])

## A right click on a type shows only that type, a second one shows every type again.
func check_outline_filter_right_click() -> void:
	await open(A)

	await click(outline_container.func_btn, MOUSE_BUTTON_RIGHT)
	check("only the functions are shown", get_outline_texts(), ["a_func()"])
	check("only the function filter is pressed", outline_container.filter_box.get_children().map(is_pressed).count(true), 1)

	await click(outline_container.func_btn, MOUSE_BUTTON_RIGHT)
	check("every member is shown again", get_outline_texts(), ["a_func()", "color"])
	check("every filter is pressed again", outline_container.filter_box.get_children().all(is_pressed), true)

## The outline shows the types in the outline order, and the types it leaves out first.
func check_outline_order() -> void:
	await open(A)

	var order: PackedStringArray = outline_container.outline_order
	var properties_first: PackedStringArray = OutlineContainer.DEFAULT_ORDER.duplicate()
	properties_first.erase(OutlineContainer.PROPERTIES)
	properties_first.insert(0, OutlineContainer.PROPERTIES)

	outline_container.outline_order = properties_first
	check("the outline follows the order", get_outline_texts(), ["color", "a_func()"])

	var without_funcs: PackedStringArray = properties_first.duplicate()
	without_funcs.erase(OutlineContainer.FUNCS)

	outline_container.outline_order = without_funcs
	check("a type the order leaves out comes first", get_outline_texts(), ["a_func()", "color"])

	outline_container.outline_order = order

#region Helper
func get_outline_texts() -> Array[String]:
	var texts: Array[String] = []
	for index: int in outline_container.outline.item_count:
		texts.push_back(outline_container.outline.get_item_text(index))

	return texts

func is_pressed(button: Button) -> bool:
	return button.button_pressed
#endregion
