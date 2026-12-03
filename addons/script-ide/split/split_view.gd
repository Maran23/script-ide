## Shows two scripts next to each other.
## The editors are moved here and not copied, because a copy would miss what the Engine does
## for its editor (code completion, errors, breakpoints, saving, ...).
@tool
extends HSplitContainer

const MultilineTabBar := preload("uid://l1rdargfn67o")

# Existing Engine components, set from the plugin.
var tab_bar: MultilineTabBar
var scripts_tab_container: TabContainer
var scripts_item_list: ItemList

var main_pane: EditorPane
var split_pane: EditorPane

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

func _enter_tree() -> void:
	get_viewport().gui_focus_changed.connect(on_focus_changed)

func _exit_tree() -> void:
	get_viewport().gui_focus_changed.disconnect(on_focus_changed)

func is_open() -> bool:
	return split_pane != null

func toggle() -> void:
	if (is_open()):
		close()
		return

	open()

## No can_open() check, because the split tab is disabled when splitting is not possible.
func open() -> void:
	var editor_base: ScriptEditorBase = EditorInterface.get_script_editor().get_current_editor()

	main_pane = create_pane()
	split_pane = create_pane()
	# The Engine does not select another script, when the closed main script was not the current one.
	main_pane.editor_exiting.connect(update_main_view)
	split_pane.editor_exiting.connect(close)
	# 60% main, 40% split.
	split_pane.size_flags_stretch_ratio = 0.4 / 0.6

	split_pane.take(editor_base)

	tab_bar.set_split(true)

	select_script(get_next_to_split_index())

	# Reset, because the offset of the last split would be kept otherwise.
	split_offset = 0

func close() -> void:
	if (!is_open()):
		return

	main_pane.release()
	split_pane.release()
	free_panes()

	tab_bar.set_split(false)
	update_split_disabled()

func create_pane() -> EditorPane:
	var pane: EditorPane = EditorPane.new()
	pane.focused.connect(make_pane_current.bind(pane))

	add_child(pane)
	return pane

func free_panes() -> void:
	main_pane.queue_free()
	main_pane = null

	split_pane.queue_free()
	split_pane = null

	update_main_visibility()

## Shows the current script in the main view, unless it is the split script.
func update_main_view() -> void:
	var current: ScriptEditorBase = EditorInterface.get_script_editor().get_current_editor()

	if (current == split_pane.editor_base):
		fill_main_view.call_deferred()
		return

	# Both are null when the Engine freed the main script and shows e.g. a help page.
	if (current != null && current == main_pane.editor_base):
		return

	main_pane.release()

	# Other documents (e.g. help pages) are not taken, because they have no code editor. The Engine shows them.
	if (can_show(current)):
		main_pane.take(current)

	update_main_visibility()

## Shows the closest script in the empty main view, while the split script stays the current one.
## Called deferred, because it changes tabs while the Engine may still be switching or closing them.
func fill_main_view() -> void:
	if (!is_open() || !main_pane.is_empty() || split_pane.is_empty()):
		return

	if (EditorInterface.get_script_editor().get_current_editor() != split_pane.editor_base):
		return

	var index: int = get_next_to_split_index()
	if (index == -1):
		close()
		return

	# Not select_script(), which would erase the forward history of the Engine.
	scripts_tab_container.current_tab = index
	scripts_tab_container.current_tab = get_index_of(split_pane.editor_base)

func update_main_visibility() -> void:
	scripts_tab_container.visible = main_pane == null || main_pane.is_empty()

## Selects the clicked script, because menu actions, search, save, ... apply to the current one.
func make_pane_current(pane: EditorPane) -> void:
	select_script(get_index_of(pane.editor_base))

func get_next_to_split_index() -> int:
	return find_script_next_to(get_index_of(split_pane.editor_base))

## Not get_index(), because the Engine focuses the next script while the closed one is still a child, but has no tab.
func get_index_of(editor_base: ScriptEditorBase) -> int:
	return scripts_tab_container.get_tab_idx_from_control(editor_base)

## The closest script that can be shown (-1 if none), the previous one first.
func find_script_next_to(index: int) -> int:
	var tab_count: int = scripts_tab_container.get_tab_count()

	for distance: int in range(1, tab_count):
		for candidate: int in [index - distance, index + distance]:
			if (candidate >= 0 && candidate < tab_count && can_show(scripts_tab_container.get_tab_control(candidate))):
				return candidate

	return -1

func can_show(control: Control) -> bool:
	var editor_base: ScriptEditorBase = control as ScriptEditorBase
	return editor_base != null && editor_base.get_base_editor() is CodeEdit

## Selects the script like the script list does.
func select_script(index: int) -> void:
	if (scripts_tab_container.current_tab == index):
		return

	# Clears the filter first, because the script list indices only match without one.
	tab_bar.update_script_text_filter()

	scripts_item_list.select(index)
	scripts_item_list.item_selected.emit(index)

## The index of the split script (-1 if none), which is the same for the tabs, the script list and the Engine.
func get_split_index() -> int:
	if (!is_open() || split_pane.is_empty()):
		return -1

	return get_index_of(split_pane.editor_base)

## The index of the document in the main view, which stays there while the split script is the current one.
func get_main_index() -> int:
	if (is_open() && !main_pane.is_empty()):
		return get_index_of(main_pane.editor_base)

	return scripts_tab_container.current_tab

func on_tab_changed() -> void:
	if (is_open()):
		update_main_view()
	else:
		update_split_disabled()

## The Engine focuses every script it reloads from disk, also the hidden ones, where typing is lost.
func on_focus_changed(control: Control) -> void:
	if (control is CodeEdit && scripts_tab_container.is_ancestor_of(control) && !control.is_visible_in_tree()):
		# Deferred, because the Engine may still be reloading or switching scripts.
		restore_focus.call_deferred()

func restore_focus() -> void:
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	if (focus_owner == null || focus_owner.is_visible_in_tree()):
		return

	var current: ScriptEditorBase = EditorInterface.get_script_editor().get_current_editor()
	if (current != null && current.get_base_editor().is_visible_in_tree()):
		current.get_base_editor().grab_focus()

func script_order_changed() -> void:
	if (!is_open()):
		update_split_disabled()

## Needs a script to split and another one to show next to it.
func can_open() -> bool:
	var current: ScriptEditorBase = EditorInterface.get_script_editor().get_current_editor()
	return can_show(current) && find_script_next_to(get_index_of(current)) != -1

func update_split_disabled() -> void:
	tab_bar.split_btn.disabled = !can_open()

## Shows the editor (code, warnings, errors) of one script.
class EditorPane extends PanelContainer:
	signal focused
	## The Engine freed the script editor (the file was closed).
	signal editor_exiting

	## Null as well when the Engine freed it.
	var editor_base: ScriptEditorBase
	var editor_box: Control
	var box_index: int

	# See _shortcut_input.
	var focus_handoff_owner: Control
	var focus_handoff_mode: FocusMode

	func _init() -> void:
		custom_minimum_size.x = 100 * EditorInterface.get_editor_scale()
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		visible = false

	func _notification(what: int) -> void:
		# Deferred, because the controls of the editor need to be updated first (e.g. its font for the gutter width).
		if ((what == NOTIFICATION_THEME_CHANGED || what == NOTIFICATION_TRANSLATION_CHANGED) && editor_base != null):
			notify_editor.call_deferred(what)

	## The Engine skips updating invisible script editors (warnings, errors), so it is made visible for the moment.
	## Signals are blocked, as the TabContainer would select it otherwise.
	func notify_editor(what: int) -> void:
		if (editor_base == null):
			return

		var tab_container: Control = editor_base.get_parent()
		var tabs_visible: bool = tab_container.visible
		var base_visible: bool = editor_base.visible

		editor_base.set_block_signals(true)
		tab_container.visible = true
		editor_base.visible = true

		editor_base.notification(what)

		editor_base.visible = base_visible
		tab_container.visible = tabs_visible
		editor_base.set_block_signals(false)

	func _input(event: InputEvent) -> void:
		end_focus_handoff(true)

		# Moves the script editor onto its code editor, because the Engine mixes their coordinates
		# for popups (color picker) and the mouse (code completion).
		if (event.is_pressed() && editor_base != null):
			editor_base.global_position = editor_base.get_base_editor().global_position

	## The Engine handles some shortcuts (e.g. Rename Symbol) only when the focus is inside the script editor.
	## So it gets the focus until the next event. This works because it handles shortcuts after us (earlier in the tree).
	func _shortcut_input(event: InputEvent) -> void:
		if (editor_base == null || !(event is InputEventKey) || !event.is_pressed() || event.is_echo()):
			return

		var keycode: Key = (event as InputEventKey).keycode
		if (keycode == KEY_SHIFT || keycode == KEY_CTRL || keycode == KEY_ALT || keycode == KEY_META):
			return

		var focus_owner: Control = get_viewport().gui_get_focus_owner()
		if (focus_owner == null || !is_ancestor_of(focus_owner)):
			return

		focus_handoff_owner = focus_owner
		focus_handoff_mode = editor_base.focus_mode

		editor_base.focus_mode = Control.FOCUS_ALL
		editor_base.grab_focus()

	func end_focus_handoff(restore_focus: bool) -> void:
		var owner: Control = focus_handoff_owner
		focus_handoff_owner = null

		# The shortcut may have closed the script.
		if (owner == null || editor_base == null):
			return

		# Unless the shortcut moved the focus itself.
		if (restore_focus && editor_base.has_focus()):
			owner.grab_focus()

		editor_base.focus_mode = focus_handoff_mode

	func is_empty() -> bool:
		return editor_base == null

	## Only for editors that can be shown (see can_show).
	func take(new_editor_base: ScriptEditorBase) -> void:
		var base_editor: Control = new_editor_base.get_base_editor()

		# Searches upwards and not by a fixed path, because the structure is an Engine detail.
		var box: Node = base_editor
		while (box.get_parent() != new_editor_base):
			box = box.get_parent()

		editor_base = new_editor_base
		editor_box = box
		box_index = box.get_index()

		editor_base.remove_child(editor_box)
		add_child(editor_box)

		base_editor.focus_entered.connect(on_focus_entered)
		# tree_exiting and not the script_close signal, because that is only emitted for scripts, not other files.
		# Deferred, because the editor can not be moved while its script editor leaves the tree.
		editor_base.tree_exiting.connect(on_editor_exiting, CONNECT_DEFERRED)

		visible = true

	## Moves the editor back, or frees it when its script editor is gone.
	func release() -> void:
		if (editor_box == null):
			return

		# No focus restore, because that would select this script again.
		end_focus_handoff(false)

		if (editor_base != null):
			editor_base.get_base_editor().focus_entered.disconnect(on_focus_entered)
			editor_base.tree_exiting.disconnect(on_editor_exiting)

			remove_child(editor_box)
			editor_base.add_child(editor_box)
			editor_base.move_child(editor_box, box_index)
		else:
			editor_box.queue_free()

		editor_base = null
		editor_box = null
		visible = false

	func on_focus_entered() -> void:
		focused.emit()

	## Also called when the script editor only moved (e.g. floating).
	func on_editor_exiting() -> void:
		if (editor_box != null && editor_base == null):
			editor_exiting.emit()
