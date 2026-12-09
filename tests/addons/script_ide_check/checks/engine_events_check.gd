## Checks of what the Engine only does for a script editor that has the focus or is visible (shortcuts, Rename Symbol,
## theme and translation changes), which the editors in the split view are not by themselves.
## -----
## godot --headless --editor --path tests
@tool
extends Check

var shortcut_plugin: ShortcutPlugin = ShortcutPlugin.new()

## A shortcut of a context menu plugin of the code editor, which the Engine only handles while the focus is inside of the script editor.
class ShortcutPlugin extends EditorContextMenuPlugin:
	var calls: int = 0
	## The file to close with the shortcut (if any).
	var close_path: String = ""
	var event: InputEventKey = InputEventKey.new()

	func _init() -> void:
		event.keycode = KEY_K
		event.ctrl_pressed = true
		event.alt_pressed = true
		event.shift_pressed = true

		var shortcut: Shortcut = Shortcut.new()
		shortcut.events = [event]
		add_menu_shortcut(shortcut, on_shortcut)

	func _popup_menu(_paths: PackedStringArray) -> void:
		pass

	func on_shortcut(_context: Variant) -> void:
		calls += 1

		if (!close_path.is_empty()):
			EditorInterface.get_script_editor().close_file(close_path)
			close_path = ""

func _enter_tree() -> void:
	plugin.add_context_menu_plugin(EditorContextMenuPlugin.CONTEXT_SLOT_SCRIPT_EDITOR_CODE, shortcut_plugin)

func _exit_tree() -> void:
	plugin.remove_context_menu_plugin(shortcut_plugin)

## Rename Symbol (F2) opens the rename control of the Find in Files dock and focuses its name.
func check_rename_symbol_in_pane() -> void:
	await open_all([A, B])

	await rename_symbol_at_func(B)
	check("rename symbol works without a split (the check itself works)", get_rename_text(), "b_func")

	await toggle_split()

	for path: String in [B, A]:
		await rename_symbol_at_func(path)
		check("rename symbol works in the pane of " + path, get_rename_text(), path.get_file().get_basename() + "_func")

func check_shortcut_in_pane() -> void:
	await open_all([A, B])

	await focus(B)
	await press_shortcut()
	check("the shortcut works without a split (the check itself works)", shortcut_plugin.calls, 1)

	await toggle_split()

	for path: String in [B, A]:
		var focus_mode: Control.FocusMode = editors[path].focus_mode
		await focus(path)

		await press_shortcut()

		check("the shortcut works in the pane of " + path, shortcut_plugin.calls, 1)
		check("the code editor of " + path + " has the focus again", get_viewport().gui_get_focus_owner(), editors[path].get_base_editor())
		check("the focus mode of " + path + " is restored", editors[path].focus_mode, focus_mode)

## A shortcut that closes the script of its pane frees the script editor that has the focus for it.
func check_shortcut_closes_script_in_pane() -> void:
	await open_split([A, B, C])

	await focus(B)
	shortcut_plugin.close_path = B
	await press_shortcut()

	check("is still open", split_view.is_open(), true)
	check("main shows the selected script", shows(split_view.main_pane, A), true)
	check("the split script stays", shows(split_view.split_pane, C), true)

	await focus(C)
	shortcut_plugin.close_path = C
	await press_shortcut()

	check("is closed", split_view.is_open(), false)
	check("the remaining script is home", is_home(A), true)

## The warnings and errors of a script are rebuilt by its script editor when the theme changed (with the colors of the theme).
func check_external_change_keeps_focus() -> void:
	await open_all([C, B, A])
	await focus(A)
	await verify_focus_after_external_change("the current script")

func check_external_change_keeps_focus_in_pane() -> void:
	await open_all([C, B, A])
	await toggle_split()
	await focus(A)
	await verify_focus_after_external_change("the split script")

## Returning to the window reloads the script that was changed on disk.
func verify_focus_after_external_change(what: String) -> void:
	var hidden: CodeEdit = editors[C].get_base_editor()
	var content: String = FileAccess.get_file_as_string(C)
	check("the changed script is hidden", hidden.is_visible_in_tree(), false)

	# The modified time only has seconds.
	OS.delay_msec(1100)
	write(C, content + "\n# external")
	await refocus_window()

	check("the changed script is reloaded", hidden.text.ends_with("# external"), true)
	check(what + " has the focus", editors[A].get_base_editor().has_focus(), true)
	check(what + " is the current one", current(), editors[A])

	OS.delay_msec(1100)
	write(C, content)
	await refocus_window()

func write(path: String, content: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(content)
	file.close()

func refocus_window() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await frames(3)
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await frames(8)

func check_theme_refresh_in_pane() -> void:
	await verify_refresh_in_pane(change_theme)

## The warnings and errors of a script are rebuilt by its script editor when the translation changed (with the new texts).
func check_translation_refresh_in_pane() -> void:
	await verify_refresh_in_pane(change_translation)

func verify_refresh_in_pane(change: Callable) -> void:
	await open_all([A, B, C])

	await wait_for_validation()
	mark_panels_stale(C)
	await change.call()
	check("the panels are refreshed without a split (the check itself works)", has_stale_panels(C), false)

	# The main script is not next to the split script, so selecting the split script by accident can not end up there again.
	await toggle_split()
	await open(A)

	var tab_changes: Array[int] = [0]
	var count_tab_change: Callable = func(_tab: int) -> void: tab_changes[0] += 1
	tab_container.tab_changed.connect(count_tab_change)

	await wait_for_validation()
	for path: String in [A, C]:
		mark_panels_stale(path)
	await change.call()

	tab_container.tab_changed.disconnect(count_tab_change)

	for path: String in [A, C]:
		check("the panels in the pane of " + path + " are refreshed", has_stale_panels(path), false)

	check("no other script was selected", tab_changes[0], 0)
	check("main still shows its script", shows(split_view.main_pane, A), true)
	check("split still shows its script", shows(split_view.split_pane, C), true)
	check("the script tabs stay hidden", tab_container.visible, false)

#region Helper
func press_shortcut() -> void:
	shortcut_plugin.calls = 0
	await press(shortcut_plugin.event)

## Puts the caret on the name of the function of the file and presses the default shortcut of Rename Symbol.
func rename_symbol_at_func(path: String) -> void:
	await focus(path)

	var code_edit: CodeEdit = editors[path].get_base_editor()
	var line: int = code_edit.get_text().split("\n").find("func " + path.get_file().get_basename() + "_func() -> void:")
	code_edit.set_caret_line(line)
	code_edit.set_caret_column(7)

	var event: InputEventKey = InputEventKey.new()
	event.keycode = KEY_F2
	await press(event)

## The symbol name in the rename control, when it has the focus.
func get_rename_text() -> String:
	var line_edit: LineEdit = get_viewport().gui_get_focus_owner() as LineEdit
	if (line_edit == null):
		return ""

	return line_edit.text

## Sets a theme on the script editor and removes it again, which notifies every control below the same way an editor theme change does.
func change_theme() -> void:
	script_editor.theme = Theme.new()
	await frames(2)
	script_editor.theme = null
	await frames(2)

## Notifies every node about a changed translation, the same way the TranslationServer does it when the locale changed.
func change_translation() -> void:
	get_tree().notification(MainLoop.NOTIFICATION_TRANSLATION_CHANGED)
	await frames(2)

## The warnings and errors panels of the file, which are next to its code editor.
func get_panels(path: String) -> Array[RichTextLabel]:
	var panels: Array[RichTextLabel] = []
	for child: Node in editors[path].get_base_editor().get_parent().get_parent().get_children():
		if (child is RichTextLabel):
			panels.push_back(child)

	return panels

## The script editors validate their script a moment after it changed or was selected, which also rebuilds the panels.
func wait_for_validation() -> void:
	var delay: float = EditorInterface.get_editor_settings().get_setting("text_editor/completion/idle_parse_delay")
	await get_tree().create_timer(delay + 0.5).timeout

func mark_panels_stale(path: String) -> void:
	for panel: RichTextLabel in get_panels(path):
		panel.clear()
		panel.add_text("stale")

func has_stale_panels(path: String) -> bool:
	var panels: Array[RichTextLabel] = get_panels(path)
	check("the file has a warnings and errors panel", panels.size(), 2)

	for panel: RichTextLabel in panels:
		if (panel.get_parsed_text().contains("stale")):
			return true

	return false
#endregion
