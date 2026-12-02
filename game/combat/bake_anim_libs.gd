extends SceneTree
## Headless baker that saves native Godot .tres AnimationLibrary resources from animation_manifest.json.
## Run: godot --headless --path game --script res://../tools/bake_anim_libs.gd


const Spec: GDScript = preload("res://combat/anim_clip_spec.gd")


func _init() -> void:
	call_deferred("_bake")


func _bake() -> void:
	var manifest: Dictionary = Spec.call("load_manifest") as Dictionary
	var actors: Dictionary = manifest.get("actors", {}) as Dictionary
	var saved_count: int = 0
	for actor_id_var: Variant in actors.keys():
		var actor_id: String = String(actor_id_var)
		var spec: Dictionary = actors[actor_id] as Dictionary
		var out_path: String = String(spec.get("anim_lib_path", ""))
		if out_path.is_empty():
			continue
		var lib: AnimationLibrary = Spec.call("build_animation_library", actor_id, manifest) as AnimationLibrary
		var err: Error = ResourceSaver.save(lib, out_path)
		if err != OK:
			push_error("Failed to save AnimationLibrary %s (err=%d)" % [out_path, err])
			quit(1)
			return
		print("Baked %s (%d clips)" % [out_path, lib.get_animation_list().size()])
		saved_count += 1
	print("Successfully baked %d AnimationLibrary .tres files." % saved_count)
	quit(0)
