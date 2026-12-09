## Headless editor checks of Script-IDE: runs every check_*() of every *_check.gd in checks/ against the real script
## editor with Script-IDE enabled, prints every failure and quits with the failure count as exit code.
## Every engine or script error during a check fails it as well.
## -----
## godot --headless --editor --path tests
@tool
extends EditorPlugin

const CHECKS: String = "res://addons/script_ide_check/checks/"

var errors: Errors = Errors.new()

## Counts every engine and script error, with its message to show which one it was.
class Errors extends Logger:
	var messages: PackedStringArray = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if (error_type == ERROR_TYPE_WARNING):
			return

		var message: String = rationale
		if (message.is_empty()):
			message = code
		messages.push_back(message + " (" + function + " at " + file + ":" + str(line) + ")")

func _enter_tree() -> void:
	run.call_deferred()

func run() -> void:
	# The editor still scans and restores its last layout after enabling the plugins.
	for frame: int in 10:
		await get_tree().process_frame
	while (EditorInterface.get_resource_filesystem().is_scanning()):
		await get_tree().process_frame

	EditorInterface.set_main_screen_editor("Script")
	# Headless, the window is tiny and no real mouse enters it, so nothing could be hovered and clicked.
	get_window().size = Vector2i(1600, 900)
	get_viewport().notify_mouse_entered()

	OS.add_logger(errors)

	var failures: int = 0
	for file: String in DirAccess.get_files_at(CHECKS):
		if (file.ends_with("_check.gd")):
			failures += await run_checks(load(CHECKS + file))

	OS.remove_logger(errors)

	var result: String = "OK"
	if (failures > 0):
		result = str(failures) + " FAILED"
	print("Script-IDE checks: ", result)

	get_tree().quit(failures)

## Runs every check of the script and returns its failure count.
func run_checks(script: GDScript) -> int:
	var check: Check = script.new()
	check.plugin = self
	add_child(check)
	await check.reset()

	for method: Dictionary in script.get_script_method_list():
		var method_name: String = method["name"]
		if (method_name.begins_with("check_") && method["args"].is_empty()):
			await run_check(check, method_name)

	var failures: int = check.failures
	check.queue_free()
	return failures

func run_check(check: Check, method_name: String) -> void:
	var failures_before: int = check.failures
	errors.messages.clear()

	await check.call(method_name)
	await check.reset()

	for message: String in errors.messages:
		check.failures += 1
		print("FAIL error: ", message)

	var result: String = "OK"
	if (check.failures > failures_before):
		result = "FAILED"
	print(check.get_script().resource_path.get_file().get_basename(), " ", method_name, ": ", result)
