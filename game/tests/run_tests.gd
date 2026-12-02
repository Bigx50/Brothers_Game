extends SceneTree
## Thin headless runner bootstrapping the test suite after Godot autoloads are registered.
## Run: godot --headless --path game --script res://tests/run_tests.gd


func _init() -> void:
	call_deferred("_start_suite")


func _start_suite() -> void:
	await process_frame
	var suite_script: GDScript = load("res://tests/test_suite.gd") as GDScript
	if suite_script == null:
		push_error("Failed to load res://tests/test_suite.gd")
		quit(1)
		return
	var runner: Node = suite_script.new() as Node
	root.add_child(runner)
	var exit_code: int = await runner.call("run_all")
	runner.queue_free()
	await process_frame
	await process_frame
	quit(exit_code)
