## Checks of the split view: which script is shown where, when scripts are selected, closed or moved, and when the
## script editor moves (floating) or Script-IDE is disabled.
## -----
## godot --headless --editor --path tests
@tool
extends Check

func check_split_needs_two_scripts() -> void:
	await open(A)
	check("splitting needs another script", tab_bar.split_btn.disabled, true)

	script_editor.goto_help("class_name:Node")
	await open(A)
	check("a help page is not a script to split with", tab_bar.split_btn.disabled, true)

	await open(B)
	check("splitting is possible with two scripts", tab_bar.split_btn.disabled, false)

func check_open_and_close() -> void:
	await open_split([A, B, C])

	check("is open", split_view.is_open(), true)
	check("split shows the current script", shows(split_view.split_pane, C), true)
	check("main shows the previous script", shows(split_view.main_pane, B), true)
	check("the main script is the current one", current(), editors[B])
	check("the script tabs are hidden", tab_container.visible, false)
	check("split tab is pressed", tab_bar.split_btn.button_pressed, true)
	check("the tab of the split script is hidden", tab_bar.get_tab(2).visible, false)

	await toggle_split()

	check("is closed", split_view.is_open(), false)
	check("every editor is back in its script editor", is_home(A) && is_home(B) && is_home(C), true)
	check("the script tabs are shown", tab_container.visible, true)
	check("split tab is released", tab_bar.split_btn.button_pressed, false)
	check("the tab of the split script is shown", tab_bar.get_tab(2).visible, true)

func check_main_follows_current() -> void:
	await open_split([A, B, C])

	await open(A)

	check("main shows the selected script", shows(split_view.main_pane, A), true)
	check("the previous main editor is back", is_home(B), true)
	check("split still shows its script", shows(split_view.split_pane, C), true)

func check_focus_selects_pane() -> void:
	await open_split([A, B])

	await focus(B)
	check("the clicked split script is the current one", current(), editors[B])
	check("main still shows its script", shows(split_view.main_pane, A), true)

	await focus(A)
	check("the clicked main script is the current one", current(), editors[A])
	check("split still shows its script", shows(split_view.split_pane, B), true)

func check_close_main_script() -> void:
	await open_split([A, B, C])

	script_editor.close_file(B)
	await frames(4)

	check("is still open", split_view.is_open(), true)
	check("split still shows its script", shows(split_view.split_pane, C), true)
	check("main shows the remaining script", shows(split_view.main_pane, A), true)
	check("main holds only one editor", split_view.main_pane.get_child_count(), 1)
	check("the script tabs are hidden", tab_container.visible, false)

func check_close_split_script() -> void:
	await open_split([A, B, C])

	script_editor.close_file(C)
	await frames(4)

	check("is closed", split_view.is_open(), false)
	check("every editor is back in its script editor", is_home(A) && is_home(B), true)
	check("the script tabs are shown", tab_container.visible, true)
	check("split tab is released", tab_bar.split_btn.button_pressed, false)

## The Engine does not tell when it closes a file that is not a script.
func check_close_text_file_in_main() -> void:
	await open_split([A, B])
	await open(JSON_FILE)

	check("main shows the text file", shows(split_view.main_pane, JSON_FILE), true)

	script_editor.close_file(JSON_FILE)
	await frames(4)

	check("is still open", split_view.is_open(), true)
	check("split still shows its script", shows(split_view.split_pane, B), true)
	check("main shows the remaining script", shows(split_view.main_pane, A), true)
	check("main holds only one editor", split_view.main_pane.get_child_count(), 1)

func check_close_text_file_in_split() -> void:
	await open_split([A, JSON_FILE])

	check("split shows the text file", shows(split_view.split_pane, JSON_FILE), true)

	script_editor.close_file(JSON_FILE)
	await frames(4)

	check("is closed", split_view.is_open(), false)
	check("the main editor is back in its script editor", is_home(A), true)
	check("the script tabs are shown", tab_container.visible, true)

func check_help_page_in_main() -> void:
	await open_split([A, B])

	script_editor.goto_help("class_name:Node")
	await frames(2)

	check("the help page is the current one", current(), null)
	check("main is empty", split_view.main_pane.is_empty(), true)
	check("the script tabs show the help page", tab_container.visible, true)

	await focus(B)

	check("is still open", split_view.is_open(), true)
	check("the clicked split script is the current one", current(), editors[B])
	check("main shows the closest script", shows(split_view.main_pane, A), true)
	check("the script tabs are hidden", tab_container.visible, false)

## The Engine focuses the next script before the closed one is completely gone.
func check_close_split_script_in_front_of_main() -> void:
	await open_all([A, B, C])
	await open(A)
	await toggle_split()
	await focus(B)

	script_editor.close_file(A)
	await frames(4)

	check("is closed", split_view.is_open(), false)
	check("the remaining scripts are home", is_home(B) && is_home(C), true)

func check_close_script_in_front_of_panes() -> void:
	await open_all([A, B, C])
	await open(B)
	await toggle_split()
	await open(C)

	tab_bar.close_script(0)
	await frames(4)

	check("split still shows its script", shows(split_view.split_pane, B), true)
	check("main still shows its script", shows(split_view.main_pane, C), true)

func check_close_main_script_while_split_is_current() -> void:
	await open_split([A, B, C])
	await focus(C)

	script_editor.close_file(B)
	await frames(4)

	check("is still open", split_view.is_open(), true)
	check("split still shows its script", shows(split_view.split_pane, C), true)
	check("main shows the remaining script", shows(split_view.main_pane, A), true)

## The help page is not a script, so the main view has to let go of the closed one.
func check_close_main_script_next_to_help_page() -> void:
	script_editor.goto_help("class_name:Node")
	await frames(2)
	var help_page: Control = tab_container.get_current_tab_control()

	await open_all([A, B])
	await open(A)
	await toggle_split()
	check("main shows the next script", shows(split_view.main_pane, B), true)

	tab_bar.get_tab(help_page.get_index()).button_pressed = true
	await frames(4)
	tab_bar.close_script(split_view.get_index_of(editors[B]))
	await frames(4)

	check("the help page is the current one", tab_container.get_current_tab_control(), help_page)
	check("is still open", split_view.is_open(), true)
	check("the main view is empty", split_view.main_pane.get_child_count(), 0)
	check("the script tabs show the help page", tab_container.visible, true)

## The Engine does not change the tab, when it goes back to the split script that already is the current one.
func check_close_main_script_after_help_page() -> void:
	await open_all([A, B])
	await open(A)
	await toggle_split()
	script_editor.goto_help("class_name:Node")
	await frames(2)
	await open(A)
	await frames(2)
	check("main shows the other script", shows(split_view.main_pane, B), true)

	script_editor.close_file(B)
	await frames(4)

	check("the split is closed, as no other script is left", split_view.is_open(), false)
	check("the remaining script is home", is_home(A), true)
	check("the script tabs are shown", tab_container.visible, true)

## Filling the main view must not count as navigating.
func check_history_forward_to_help_page() -> void:
	script_editor.goto_help("class_name:Node")
	await frames(2)
	var help_page: Control = tab_container.get_current_tab_control()

	await open_split([A, B, C])
	await focus(C)
	tab_bar.get_tab(help_page.get_index()).button_pressed = true
	await frames(4)
	check("the help page is the current one", tab_container.get_current_tab_control(), help_page)

	for step: int in tab_container.get_tab_count():
		if (current() != editors[C]):
			await press_history_button("Go to previous edited document.")

	check("the split script is the current one", current(), editors[C])
	check("main shows the closest script", shows(split_view.main_pane, B), true)
	check("the split script has the focus", editors[C].get_base_editor().has_focus(), true)

	await press_history_button("Go to next edited document.")
	check("forward shows the help page again", tab_container.get_current_tab_control(), help_page)

func press_history_button(tooltip: String) -> void:
	for button: Button in script_editor.find_children("*", "Button", true, false):
		if (button.tooltip_text == tooltip):
			button.pressed.emit()

	await frames(6)

## The save dialog closes the split script while no script is the current one for a moment.
func check_close_all_with_unsaved_split_script() -> void:
	await open_split([A, B, C])
	await focus(C)
	# Unsaved, but saving it does not change the file.
	var code_edit: CodeEdit = editors[C].get_base_editor()
	code_edit.insert_text_at_caret("#")
	code_edit.backspace()
	await frames(2)

	# Opens the menu, as it is only filled then.
	await click(tab_bar.get_tab(1), MOUSE_BUTTON_RIGHT)
	await focus(C)
	var closed_all: bool = false
	for menu: PopupMenu in script_editor.find_children("*", "PopupMenu", true, false):
		for index: int in menu.item_count:
			if (!closed_all && menu.get_item_text(index) == "Close All"):
				closed_all = true
				menu.hide()
				menu.id_pressed.emit(menu.get_item_id(index))
	check("close all was triggered", closed_all, true)
	await frames(2)

	var confirmed: bool = false
	for dialog: ConfirmationDialog in script_editor.find_children("*", "ConfirmationDialog", true, false):
		if (dialog.visible):
			confirmed = true
			dialog.hide()
			dialog.confirmed.emit()
	check("the save dialog was confirmed", confirmed, true)
	await frames(6)

	check("every document is closed", tab_bar.get_tab_count(), 0)
	check("is closed", split_view.is_open(), false)

func check_popup_position() -> void:
	await open_split([A, B])

	var event: InputEventKey = InputEventKey.new()
	event.keycode = KEY_F35
	event.pressed = true
	get_viewport().push_input(event)

	for path: String in [A, B]:
		var code_edit: Control = editors[path].get_base_editor()
		check("the script editor of " + path + " is at its code editor", editors[path].global_position, code_edit.global_position)

	event.pressed = false
	get_viewport().push_input(event)

## Floating moves the script editor (with the split view) into its own window and back, which leaves and enters the tree.
## The real "Make Floating" can not run headless (there is no screen for the window), so the script editor is moved the same way.
func check_floating_script_editor() -> void:
	await open_split([A, B, C])

	var dock: Node = script_editor.get_parent()
	var index: int = script_editor.get_index()
	var window: Window = Window.new()
	window.size = Vector2i(1200, 800)
	get_tree().root.add_child(window)

	script_editor.reparent(window)
	script_editor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await frames(4)

	check("is still open", split_view.is_open(), true)
	check("split still shows its script", shows(split_view.split_pane, C), true)
	check("main still shows its script", shows(split_view.main_pane, B), true)

	await open(A)
	check("main follows the current script in the window", shows(split_view.main_pane, A), true)

	await focus(C)
	check("the clicked split script is the current one in the window", current(), editors[C])

	script_editor.close_file(B)
	await frames(4)
	check("a closed script is gone in the window", get_tab_texts(), ["a.gd", "c.gd"])

	script_editor.reparent(dock)
	dock.move_child(script_editor, index)
	window.queue_free()
	await frames(4)

	check("is still open after docking", split_view.is_open(), true)
	check("split still shows its script after docking", shows(split_view.split_pane, C), true)
	check("main still shows its script after docking", shows(split_view.main_pane, A), true)

func check_disable_plugin_while_split() -> void:
	await open_split([A, B, C])

	EditorInterface.set_plugin_enabled("script-ide", false)
	await frames(4)

	check("every editor is back in its script editor", is_home(A) && is_home(B) && is_home(C), true)
	check("the script tabs are back", tab_container.get_parent() is SplitView, false)
	check("the script tabs are shown", tab_container.visible, true)
	check("the split view is gone", script_editor.find_children("*", "HSplitContainer", true, false).any(func(node: Node) -> bool: return node is SplitView), false)

	EditorInterface.set_plugin_enabled("script-ide", true)
	await frames(4)
