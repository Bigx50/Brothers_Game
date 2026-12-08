class_name AnimClipSpec
extends RefCounted
## Loads game/art/animation_manifest.json and builds deterministic 12 FPS stepped AnimationLibrary resources.

const MANIFEST_PATH: String = "res://art/animation_manifest.json"
const BODY_FRAME_PATH: NodePath = NodePath("VisualPivot/BodySprite:frame")
const HITBOX_DISABLED_PATH: NodePath = NodePath("VisualPivot/HitboxPivot/Hitbox/CollisionShape2D:disabled")


static func load_manifest() -> Dictionary:
	var file: FileAccess = FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if file == null:
		push_error("AnimClipSpec: Unable to open %s" % MANIFEST_PATH)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		return parsed as Dictionary
	push_error("AnimClipSpec: Invalid JSON in %s" % MANIFEST_PATH)
	return {}


static func get_actor_spec(actor_id: String) -> Dictionary:
	var manifest: Dictionary = load_manifest()
	var actors: Dictionary = manifest.get("actors", {}) as Dictionary
	return actors.get(actor_id, {}) as Dictionary


static func get_row_count(actor_spec: Dictionary) -> int:
	var max_row: int = 0
	var clips: Dictionary = actor_spec.get("clips", {}) as Dictionary
	for clip_val: Variant in clips.values():
		var clip: Dictionary = clip_val as Dictionary
		max_row = maxi(max_row, int(clip.get("row", 0)))
	return max_row + 1


static func get_clip_timing(actor_id: String, clip_name: String) -> Dictionary:
	var manifest: Dictionary = load_manifest()
	var fps: float = float(manifest.get("fps", 12))
	var step_sec: float = 1.0 / maxf(1.0, fps)
	var actors: Dictionary = manifest.get("actors", {}) as Dictionary
	var actor_spec: Dictionary = actors.get(actor_id, {}) as Dictionary
	var clips: Dictionary = actor_spec.get("clips", {}) as Dictionary
	var clip_spec: Dictionary = clips.get(clip_name, {}) as Dictionary
	var frames: int = maxi(1, int(clip_spec.get("frames", 1)))
	var hb: Array = clip_spec.get("hitbox_frames", []) as Array
	var first_hb: int = int(hb[0]) if not hb.is_empty() else 1
	var last_hb: int = int(hb[hb.size() - 1]) if not hb.is_empty() else first_hb
	var active_frames: int = maxi(1, (last_hb - first_hb) + 1)
	var recov_frames: int = maxi(1, frames - (last_hb + 1))
	return {
		"windup_sec": float(first_hb) * step_sec,
		"active_sec": float(active_frames) * step_sec,
		"recovery_sec": float(recov_frames) * step_sec,
		"total_sec": float(frames) * step_sec,
	}


static func build_animation_library(actor_id: String, manifest: Dictionary = {}) -> AnimationLibrary:
	var data: Dictionary = manifest if not manifest.is_empty() else load_manifest()
	var fps: float = float(data.get("fps", 12))
	var step_sec: float = 1.0 / maxf(1.0, fps)
	var actors: Dictionary = data.get("actors", {}) as Dictionary
	var actor_spec: Dictionary = actors.get(actor_id, {}) as Dictionary
	var columns: int = int(actor_spec.get("columns", 8))
	var clips: Dictionary = actor_spec.get("clips", {}) as Dictionary

	var lib: AnimationLibrary = AnimationLibrary.new()
	for clip_name_var: Variant in clips.keys():
		var clip_name: String = String(clip_name_var)
		var clip_spec: Dictionary = clips[clip_name] as Dictionary
		var anim: Animation = _build_single_clip(clip_spec, columns, step_sec)
		lib.add_animation(StringName(clip_name), anim)
	return lib


static func _build_single_clip(clip_spec: Dictionary, columns: int, step_sec: float) -> Animation:
	var frame_count: int = maxi(1, int(clip_spec.get("frames", 1)))
	var row: int = int(clip_spec.get("row", 0))
	var start_col: int = int(clip_spec.get("start_col", 0))
	var is_loop: bool = bool(clip_spec.get("loop", false))
	var raw_hitbox_frames: Array = clip_spec.get("hitbox_frames", []) as Array
	var hitbox_set: Dictionary = {}
	for f_var: Variant in raw_hitbox_frames:
		hitbox_set[int(f_var)] = true

	var anim: Animation = Animation.new()
	anim.step = step_sec
	anim.length = float(frame_count) * step_sec
	anim.loop_mode = Animation.LOOP_LINEAR if is_loop else Animation.LOOP_NONE

	# Track 0: Stepped 12 FPS BodySprite frame index
	var frame_track: int = anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(frame_track, BODY_FRAME_PATH)
	anim.value_track_set_update_mode(frame_track, Animation.UPDATE_DISCRETE)
	for i: int in range(frame_count):
		var frame_idx: int = row * columns + start_col + i
		anim.track_insert_key(frame_track, float(i) * step_sec, frame_idx)

	# Track 1: Strict Hitbox disabled keyframing (enabled ONLY on declared hitbox_frames, ALWAYS disabled on final frame)
	if not hitbox_set.is_empty():
		var hb_track: int = anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(hb_track, HITBOX_DISABLED_PATH)
		anim.value_track_set_update_mode(hb_track, Animation.UPDATE_DISCRETE)
		for i: int in range(frame_count):
			var is_final: bool = (i == frame_count - 1)
			var is_active: bool = hitbox_set.has(i) and not is_final
			anim.track_insert_key(hb_track, float(i) * step_sec, not is_active)

	# Track 2: Optional VFX/SFX method callbacks (dust puffs, ground cracks, swing SFX)
	var dust_frames: Array = clip_spec.get("dust_frames", []) as Array
	var crack_frame: int = int(clip_spec.get("ground_crack_frame", -1))
	var is_heavy: bool = bool(clip_spec.get("heavy", false))
	var first_hb_frame: int = int(raw_hitbox_frames[0]) if not raw_hitbox_frames.is_empty() else -1
	if not dust_frames.is_empty() or crack_frame >= 0 or first_hb_frame >= 0:
		var method_track: int = anim.add_track(Animation.TYPE_METHOD)
		anim.track_set_path(method_track, NodePath("."))
		if first_hb_frame >= 0:
			var sfx_name: String = "whoosh_heavy" if is_heavy else "whoosh_light"
			anim.track_insert_key(method_track, float(clampi(first_hb_frame, 0, frame_count - 1)) * step_sec, {"method": &"_anim_play_sfx", "args": [sfx_name]})
		for d_var: Variant in dust_frames:
			var d_idx: int = clampi(int(d_var), 0, frame_count - 1)
			anim.track_insert_key(method_track, float(d_idx) * step_sec, {"method": &"_anim_spawn_dust", "args": []})
		if crack_frame >= 0:
			var c_idx: int = clampi(crack_frame, 0, frame_count - 1)
			anim.track_insert_key(method_track, float(c_idx) * step_sec, {"method": &"_anim_spawn_ground_crack", "args": []})

	return anim
