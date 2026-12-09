## Checks of the tab bar: the tabs of the scripts, the split tab and how both react to the mouse, shortcuts and changes.
## -----
## godot --headless --editor --path tests
@tool
extends Check

func check_tabs_follow_scripts() -> void:
	await open_all([A, B, C])

	check("there is a tab for every script", tab_bar.get_tab_count(), 3)
	check("the tabs show the scripts in order", get_tab_texts(), ["a.gd", "b.gd", "c.gd"])
	check("the tab of the current script is selected", tab_bar.get_tab(2).button_pressed, true)
	check("the popup button shows the script count", tab_bar.popup_btn.text, "(3)")

	await open(A)
	check("the tab of the newly selected script is selected", tab_bar.get_tab(0).button_pressed, true)
	check("only one tab is selected", get_tabs().filter(is_pressed).size(), 1)

func check_tab_mouse_actions() -> void:
	await open_all([A, B, C])

	await click(tab_bar.get_tab(0), MOUSE_BUTTON_LEFT)
	check("a left click selects the script", current(), editors[A])

	await click(tab_bar.get_tab(1), MOUSE_BUTTON_MIDDLE)
	await frames(2)
	check("a middle click closes the script", get_tab_texts(), ["a.gd", "c.gd"])

	tab_bar.get_tab(1).close_button.pressed.emit()
	await frames(4)
	check("the close button closes the script", get_tab_texts(), ["a.gd"])

func check_split_tab_mouse_actions() -> void:
	await open_split([A, B, C])

	await click(tab_bar.split_btn, MOUSE_BUTTON_MIDDLE)
	check("a middle click on the split tab closes the split", split_view.is_open(), false)
	check("the split script is the current one", current(), editors[C])
	check("every editor is back in its script editor", is_home(A) && is_home(B) && is_home(C), true)
	check("no script was closed", tab_bar.get_tab_count(), 3)

	await click(tab_bar.split_btn, MOUSE_BUTTON_LEFT)
	check("a left click on the split tab splits", split_view.is_open(), true)

	tab_bar.split_btn.close_button.pressed.emit()
	await frames(2)
	check("the close button of the split tab closes the split", split_view.is_open(), false)
	check("no script was closed", tab_bar.get_tab_count(), 3)

	await click(tab_bar.split_btn, MOUSE_BUTTON_LEFT)
	await click(tab_bar.split_btn, MOUSE_BUTTON_RIGHT)
	await frames(2)
	check("a right click on the split tab closes the split script", get_tab_texts(), ["a.gd", "b.gd"])
	check("the split is closed with its script", split_view.is_open(), false)

	await click(tab_bar.split_btn, MOUSE_BUTTON_LEFT)
	check("a left click on the split tab splits again", split_view.is_open(), true)
	await click(tab_bar.split_btn, MOUSE_BUTTON_LEFT)
	check("a left click on the pressed split tab closes the split", split_view.is_open(), false)

func check_split_tab_shows_script() -> void:
	await open_all([A, B])
	var split_icon: Texture2D = tab_bar.split_btn.icon
	await toggle_split()

	var index: int = 1
	check("the split tab shows the name", tab_bar.split_btn.text, tab_bar.scripts_item_list.get_item_text(index))
	check("the split tab shows the icon", tab_bar.split_btn.icon, tab_bar.scripts_item_list.get_item_icon(index))
	check("the split tab shows the path", tab_bar.split_btn.tooltip_text, tab_bar.scripts_item_list.get_item_tooltip(index))
	check("the split tab has a close button", tab_bar.split_btn.has_close_button(), true)

	await toggle_split()

	check("the split tab has no name", tab_bar.split_btn.text, "")
	check("the split tab shows the split icon", tab_bar.split_btn.icon, split_icon)
	check("the split tab has no path", tab_bar.split_btn.tooltip_text, "")
	check("the split tab has no close button", tab_bar.split_btn.has_close_button(), false)

## The close button is drawn on top of a tab, so a tab with one is wider by the space it covers.
func check_close_button_space() -> void:
	await open_all([A, B])

	check("only the selected tab has a close button", get_tabs().map(has_close_button), [false, true])
	verify_close_space("selected tab")

	tab_bar.show_close_button_always = true
	await frames(2)
	check("every tab has a close button", get_tabs().map(has_close_button), [true, true])
	verify_close_space("every tab")

	# A new tab gets its close button before it gets its text and icon.
	await open(C)
	check("the new tab has a close button", get_tabs().map(has_close_button), [true, true, true])
	verify_close_space("new tab")

	tab_bar.show_close_button_always = false
	await frames(2)
	check("only the selected tab has a close button again", get_tabs().map(has_close_button), [false, false, true])
	verify_close_space("hidden close buttons")

	await toggle_split()
	check("the split tab has room for its close button", get_close_space_error(tab_bar.split_btn), 0.0)

func check_unsaved_marker() -> void:
	await open_all([A, B])

	var code_edit: CodeEdit = editors[B].get_base_editor()
	code_edit.insert_text_at_caret("#")
	await frames(2)
	check("the tab shows the unsaved marker", tab_bar.get_tab(1).text.ends_with("(*)"), true)
	check("the tab has room for its close button with the marker", get_close_space_error(tab_bar.get_tab(1)), 0.0)

	code_edit.undo()
	await frames(2)
	check("the tab shows no unsaved marker after undo", tab_bar.get_tab(1).text.ends_with("(*)"), false)

	await toggle_split()
	await focus(B)

	code_edit.insert_text_at_caret("#")
	await frames(2)
	check("the split tab shows the unsaved marker", tab_bar.split_btn.text.ends_with("(*)"), true)
	check("the split tab has room for its close button with the marker", get_close_space_error(tab_bar.split_btn), 0.0)
	check("the main tab shows no unsaved marker", tab_bar.get_tab(0).text.ends_with("(*)"), false)

	code_edit.undo()
	await frames(2)
	check("the split tab shows no unsaved marker after undo", tab_bar.split_btn.text.ends_with("(*)"), false)

func check_drag_reorder() -> void:
	await open_all([A, B, C])

	tab_bar.on_drag_drop(0, 2)
	await frames(2)
	check("the tabs are reordered", get_tab_texts(), ["b.gd", "c.gd", "a.gd"])
	check("the scripts are reordered", tab_container.get_tab_control(2), editors[A])
	check("the current script stays", current(), editors[C])

	await focus(C)
	await toggle_split()
	tab_bar.on_drag_drop(2, 0)
	await frames(2)

	check("the tabs are reordered while split", get_tab_texts(), ["a.gd", "b.gd", "c.gd"])
	check("only the tab of the split script is hidden", get_tabs().map(is_visible), [true, true, false])
	check("split still shows its script", shows(split_view.split_pane, C), true)

func check_drag_data() -> void:
	await open_split([A, B])

	await drag(tab_bar.split_btn)
	check("the split tab can not be dragged", get_viewport().gui_is_dragging(), false)
	await drop(tab_bar.split_btn)

	var tab: CustomTab = tab_bar.get_tab(0)
	await drag(tab)
	check("a tab can be dragged", get_viewport().gui_is_dragging(), true)

	var data: Dictionary = get_viewport().gui_get_drag_data()
	check("a tab is dragged like the script list does it", data.get("type"), "script_list_element")
	check("a tab drags its script editor", data.get("script_list_element"), editors[A])
	check("a tab drags its index", data.get("index"), 0)

	await drop(tab)
	check("dropping a tab onto itself changes nothing", get_tab_texts(), ["a.gd", "b.gd"])

func check_singleline_hides_split_tab() -> void:
	await open_all([A, B, C])

	tab_bar.is_singleline_tabs = true
	await toggle_split()
	await frames(2)

	check("the tab of the split script is hidden", tab_bar.get_tab(2).visible, false)

	await open(A)
	await frames(2)
	check("the tab of the split script stays hidden", tab_bar.get_tab(2).visible, false)
	check("the tab of the main script is shown", tab_bar.get_tab(0).visible, true)

	tab_bar.is_singleline_tabs = false
	await frames(2)
	check("the tab of the split script is hidden in multiple lines", tab_bar.get_tab(2).visible, false)

func check_cycle_shortcut() -> void:
	await open_split([A, B, C])

	await press(tab_bar.tab_cycle_forward_shc.events[0])
	check("the forward shortcut skips the split script", current(), editors[A])

	await press(tab_bar.tab_cycle_backward_shc.events[0])
	check("the backward shortcut skips the split script", current(), editors[B])

func check_filter_cleared_on_tab_select() -> void:
	await open_all([A, B, C])

	await filter("a.gd")
	check("the script list is filtered", tab_bar.scripts_item_list.item_count, 1)

	await click(tab_bar.get_tab(1), MOUSE_BUTTON_LEFT)
	check("selecting a tab clears the filter", tab_bar.script_filter_txt.text, "")
	check("the selected script is the current one", current(), editors[B])
	check("the tabs are still complete", get_tab_texts(), ["a.gd", "b.gd", "c.gd"])

func check_typing_while_filtered() -> void:
	await open_all([A, B, C])
	await filter("a.gd")

	var code_edit: CodeEdit = editors[C].get_base_editor()
	code_edit.insert_text_at_caret("#")
	await frames(2)
	check("the tab shows the unsaved marker", get_tab_texts(), ["a.gd", "b.gd", "c.gd(*)"])

	code_edit.undo()
	await frames(2)

func check_open_and_close_while_filtered() -> void:
	await open_all([A, B])

	await filter("a.gd")
	await open(C)
	check("the opened script has a tab", get_tab_texts(), ["a.gd", "b.gd", "c.gd"])

	await filter("a.gd")
	script_editor.close_file(B)
	await frames(4)
	check("only the closed script has no tab", get_tab_texts(), ["a.gd", "c.gd"])

func check_split_while_filtered() -> void:
	await open_all([A, B, C])
	await filter("a.gd")
	await toggle_split()
	check("the split tab shows the script", tab_bar.split_btn.text, "c.gd")

	await filter("a.gd")
	await click(tab_bar.split_btn, MOUSE_BUTTON_MIDDLE)
	check("a middle click selects the split script", current(), editors[C])

	await toggle_split()
	await filter("a.gd")
	await click(tab_bar.split_btn, MOUSE_BUTTON_RIGHT)
	await frames(2)
	check("a right click closes the split script", get_tab_texts(), ["a.gd", "b.gd"])

## While the split script is the current one, the tab of the main script stays selected.
func check_main_tab_while_split_is_current() -> void:
	await open_split([A, B, C, D])
	script_editor.goto_help("class_name:Node")
	await frames(2)
	await focus(D)

	check("the split script is the current one", current(), editors[D])
	check("main shows a script again", split_view.main_pane.is_empty(), false)
	verify_main_tab_selected()

	script_editor.close_file(A)
	await frames(4)
	verify_main_tab_selected()

	await focus(D)
	var main_editor: ScriptEditorBase = split_view.main_pane.editor_base
	await click(tab_bar.get_tab(split_view.get_index_of(main_editor)), MOUSE_BUTTON_LEFT)
	check("a left click selects the main script", current(), main_editor)
	check("split still shows its script", shows(split_view.split_pane, D), true)

## The context menu of the Engine applies to the current script.
func check_right_click_main_tab_while_split_is_current() -> void:
	await open_split([A, B, C])
	await focus(C)

	await click(tab_bar.get_tab(1), MOUSE_BUTTON_RIGHT)
	check("the clicked script is the current one", current(), editors[B])

	for popup: Node in script_editor.find_children("*", "PopupMenu", true, false):
		popup.hide()
	await frames(2)

#region Helper
func is_pressed(tab: CustomTab) -> bool:
	return tab.button_pressed

func verify_main_tab_selected() -> void:
	var pressed: Array[Node] = get_tabs().filter(is_pressed)
	check("only one tab is selected", pressed.size(), 1)
	check("the tab of the main script is selected", pressed[0].get_index(), split_view.get_index_of(split_view.main_pane.editor_base))

func is_visible(tab: CustomTab) -> bool:
	return tab.visible

func has_close_button(tab: CustomTab) -> bool:
	return tab.has_close_button()

func verify_close_space(what: String) -> void:
	for tab: CustomTab in get_tabs():
		check("the tab " + tab.text + " has the right space for its close button (" + what + ")", get_close_space_error(tab), 0.0)

## How far the width for the close button is off, by computing it again from the current text and icon.
func get_close_space_error(tab: CustomTab) -> float:
	var width: float = tab.custom_minimum_size.x
	tab.update_close_space()
	var error: float = tab.custom_minimum_size.x - width
	tab.custom_minimum_size.x = width

	return error
#endregion
