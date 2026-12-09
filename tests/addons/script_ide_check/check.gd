## Base of the checks in checks/: a check extends this, and every check_*() without arguments is run by the check
## plugin with a fresh script editor (no open documents), the check helpers and the Script-IDE components at hand.
## -----
## godot --headless --editor --path tests
@tool
class_name Check extends Node

const ScriptIdePlugin := preload("uid://bc0b5v66xdidn")
const SplitView := preload("uid://dixntmagth35c")
const MultilineTabBar := preload("uid://l1rdargfn67o")
const CustomTab := preload("uid://bppomxp4mri2o")
const OutlineContainer := preload("uid://db0be00ai3tfi")

const A: String = "res://files/a.gd"
const B: String = "res://files/b.gd"
const C: String = "res://files/c.gd"
const D: String = "res://files/d.gd"
const JSON_FILE: String = "res://files/data.json"

var failures: int = 0
## The check plugin, which is needed for everything only an EditorPlugin can do.
var plugin: EditorPlugin

var script_editor: ScriptEditor = EditorInterface.get_script_editor()
var script_ide: ScriptIdePlugin
var split_view: SplitView
var tab_bar: MultilineTabBar
var tab_container: TabContainer
var outline_container: OutlineContainer

var mouse_position: Vector2

## The script editor of every file a check opened.
var editors: Dictionary[String, ScriptEditorBase] = {}

func find_script_ide() -> void:
	for child: Node in plugin.get_parent().get_children():
		if (child.get_script() == ScriptIdePlugin):
			script_ide = child
			split_view = script_ide.split_view
			tab_bar = script_ide.multiline_tab_bar
			tab_container = script_ide.old_scripts_tab_container
			outline_container = script_ide.outline_container
			return

## Closes the split view and every open document, the same way the tabs do it.
func reset() -> void:
	find_script_ide()
	split_view.close()

	for attempt: int in 20:
		if (tab_container.get_tab_count() == 0):
			break
		tab_bar.close_script(0)
		await frames(2)

	check("every document is closed", tab_container.get_tab_count(), 0)
	editors.clear()

func check(what: String, actual: Variant, expected: Variant) -> void:
	if (actual == expected):
		return

	failures += 1
	print("FAIL ", what, ": expected ", expected, ", got ", actual)

func frames(count: int) -> void:
	for frame: int in count:
		await get_tree().process_frame

## Opens the file (or selects it when already open) the same way the FileSystem dock does it.
func open(path: String) -> void:
	EditorInterface.edit_resource(load(path))
	await frames(2)

	editors[path] = current()

func open_all(paths: Array[String]) -> void:
	for path: String in paths:
		await open(path)

## Opens the files and splits the last one.
func open_split(paths: Array[String]) -> void:
	await open_all(paths)
	await toggle_split()

## Filters the script list, like typing into its filter does it.
func filter(text: String) -> void:
	tab_bar.script_filter_txt.text = text
	tab_bar.script_filter_txt.text_changed.emit(text)
	await frames(2)

func toggle_split() -> void:
	split_view.toggle()
	await frames(2)

## Clicking into the code editor of the file focuses it.
func focus(path: String) -> void:
	editors[path].get_base_editor().grab_focus()
	await frames(4)

## A real click at the center of the control, after moving the mouse there (buttons only react when hovered).
func click(control: Control, button: MouseButton) -> void:
	var position: Vector2 = control.get_global_rect().get_center()
	await move_mouse(position, 0 as MouseButtonMask)
	push_mouse_button(position, button, true)
	push_mouse_button(position, button, false)
	await frames(4)

## A real drag of the control, which stays in the air until drop() is called.
func drag(control: Control) -> void:
	var position: Vector2 = control.get_global_rect().get_center()
	await move_mouse(position, 0 as MouseButtonMask)
	push_mouse_button(position, MOUSE_BUTTON_LEFT, true)
	await move_mouse(position + Vector2(30, 0), MOUSE_BUTTON_MASK_LEFT)

func drop(control: Control) -> void:
	var position: Vector2 = control.get_global_rect().get_center()
	await move_mouse(position, MOUSE_BUTTON_MASK_LEFT)
	push_mouse_button(position, MOUSE_BUTTON_LEFT, false)
	await frames(4)

func move_mouse(position: Vector2, button_mask: MouseButtonMask) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = position
	event.global_position = position
	# A drag only starts after the mouse moved far enough, which is summed up from this.
	event.relative = position - mouse_position
	event.button_mask = button_mask
	mouse_position = position
	get_viewport().push_input(event)
	await frames(2)

func push_mouse_button(position: Vector2, button: MouseButton, pressed: bool) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.position = position
	event.global_position = position
	event.pressed = pressed
	if (pressed):
		event.button_mask = (1 << (button - 1)) as MouseButtonMask
	get_viewport().push_input(event)

## Releases the key a frame later, like a real key press (e.g. the LineEdit applies its text changes deferred).
func press(event: InputEvent) -> void:
	var key: InputEvent = event.duplicate()
	key.pressed = true
	get_viewport().push_input(key)
	await frames(1)

	key = key.duplicate()
	key.pressed = false
	get_viewport().push_input(key)

	await frames(4)

func get_tabs() -> Array[Node]:
	return tab_bar.get_tabs()

func get_tab_texts() -> Array[String]:
	var texts: Array[String] = []
	for tab: CustomTab in get_tabs():
		texts.push_back(tab.text)

	return texts

func current() -> ScriptEditorBase:
	return script_editor.get_current_editor()

## Whether the pane shows the editor of the file.
func shows(pane: SplitView.EditorPane, path: String) -> bool:
	return pane.editor_base == editors[path] && pane.is_ancestor_of(editors[path].get_base_editor())

## Whether the editor of the file is inside of its own script editor again.
func is_home(path: String) -> bool:
	return editors[path].is_ancestor_of(editors[path].get_base_editor())
