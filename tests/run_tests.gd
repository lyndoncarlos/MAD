extends SceneTree
## Headless test runner. Runs every res://tests/test_*.gd file.
##
##   godot --headless --import            (once, so class_name scripts are registered)
##   godot --headless --script res://tests/run_tests.gd
##
## Each test file extends RefCounted and has `func run() -> Array` returning a list
## of failure messages (empty = pass). A script error while loading or running a suite
## also fails it: GDScript carries on after one, and run() would otherwise look clean.
## Exit code is 0 on success, 1 on any failure.


class ScriptErrors extends Logger:
	var found: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			found.append("script error at %s:%d: %s" % [file, line, rationale if not rationale.is_empty() else code])


func _init() -> void:
	var errors := ScriptErrors.new()
	OS.add_logger(errors)
	var failed_suites := 0
	var suites := 0
	var files: PackedStringArray = DirAccess.get_files_at("res://tests")
	files.sort()
	for file_name in files:
		if not (file_name.begins_with("test_") and file_name.ends_with(".gd")):
			continue
		suites += 1
		errors.found.clear()
		var failures: Array = []
		var script: GDScript = load("res://tests/%s" % file_name)
		if script == null or not script.can_instantiate():
			failures.append("the test file did not load")
		else:
			failures = script.new().run()
		failures.append_array(errors.found)
		if failures.is_empty():
			print("PASS  %s" % file_name)
		else:
			failed_suites += 1
			print("FAIL  %s" % file_name)
			for message in failures:
				print("        - %s" % str(message))
	OS.remove_logger(errors)
	print("")
	print("%d suites, %d failed" % [suites, failed_suites])
	quit(1 if failed_suites > 0 else 0)
