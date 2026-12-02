extends SceneTree
## Deterministic Level 1 Art & Animation Audit runner.
## Run: godot --headless --path game --script res://tests/verify_level1_anims.gd


func _init() -> void:
	call_deferred("_start_audit")


func _start_audit() -> void:
	await process_frame
	var audit_script: GDScript = load("res://tests/level1_anim_audit.gd") as GDScript
	if audit_script == null:
		push_error("Failed to load res://tests/level1_anim_audit.gd")
		quit(1)
		return
	var runner: Node = audit_script.new() as Node
	root.add_child(runner)
	var exit_code: int = await runner.call("run_audit")
	runner.queue_free()
	await process_frame
	await process_frame
	quit(exit_code)
