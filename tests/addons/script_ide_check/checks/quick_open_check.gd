## Checks of the quick open popup: the files of a category, filtering them, switching the category and opening a file.
## -----
## godot --headless --editor --path tests
@tool
extends Check

const QuickOpenPopup := preload("uid://cgwp4rl1udqbb")

func check_quick_open_scripts() -> void:
	var popup: QuickOpenPopup = await open_quick_open(QuickOpenPopup.Category.GDSCRIPTS)
	check("the popup is shown", popup.visible, true)
	check("the popup lists the scripts of the project (without addons)", get_item_texts(popup), ["a.gd - (files)", "b.gd - (files)", "c.gd - (files)", "d.gd - (files)"])

	var key_c: InputEventKey = InputEventKey.new()
	key_c.keycode = KEY_C
	key_c.unicode = "c".unicode_at(0)
	await press(key_c)
	check("the filter narrows the list", get_item_texts(popup), ["c.gd - (files)"])

	var enter: InputEventKey = InputEventKey.new()
	enter.keycode = KEY_ENTER
	await press(enter)

	check("enter opens the selected file", script_editor.get_current_script().resource_path, C)
	check("the popup is hidden", popup.visible, false)

func check_quick_open_cycle_category() -> void:
	var popup: QuickOpenPopup = await open_quick_open(QuickOpenPopup.Category.ALL)

	await press(script_ide.tab_cycle_backward_shc.events[0])
	check("cycling backwards wraps around to the last category", popup.filter_bar.current_tab, popup.filter_bar.get_tab_count() - 1)

	await press(script_ide.tab_cycle_forward_shc.events[0])
	check("cycling forward wraps around to the first category", popup.filter_bar.current_tab, 0)

	await press(script_ide.tab_cycle_forward_shc.events[0])
	check("cycling forward selects the next category", popup.filter_bar.current_tab, 1)

	popup.hide()
	await frames(2)

#region Helper
func open_quick_open(category: QuickOpenPopup.Category) -> QuickOpenPopup:
	script_ide.open_quick_search_popup(category)
	await frames(4)

	return script_ide.quick_open_popup

func get_item_texts(popup: QuickOpenPopup) -> Array[String]:
	var texts: Array[String] = []
	for index: int in popup.files_list.item_count:
		texts.push_back(popup.files_list.get_item_text(index))

	return texts
#endregion
