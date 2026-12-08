extends SceneTree
## Headless CLI entrypoint for Stage 1 frame-pacing benchmark:
##   godot --headless --path game --script res://tests/verify_perf_budget.gd


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var suite_script: GDScript = load("res://tests/perf_budget_suite.gd") as GDScript
	var suite: Node = suite_script.new() as Node
	root.add_child(suite)
	var exit_code: int = await suite.call("run_benchmark")
	suite.queue_free()
	await process_frame
	quit(exit_code)
