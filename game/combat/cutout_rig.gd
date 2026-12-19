class_name CutoutRig
extends Node2D
## Fluid Split-Limb Streets of Rage 4 painted 2D cutout rig inside VisualPivot/CharacterComposite (CanvasGroup).
## Uses 11 anatomical parts (head, torso, front/back arms, pelvis, front/back thighs & shins) with
## smooth multi-keyframe easing, clip-to-clip cross-blending, unique 4-brother punch/kick choreography,
## and archetype-unique enemy standing idles.

const ACTOR_PROFILES: Dictionary = {
	"long": {"smear": "res://art/vfx/smear_gold.png", "scale": 1.0, "hip_spread": 14.0},
	"pachai": {"smear": "res://art/vfx/smear_green.png", "scale": 1.0, "hip_spread": 15.0},
	"anong": {"smear": "res://art/vfx/smear_blue.png", "scale": 1.0, "hip_spread": 15.0},
	"phouma": {"smear": "res://art/vfx/smear_red.png", "scale": 1.04, "hip_spread": 17.0},
	"bamboo_stalker": {"smear": "res://art/vfx/smear_gold.png", "scale": 1.0, "hip_spread": 14.0},
	"boar_bruiser": {"smear": "res://art/vfx/smear_red.png", "scale": 1.05, "hip_spread": 18.0},
	"sling_imp": {"smear": "res://art/vfx/smear_amber.png", "scale": 1.0, "hip_spread": 10.0},
	"forest_troll": {"smear": "res://art/vfx/smear_amber.png", "scale": 1.0, "hip_spread": 32.0},
}

const BLEND_LOCOMOTION_SEC: float = 0.085
const BLEND_COMBAT_SEC: float = 0.032

var actor_id: String = "long"
var _profile: Dictionary = {}
var _anim_time: float = 0.0
var _active_clip: String = "idle"
var _clip_elapsed: float = 0.0
var _clip_duration: float = 0.5
var _use_split_legs: bool = false
var _custom_weapon_tex: Texture2D
var _show_custom_weapon: bool = false
var _pipe_override: bool = false
var _pipe_tex: Texture2D

var _current_pose: Dictionary = {}
var _blend_from_pose: Dictionary = {}
var _blend_elapsed: float = 1.0
var _blend_duration: float = 0.085

# Cached anatomical rest dimensions
var _legs_h: float = 110.0
var _torso_h: float = 104.0
var _torso_w: float = 96.0
var _head_h: float = 88.0
var _arm_w: float = 96.0
var _hip_y: float = -74.0
var _thigh_f_len: float = 44.0
var _thigh_b_len: float = 44.0
var _shin_f_h: float = 52.0
var _shin_b_h: float = 52.0
var _pelvis_h: float = 38.0
var _hip_spread: float = 15.0

# Public rig node references
var root_pivot: Node2D
var hip_pivot: Node2D
var back_leg_pivot: Node2D
var back_thigh_sprite: Sprite2D
var back_knee_pivot: Node2D
var back_shin_sprite: Sprite2D
var pelvis_sprite: Sprite2D
var front_leg_pivot: Node2D
var front_thigh_sprite: Sprite2D
var front_knee_pivot: Node2D
var front_shin_sprite: Sprite2D
var legs_a_sprite: Sprite2D
var legs_b_sprite: Sprite2D
var torso_pivot: Node2D
var arm_back_pivot: Node2D
var arm_back_sprite: Sprite2D
var torso_sprite: Sprite2D
var head_pivot: Node2D
var head_sprite: Sprite2D
var arm_front_pivot: Node2D
var arm_front_sprite: Sprite2D
var weapon_sprite: Sprite2D
var smear_sprite: Sprite2D


func _ready() -> void:
	_ensure_parts_built()


func _ensure_parts_built() -> void:
	if root_pivot != null:
		return
	root_pivot = Node2D.new()
	root_pivot.name = "RigRoot"
	add_child(root_pivot)

	# Legacy fallback sprites (kept hidden whenever split-limb textures are loaded)
	legs_a_sprite = Sprite2D.new()
	legs_a_sprite.name = "LegsA"
	legs_a_sprite.visible = false
	root_pivot.add_child(legs_a_sprite)

	legs_b_sprite = Sprite2D.new()
	legs_b_sprite.name = "LegsB"
	legs_b_sprite.visible = false
	root_pivot.add_child(legs_b_sprite)

	hip_pivot = Node2D.new()
	hip_pivot.name = "HipPivot"
	root_pivot.add_child(hip_pivot)

	# Back leg chain (renders behind pelvis and torso)
	back_leg_pivot = Node2D.new()
	back_leg_pivot.name = "BackLegPivot"
	hip_pivot.add_child(back_leg_pivot)

	back_thigh_sprite = Sprite2D.new()
	back_thigh_sprite.name = "BackThigh"
	back_leg_pivot.add_child(back_thigh_sprite)

	back_knee_pivot = Node2D.new()
	back_knee_pivot.name = "BackKneePivot"
	back_leg_pivot.add_child(back_knee_pivot)

	back_shin_sprite = Sprite2D.new()
	back_shin_sprite.name = "BackShin"
	back_knee_pivot.add_child(back_shin_sprite)

	# Upper body mounted on hip_pivot so crouch/lean/kick-tilt moves the whole body cohesively
	torso_pivot = Node2D.new()
	torso_pivot.name = "TorsoPivot"
	hip_pivot.add_child(torso_pivot)

	arm_back_pivot = Node2D.new()
	arm_back_pivot.name = "ArmBackPivot"
	torso_pivot.add_child(arm_back_pivot)

	arm_back_sprite = Sprite2D.new()
	arm_back_sprite.name = "ArmBack"
	arm_back_pivot.add_child(arm_back_sprite)

	# Pelvis & front leg render in front of back leg / behind torso jacket hem
	pelvis_sprite = Sprite2D.new()
	pelvis_sprite.name = "Pelvis"
	hip_pivot.add_child(pelvis_sprite)

	front_leg_pivot = Node2D.new()
	front_leg_pivot.name = "FrontLegPivot"
	hip_pivot.add_child(front_leg_pivot)

	front_thigh_sprite = Sprite2D.new()
	front_thigh_sprite.name = "FrontThigh"
	front_leg_pivot.add_child(front_thigh_sprite)

	front_knee_pivot = Node2D.new()
	front_knee_pivot.name = "FrontKneePivot"
	front_leg_pivot.add_child(front_knee_pivot)

	front_shin_sprite = Sprite2D.new()
	front_shin_sprite.name = "FrontShin"
	front_knee_pivot.add_child(front_shin_sprite)

	# Ensure torso_pivot draws over pelvis/hip seams cleanly while ArmBack stays behind Torso
	hip_pivot.move_child(torso_pivot, hip_pivot.get_child_count() - 1)

	torso_sprite = Sprite2D.new()
	torso_sprite.name = "Torso"
	torso_pivot.add_child(torso_sprite)

	head_pivot = Node2D.new()
	head_pivot.name = "HeadPivot"
	torso_pivot.add_child(head_pivot)

	head_sprite = Sprite2D.new()
	head_sprite.name = "Head"
	head_pivot.add_child(head_sprite)

	arm_front_pivot = Node2D.new()
	arm_front_pivot.name = "ArmFrontPivot"
	torso_pivot.add_child(arm_front_pivot)

	arm_front_sprite = Sprite2D.new()
	arm_front_sprite.name = "ArmFront"
	arm_front_pivot.add_child(arm_front_sprite)

	weapon_sprite = Sprite2D.new()
	weapon_sprite.name = "EquippedWeapon"
	weapon_sprite.visible = false
	weapon_sprite.position = Vector2(56.0, -6.0)
	arm_front_pivot.add_child(weapon_sprite)

	smear_sprite = Sprite2D.new()
	smear_sprite.name = "SmearArc"
	smear_sprite.visible = false
	smear_sprite.z_index = 4
	root_pivot.add_child(smear_sprite)

	if ResourceLoader.exists("res://art/shared/metal_pipe.png"):
		_pipe_tex = load("res://art/shared/metal_pipe.png") as Texture2D

	_current_pose = _make_neutral_pose()
	_blend_from_pose = _current_pose.duplicate()


func setup_actor(next_actor_id: String) -> bool:
	_ensure_parts_built()
	actor_id = next_actor_id
	_profile = ACTOR_PROFILES.get(actor_id, ACTOR_PROFILES["long"]) as Dictionary
	var base: String = "res://art/rigs/%s/" % actor_id
	if not ResourceLoader.exists(base + "torso.png"):
		return false

	head_sprite.texture = load(base + "head.png") as Texture2D
	torso_sprite.texture = load(base + "torso.png") as Texture2D
	arm_front_sprite.texture = load(base + "arm_front.png") as Texture2D
	arm_back_sprite.texture = load(base + "arm_back.png") as Texture2D
	legs_a_sprite.texture = load(base + "legs_a.png") as Texture2D
	legs_b_sprite.texture = load(base + "legs_b.png") as Texture2D

	_use_split_legs = (
		ResourceLoader.exists(base + "pelvis.png")
		and ResourceLoader.exists(base + "thigh_front.png")
		and ResourceLoader.exists(base + "shin_front.png")
		and ResourceLoader.exists(base + "thigh_back.png")
		and ResourceLoader.exists(base + "shin_back.png")
	)
	if _use_split_legs:
		pelvis_sprite.texture = load(base + "pelvis.png") as Texture2D
		front_thigh_sprite.texture = load(base + "thigh_front.png") as Texture2D
		front_shin_sprite.texture = load(base + "shin_front.png") as Texture2D
		back_thigh_sprite.texture = load(base + "thigh_back.png") as Texture2D
		back_shin_sprite.texture = load(base + "shin_back.png") as Texture2D
		legs_a_sprite.visible = false
		legs_b_sprite.visible = false
		pelvis_sprite.visible = true
		front_leg_pivot.visible = true
		back_leg_pivot.visible = true
	else:
		legs_a_sprite.visible = true
		legs_b_sprite.visible = false
		pelvis_sprite.visible = false
		front_leg_pivot.visible = false
		back_leg_pivot.visible = false

	var smear_path: String = String(_profile.get("smear", "res://art/vfx/smear_gold.png"))
	if ResourceLoader.exists(smear_path):
		smear_sprite.texture = load(smear_path) as Texture2D

	# Stagger initial idle phase so groups of enemies never breathe in robotic sync
	_anim_time = randf_range(0.0, TAU)
	_cache_rest_metrics()
	_current_pose = _compute_target_pose("idle", 0.0)
	_blend_from_pose = _current_pose.duplicate()
	_blend_elapsed = _blend_duration
	_apply_pose(_current_pose)
	return true


func has_valid_textures() -> bool:
	var core_ok: bool = (
		head_sprite != null and head_sprite.texture != null
		and torso_sprite != null and torso_sprite.texture != null
		and arm_front_sprite != null and arm_front_sprite.texture != null
		and legs_a_sprite != null and legs_a_sprite.texture != null
	)
	if not core_ok:
		return false
	if _use_split_legs:
		return (
			pelvis_sprite != null and pelvis_sprite.texture != null
			and front_thigh_sprite != null and front_thigh_sprite.texture != null
			and front_shin_sprite != null and front_shin_sprite.texture != null
			and back_thigh_sprite != null and back_thigh_sprite.texture != null
			and back_shin_sprite != null and back_shin_sprite.texture != null
		)
	return true


func has_split_limb_textures() -> bool:
	return _use_split_legs and has_valid_textures()


func set_equipped_weapon(weapon: WeaponDataResource) -> void:
	_ensure_parts_built()
	if weapon != null and weapon.show_in_hand and ResourceLoader.exists(weapon.sprite_path):
		_custom_weapon_tex = load(weapon.sprite_path) as Texture2D
		_show_custom_weapon = true
	else:
		_custom_weapon_tex = null
		_show_custom_weapon = false
	_refresh_weapon_visual()


func set_pipe_override(has_pipe: bool) -> void:
	_pipe_override = has_pipe
	_refresh_weapon_visual()


func _refresh_weapon_visual() -> void:
	if weapon_sprite == null:
		return
	if _pipe_override and _pipe_tex != null:
		weapon_sprite.texture = _pipe_tex
		weapon_sprite.visible = true
	elif _show_custom_weapon and _custom_weapon_tex != null:
		weapon_sprite.texture = _custom_weapon_tex
		weapon_sprite.visible = true
	else:
		weapon_sprite.visible = false


func set_clip(clip_name: String, duration_sec: float = 0.45, force_restart: bool = false) -> void:
	_ensure_parts_built()
	if force_restart or _active_clip != clip_name:
		var was_poof: bool = _active_clip == "defeat_poof"
		_blend_from_pose = _current_pose.duplicate()
		_blend_elapsed = 0.0
		_blend_duration = 0.0 if was_poof else (BLEND_LOCOMOTION_SEC if clip_name in ["idle", "walk", "walk_stomp", "hop_move", "state_dizzy", "getup"] else BLEND_COMBAT_SEC)
		_active_clip = clip_name
		_clip_elapsed = 0.0
		_clip_duration = maxf(0.12, duration_sec)
		_evaluate_pose()


func step_pose(delta: float, is_paused: bool = false) -> void:
	if is_paused or root_pivot == null:
		return
	_anim_time += delta
	_clip_elapsed += delta
	if _blend_elapsed < _blend_duration:
		_blend_elapsed = minf(_blend_duration, _blend_elapsed + delta)
	_evaluate_pose()


func _cache_rest_metrics() -> void:
	_legs_h = float(legs_a_sprite.texture.get_height()) if legs_a_sprite.texture != null else 110.0
	_torso_h = float(torso_sprite.texture.get_height()) if torso_sprite.texture != null else 104.0
	_torso_w = float(torso_sprite.texture.get_width()) if torso_sprite.texture != null else 96.0
	_head_h = float(head_sprite.texture.get_height()) if head_sprite.texture != null else 88.0
	_arm_w = float(arm_front_sprite.texture.get_width()) if arm_front_sprite.texture != null else 96.0
	_hip_spread = float(_profile.get("hip_spread", 15.0))

	if _use_split_legs:
		var tf_h: float = float(front_thigh_sprite.texture.get_height())
		var tb_h: float = float(back_thigh_sprite.texture.get_height())
		_shin_f_h = float(front_shin_sprite.texture.get_height())
		_shin_b_h = float(back_shin_sprite.texture.get_height())
		_pelvis_h = float(pelvis_sprite.texture.get_height())
		_thigh_f_len = maxf(18.0, tf_h * 0.72)
		_thigh_b_len = maxf(18.0, tb_h * 0.72)
		# Place hip socket so bottom of shins/shoes rest solidly on y = 0 ground shadow
		var leg_reach: float = maxf(_thigh_f_len + _shin_f_h * 0.84, _thigh_b_len + _shin_b_h * 0.84)
		_hip_y = -leg_reach + 6.0
	else:
		_hip_y = -_legs_h * 0.72


func _apply_rest_layout() -> void:
	var base_s: float = float(_profile.get("scale", 1.0))
	root_pivot.scale = Vector2(base_s, base_s)
	root_pivot.rotation = 0.0
	root_pivot.position = Vector2.ZERO

	legs_a_sprite.position = Vector2(0.0, -_legs_h * 0.5 + 4.0)
	legs_b_sprite.position = Vector2(0.0, -_legs_h * 0.5 + 4.0)

	hip_pivot.position = Vector2(0.0, _hip_y)
	hip_pivot.rotation = 0.0

	if _use_split_legs:
		pelvis_sprite.position = Vector2(0.0, -_pelvis_h * 0.14)
		# Front leg sits slightly forward of hip center; back leg slightly behind
		front_leg_pivot.position = Vector2(_hip_spread * 0.72, 2.0)
		front_leg_pivot.rotation = 0.0
		var tf_h: float = float(front_thigh_sprite.texture.get_height())
		front_thigh_sprite.position = Vector2(0.0, tf_h * 0.40)
		front_knee_pivot.position = Vector2(2.0, _thigh_f_len)
		front_knee_pivot.rotation = 0.0
		front_shin_sprite.position = Vector2(3.0, _shin_f_h * 0.42)

		back_leg_pivot.position = Vector2(-_hip_spread * 0.78, 2.0)
		back_leg_pivot.rotation = 0.0
		var tb_h: float = float(back_thigh_sprite.texture.get_height())
		back_thigh_sprite.position = Vector2(0.0, tb_h * 0.40)
		back_knee_pivot.position = Vector2(-2.0, _thigh_b_len)
		back_knee_pivot.rotation = 0.0
		back_shin_sprite.position = Vector2(-2.0, _shin_b_h * 0.42)

	# Torso rises from waist/pelvis top
	var waist_y: float = -_pelvis_h * 0.42 if _use_split_legs else -_legs_h * 0.25
	torso_pivot.position = Vector2(0.0, waist_y - _torso_h * 0.42 + 8.0)
	torso_pivot.rotation = 0.0
	torso_sprite.position = Vector2.ZERO

	head_pivot.position = Vector2(4.0, -_torso_h * 0.44 + 4.0)
	head_pivot.rotation = 0.0
	head_sprite.position = Vector2(0.0, -_head_h * 0.34)

	var shoulder_y: float = -_torso_h * 0.18
	arm_front_pivot.position = Vector2(-_torso_w * 0.14, shoulder_y)
	arm_front_pivot.rotation = 0.0
	var arm_off_y: float = 52.0 if actor_id == "forest_troll" else 4.0
	arm_front_sprite.position = Vector2(_arm_w * 0.34, arm_off_y)
	weapon_sprite.position = Vector2(_arm_w * 0.72, -4.0)
	weapon_sprite.rotation = 0.0

	arm_back_pivot.position = Vector2(_torso_w * 0.18, shoulder_y + 8.0)
	arm_back_pivot.rotation = 0.0
	var arm_b_w: float = float(arm_back_sprite.texture.get_width()) if arm_back_sprite.texture != null else 72.0
	arm_back_sprite.position = Vector2(arm_b_w * 0.08, 10.0)

	smear_sprite.position = Vector2(_arm_w * 0.85, _hip_y - _torso_h * 0.48)
	smear_sprite.visible = false
	smear_sprite.rotation = 0.0
	smear_sprite.scale = Vector2.ONE


func _make_neutral_pose() -> Dictionary:
	return {
		"root_pos": Vector2.ZERO,
		"root_rot": 0.0,
		"root_scale": Vector2.ONE,
		"hip_off": Vector2.ZERO,
		"hip_rot": 0.0,
		"torso_rot": 0.0,
		"head_rot": 0.0,
		"arm_f_rot": -0.18,
		"arm_f_off": Vector2.ZERO,
		"arm_b_rot": 0.12,
		"arm_b_off": Vector2.ZERO,
		"leg_f_rot": -0.10,
		"knee_f_rot": 0.12,
		"leg_b_rot": 0.14,
		"knee_b_rot": 0.10,
		"weapon_rot": 0.0,
		"smear_vis": false,
		"smear_off": Vector2.ZERO,
		"smear_rot": 0.0,
		"smear_scale": Vector2.ONE,
	}


func _lerp_pose(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	return {
		"root_pos": (a["root_pos"] as Vector2).lerp(b["root_pos"] as Vector2, w),
		"root_rot": lerpf(float(a["root_rot"]), float(b["root_rot"]), w),
		"root_scale": (a["root_scale"] as Vector2).lerp(b["root_scale"] as Vector2, w),
		"hip_off": (a["hip_off"] as Vector2).lerp(b["hip_off"] as Vector2, w),
		"hip_rot": lerpf(float(a["hip_rot"]), float(b["hip_rot"]), w),
		"torso_rot": lerpf(float(a["torso_rot"]), float(b["torso_rot"]), w),
		"head_rot": lerpf(float(a["head_rot"]), float(b["head_rot"]), w),
		"arm_f_rot": lerpf(float(a["arm_f_rot"]), float(b["arm_f_rot"]), w),
		"arm_f_off": (a["arm_f_off"] as Vector2).lerp(b["arm_f_off"] as Vector2, w),
		"arm_b_rot": lerpf(float(a["arm_b_rot"]), float(b["arm_b_rot"]), w),
		"arm_b_off": (a["arm_b_off"] as Vector2).lerp(b["arm_b_off"] as Vector2, w),
		"leg_f_rot": lerpf(float(a["leg_f_rot"]), float(b["leg_f_rot"]), w),
		"knee_f_rot": lerpf(float(a["knee_f_rot"]), float(b["knee_f_rot"]), w),
		"leg_b_rot": lerpf(float(a["leg_b_rot"]), float(b["leg_b_rot"]), w),
		"knee_b_rot": lerpf(float(a["knee_b_rot"]), float(b["knee_b_rot"]), w),
		"weapon_rot": lerpf(float(a["weapon_rot"]), float(b["weapon_rot"]), w),
		"smear_vis": bool(b["smear_vis"]),
		"smear_off": b["smear_off"] as Vector2,
		"smear_rot": float(b["smear_rot"]),
		"smear_scale": b["smear_scale"] as Vector2,
	}


func _smooth(x: float) -> float:
	var c: float = clampf(x, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


func _ease_out_back(x: float) -> float:
	var c: float = clampf(x, 0.0, 1.0)
	var c1: float = 1.45
	var c3: float = c1 + 1.0
	return 1.0 + c3 * pow(c - 1.0, 3.0) + c1 * pow(c - 1.0, 2.0)


func _strike_weights(t: float, windup_end: float, active_end: float) -> Vector3:
	# Returns (windup_w, impact_w, follow_w) smoothly eased across the 3-beat SoR4 combat arc
	if t < windup_end:
		var u: float = _smooth(t / maxf(0.01, windup_end))
		return Vector3(u, 0.0, 0.0)
	if t <= active_end:
		var span: float = maxf(0.02, active_end - windup_end)
		var local: float = (t - windup_end) / span
		var snap: float = _ease_out_back(minf(1.0, local * 2.8))
		return Vector3(maxf(0.0, 1.0 - local * 4.0), snap, local)
	var rec: float = _smooth((t - active_end) / maxf(0.02, 1.0 - active_end))
	return Vector3(0.0, 1.0 - rec, 1.0 - rec)


func _evaluate_pose() -> void:
	if root_pivot == null:
		return
	var t: float = clampf(_clip_elapsed / maxf(0.08, _clip_duration), 0.0, 1.0)
	var target: Dictionary = _compute_target_pose(_active_clip, t)
	if _blend_elapsed < _blend_duration and not _blend_from_pose.is_empty():
		var bw: float = _smooth(_blend_elapsed / maxf(0.005, _blend_duration))
		_current_pose = _lerp_pose(_blend_from_pose, target, bw)
	else:
		_current_pose = target
	_apply_pose(_current_pose)


func _apply_pose(p: Dictionary) -> void:
	_apply_rest_layout()
	var base_s: float = float(_profile.get("scale", 1.0))
	var sm: Vector2 = p["root_scale"] as Vector2
	root_pivot.scale = Vector2(base_s * sm.x, base_s * sm.y)
	root_pivot.position = p["root_pos"] as Vector2
	root_pivot.rotation = float(p["root_rot"])

	hip_pivot.position += p["hip_off"] as Vector2
	hip_pivot.rotation = float(p["hip_rot"])
	torso_pivot.rotation = float(p["torso_rot"])
	head_pivot.rotation = float(p["head_rot"])

	arm_front_pivot.rotation = float(p["arm_f_rot"])
	arm_front_pivot.position += p["arm_f_off"] as Vector2
	arm_back_pivot.rotation = float(p["arm_b_rot"])
	arm_back_pivot.position += p["arm_b_off"] as Vector2
	weapon_sprite.rotation = float(p["weapon_rot"])

	if _use_split_legs:
		front_leg_pivot.rotation = float(p["leg_f_rot"])
		front_knee_pivot.rotation = float(p["knee_f_rot"])
		back_leg_pivot.rotation = float(p["leg_b_rot"])
		back_knee_pivot.rotation = float(p["knee_b_rot"])
	else:
		var use_b: bool = absf(float(p["leg_f_rot"]) - float(p["leg_b_rot"])) > 0.35
		legs_a_sprite.visible = not use_b
		legs_b_sprite.visible = use_b

	smear_sprite.visible = bool(p["smear_vis"])
	if smear_sprite.visible:
		smear_sprite.position += p["smear_off"] as Vector2
		smear_sprite.rotation = float(p["smear_rot"])
		smear_sprite.scale = p["smear_scale"] as Vector2


func _compute_target_pose(clip_name: String, t: float) -> Dictionary:
	match clip_name:
		"idle":
			return _pose_idle()
		"walk", "walk_stomp", "hop_move":
			return _pose_locomotion(clip_name)
		"jump_rise", "jump_fall":
			return _pose_jump(clip_name == "jump_rise")
		"long_jab", "pachai_straight", "anong_long_palm", "phouma_heavy_palm", "attack_1":
			return _pose_lead_punch(clip_name, t)
		"long_cross", "anong_reach_straight", "attack_2":
			return _pose_rear_cross(clip_name, t)
		"pachai_elbow":
			return _pose_elbow_slash(t)
		"phouma_stomp_kick":
			return _pose_stomp_kick(t)
		"long_spin_kick":
			return _pose_spin_kick(t)
		"pachai_shoulder_check":
			return _pose_knee_shoulder_check(t)
		"anong_reach_hook":
			return _pose_whip_hook(t)
		"phouma_double_palm":
			return _pose_double_palm(t)
		"long_roundhouse":
			return _pose_high_roundhouse(t)
		"pachai_rising_kick":
			return _pose_rising_tiger_kick(t)
		"anong_snap_kick":
			return _pose_snap_kick(t)
		"phouma_hammer_haymaker", "attack_haymaker":
			return _pose_hammer_haymaker(t)
		"long_air_kick", "anong_air_reach":
			return _pose_air_kick(clip_name, t)
		"pachai_air_knee":
			return _pose_air_knee(t)
		"phouma_body_splash":
			return _pose_body_splash(t)
		"air_attack":
			return _pose_air_kick("long_air_kick", t)
		"attack_3":
			return _pose_spin_kick(t)
		"attack_4":
			return _pose_high_roundhouse(t)
		"pipe_attack", "attack_staff_poke":
			return _pose_weapon_swing(clip_name, t)
		"attack_launcher":
			return _pose_launcher(t)
		"long_golden_dragon_rush", "long_hundred_fists", "pachai_whirlwind_sweep", "pachai_rising_tiger", "anong_blazing_fist", "anong_thunderclap_wave", "phouma_quake_slam", "phouma_ancestors_suplex", "special_1", "special_2", "enrage_half_hp":
			return _pose_special(clip_name, t)
		"attack_sling_shot":
			return _pose_sling_shot(t)
		"attack_club_slam":
			return _pose_club_slam(t)
		"attack_club_sweep", "attack_shoulder_charge", "attack_bull_charge":
			return _pose_heavy_sweep_charge(clip_name, t)
		"grab_hold":
			return _pose_grab_hold()
		"grab_throw":
			return _pose_grab_throw(t)
		"hurt_light", "hurt_armor", "hurt_stagger":
			return _pose_hurt(clip_name, t)
		"knockdown_air":
			return _pose_knockdown_air(t)
		"knockdown_ground", "defeat_collapse":
			return _pose_knockdown_ground()
		"getup":
			return _pose_getup(t)
		"state_dizzy":
			return _pose_dizzy()
		"defeat_poof":
			return _pose_defeat_poof(t)
		"intro_drop":
			return _pose_intro_drop(t)
	return _pose_idle()


func _pose_idle() -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	match actor_id:
		"bamboo_stalker":
			# Low crouched predatory martial stance with staff-ready sway & head scan
			var b: float = sin(_anim_time * 3.8)
			var sway: float = cos(_anim_time * 1.9)
			p["hip_off"] = Vector2(sway * 2.5, 8.5 + b * 3.2)
			p["torso_rot"] = 0.16 + b * 0.035
			p["head_rot"] = -0.10 + sway * 0.08
			p["leg_f_rot"] = -0.34 - b * 0.04
			p["knee_f_rot"] = 0.44 + b * 0.06
			p["leg_b_rot"] = 0.28 + b * 0.04
			p["knee_b_rot"] = 0.24 + b * 0.05
			p["arm_f_rot"] = -0.36 + b * 0.09
			p["arm_b_rot"] = 0.28 - b * 0.08
		"boar_bruiser":
			# Heavy chest-heave, shoulder roll & periodic impatient foot stomp
			var b: float = sin(_anim_time * 2.8)
			var stomp: float = pow(maxf(0.0, sin(_anim_time * 1.4)), 6.0)
			p["hip_off"] = Vector2(0.0, 5.0 + b * 4.0)
			p["root_scale"] = Vector2(1.0 + b * 0.025, 1.0 - b * 0.02)
			p["torso_rot"] = 0.10 + b * 0.045
			p["head_rot"] = -0.06 - b * 0.05
			p["leg_f_rot"] = -0.22 - stomp * 0.32
			p["knee_f_rot"] = 0.28 + stomp * 0.52
			p["leg_b_rot"] = 0.24
			p["knee_b_rot"] = 0.18 + b * 0.04
			p["arm_f_rot"] = -0.12 + sin(_anim_time * 2.8 + 0.8) * 0.14
			p["arm_b_rot"] = 0.22 - sin(_anim_time * 2.8) * 0.12
		"sling_imp":
			# Restless crouched double-tempo bounce, mischievous head twitch & sling twirl readiness
			var hop: float = absf(sin(_anim_time * 5.6))
			var twitch: float = sin(_anim_time * 9.0) * maxf(0.0, sin(_anim_time * 1.8))
			p["hip_off"] = Vector2(sin(_anim_time * 2.8) * 3.0, 7.0 - hop * 5.5)
			p["torso_rot"] = 0.18 + hop * 0.05
			p["head_rot"] = -0.08 + twitch * 0.16
			p["leg_f_rot"] = -0.36 + hop * 0.14
			p["knee_f_rot"] = 0.56 - hop * 0.22
			p["leg_b_rot"] = 0.26 - hop * 0.10
			p["knee_b_rot"] = 0.42 - hop * 0.16
			p["arm_f_rot"] = -0.45 + sin(_anim_time * 6.2) * 0.22
			p["arm_b_rot"] = 0.35 - hop * 0.14
		"forest_troll":
			# Towering slow diaphragmatic breath heave, heavy club shoulder-rest sway & glare
			var b: float = sin(_anim_time * 2.1)
			var sway: float = sin(_anim_time * 1.05)
			p["hip_off"] = Vector2(sway * 3.0, 6.0 + b * 5.5)
			p["root_scale"] = Vector2(1.0 + b * 0.022, 1.0 - b * 0.018)
			p["torso_rot"] = 0.08 + b * 0.04
			p["head_rot"] = -0.08 + sway * 0.07
			p["leg_f_rot"] = -0.18 - b * 0.03
			p["knee_f_rot"] = 0.24 + b * 0.05
			p["leg_b_rot"] = 0.22 + b * 0.03
			p["knee_b_rot"] = 0.18 + b * 0.04
			p["arm_f_rot"] = -0.28 + b * 0.10
			p["arm_b_rot"] = 0.18 - b * 0.08
		"long":
			# Agile boxer bounce with crisp fighting guard
			var b: float = sin(_anim_time * 5.2)
			p["hip_off"] = Vector2(sin(_anim_time * 2.6) * 2.0, 3.0 + b * 3.4)
			p["torso_rot"] = 0.06 + b * 0.03
			p["head_rot"] = -0.04 - b * 0.03
			p["leg_f_rot"] = -0.20 - b * 0.04
			p["knee_f_rot"] = 0.24 + b * 0.06
			p["leg_b_rot"] = 0.22 + b * 0.04
			p["knee_b_rot"] = 0.18 + b * 0.05
			p["arm_f_rot"] = -0.34 + b * 0.09
			p["arm_b_rot"] = -0.10 - b * 0.08
		"pachai":
			# Compact Muay Thai guard with poised knee rhythm
			var b: float = sin(_anim_time * 4.4)
			p["hip_off"] = Vector2(0.0, 4.0 + b * 3.2)
			p["torso_rot"] = 0.05 + b * 0.028
			p["head_rot"] = -0.03 + b * 0.02
			p["leg_f_rot"] = -0.24 - b * 0.05
			p["knee_f_rot"] = 0.30 + b * 0.07
			p["leg_b_rot"] = 0.20 + b * 0.03
			p["knee_b_rot"] = 0.20 + b * 0.05
			p["arm_f_rot"] = -0.44 + b * 0.07
			p["arm_b_rot"] = -0.22 - b * 0.07
		"anong":
			# Tall composed Northern Shaolin stance with relaxed breathing sway
			var b: float = sin(_anim_time * 3.6)
			p["hip_off"] = Vector2(sin(_anim_time * 1.8) * 2.0, 2.0 + b * 2.8)
			p["torso_rot"] = 0.02 + b * 0.025
			p["head_rot"] = -0.05 - b * 0.025
			p["leg_f_rot"] = -0.18 - b * 0.03
			p["knee_f_rot"] = 0.18 + b * 0.04
			p["leg_b_rot"] = 0.18 + b * 0.03
			p["knee_b_rot"] = 0.14 + b * 0.04
			p["arm_f_rot"] = -0.24 + b * 0.08
			p["arm_b_rot"] = 0.16 - b * 0.06
		"phouma":
			# Wide immovable powerhouse wrestler stance
			var b: float = sin(_anim_time * 3.1)
			p["hip_off"] = Vector2(0.0, 6.5 + b * 3.8)
			p["root_scale"] = Vector2(1.0 + b * 0.018, 1.0 - b * 0.014)
			p["torso_rot"] = 0.08 + b * 0.032
			p["head_rot"] = -0.05 - b * 0.025
			p["leg_f_rot"] = -0.26 - b * 0.03
			p["knee_f_rot"] = 0.34 + b * 0.06
			p["leg_b_rot"] = 0.26 + b * 0.03
			p["knee_b_rot"] = 0.24 + b * 0.05
			p["arm_f_rot"] = -0.22 + b * 0.08
			p["arm_b_rot"] = 0.20 - b * 0.07
		_:
			var b: float = sin(_anim_time * 4.2)
			p["hip_off"] = Vector2(0.0, 3.0 + b * 3.0)
			p["torso_rot"] = b * 0.03
			p["arm_f_rot"] = -0.22 + b * 0.07
			p["arm_b_rot"] = 0.14 - b * 0.06
	return p


func _pose_locomotion(clip_name: String) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var is_stomp: bool = clip_name == "walk_stomp"
	var is_hop: bool = clip_name == "hop_move"
	var rate: float = 11.2 if clip_name == "walk" else (6.6 if is_stomp else 11.8)
	var cyc: float = _anim_time * rate
	var s: float = sin(cyc)
	var c: float = cos(cyc)

	if is_hop:
		var air: float = absf(s)
		p["hip_off"] = Vector2(0.0, -air * 24.0 + 6.0)
		p["root_scale"] = Vector2(1.0 - air * 0.07, 1.0 + air * 0.09)
		p["torso_rot"] = 0.20 + air * 0.08
		p["head_rot"] = -0.10
		p["leg_f_rot"] = lerpf(-0.18, -0.68, air)
		p["knee_f_rot"] = lerpf(0.28, 1.05, air)
		p["leg_b_rot"] = lerpf(0.22, 0.52, air)
		p["knee_b_rot"] = lerpf(0.24, 0.92, air)
		p["arm_f_rot"] = -0.58 + air * 0.35
		p["arm_b_rot"] = 0.42 - air * 0.30
		return p

	var stride_amp: float = 0.56 if not is_stomp else 0.42
	var lift_f: float = maxf(0.0, sin(cyc + 0.65))
	var lift_b: float = maxf(0.0, sin(cyc + PI + 0.65))
	var bounce: float = -absf(c) * (9.5 if not is_stomp else 12.0) + (5.5 if is_stomp else 2.0)

	p["hip_off"] = Vector2(0.0, bounce)
	p["hip_rot"] = s * 0.04
	p["torso_rot"] = (0.12 if not is_stomp else 0.10) + absf(s) * 0.04
	p["head_rot"] = -0.06 - s * 0.03
	p["leg_f_rot"] = -s * stride_amp - lift_f * 0.16
	p["knee_f_rot"] = 0.12 + lift_f * (0.78 if not is_stomp else 0.62)
	p["leg_b_rot"] = s * stride_amp - lift_b * 0.16
	p["knee_b_rot"] = 0.12 + lift_b * (0.78 if not is_stomp else 0.62)
	p["arm_f_rot"] = -0.28 + s * 0.44
	p["arm_b_rot"] = 0.10 - s * 0.46
	if is_stomp:
		var footfall: float = pow(1.0 - absf(c), 4.0)
		p["root_scale"] = Vector2(1.0 + footfall * 0.05, 1.0 - footfall * 0.04)
	return p


func _pose_jump(rising: bool) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	if rising:
		p["hip_off"] = Vector2(0.0, -4.0)
		p["root_scale"] = Vector2(0.94, 1.08)
		p["torso_rot"] = -0.10
		p["head_rot"] = -0.08
		p["leg_f_rot"] = -0.68
		p["knee_f_rot"] = 1.08
		p["leg_b_rot"] = 0.28
		p["knee_b_rot"] = 0.65
		p["arm_f_rot"] = -0.82
		p["arm_b_rot"] = 0.42
	else:
		p["hip_off"] = Vector2(0.0, 2.0)
		p["root_scale"] = Vector2(1.03, 0.96)
		p["torso_rot"] = 0.14
		p["head_rot"] = 0.06
		p["leg_f_rot"] = -0.34
		p["knee_f_rot"] = 0.46
		p["leg_b_rot"] = 0.42
		p["knee_b_rot"] = 0.72
		p["arm_f_rot"] = -0.32
		p["arm_b_rot"] = 0.58
	return p


func _pose_lead_punch(clip_name: String, t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var heavy: bool = clip_name == "phouma_heavy_palm"
	var long_reach: bool = clip_name == "anong_long_palm"
	var w: Vector3 = _strike_weights(t, 0.22 if not heavy else 0.28, 0.68)
	var wind: float = w.x
	var imp: float = w.y

	p["hip_off"] = Vector2(imp * (10.0 if long_reach else 7.0) - wind * 6.0, 4.0 + imp * 4.0)
	p["torso_rot"] = -0.14 * wind + (0.24 if heavy else 0.18) * imp
	p["head_rot"] = -0.08 * imp
	p["leg_f_rot"] = -0.18 - 0.26 * imp
	p["knee_f_rot"] = 0.22 + 0.26 * imp
	p["leg_b_rot"] = 0.16 + 0.28 * imp
	p["knee_b_rot"] = 0.16
	p["arm_f_rot"] = -0.22 - 0.62 * wind + (0.20 if heavy else -0.04) * imp
	p["arm_f_off"] = Vector2(-14.0 * wind + (32.0 if long_reach else 24.0) * imp, -4.0 * imp)
	p["arm_b_rot"] = 0.16 + 0.28 * wind - 0.52 * imp
	p["weapon_rot"] = 0.35 * imp if heavy else 0.12 * imp

	p["smear_vis"] = t >= 0.22 and t <= 0.68
	p["smear_off"] = Vector2(18.0 if long_reach else 8.0, -4.0)
	p["smear_rot"] = 0.18 if heavy else -0.04
	p["smear_scale"] = Vector2(1.08, 0.92) if long_reach else Vector2(0.92, 0.88)
	return p


func _pose_rear_cross(clip_name: String, t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var long_reach: bool = clip_name == "anong_reach_straight"
	var w: Vector3 = _strike_weights(t, 0.24, 0.70)
	var wind: float = w.x
	var imp: float = w.y

	# Deep rear-shoulder cross punch driving arm_back forward while arm_front guards the chin
	p["hip_off"] = Vector2(imp * 12.0 - wind * 6.0, 5.0 + imp * 3.0)
	p["torso_rot"] = -0.20 * wind + 0.28 * imp
	p["head_rot"] = -0.12 * imp
	p["leg_f_rot"] = -0.22 - 0.30 * imp
	p["knee_f_rot"] = 0.24 + 0.32 * imp
	p["leg_b_rot"] = 0.20 + 0.36 * imp
	p["knee_b_rot"] = 0.12
	p["arm_b_rot"] = 0.45 * wind - 0.22 * imp
	p["arm_b_off"] = Vector2(-12.0 * wind + (36.0 if long_reach else 28.0) * imp, -10.0 * imp)
	p["arm_f_rot"] = -0.52 - 0.30 * imp
	p["arm_f_off"] = Vector2(-10.0 * imp, 4.0)
	p["weapon_rot"] = -0.45 * imp

	p["smear_vis"] = t >= 0.24 and t <= 0.70
	p["smear_off"] = Vector2(20.0 if long_reach else 12.0, -8.0)
	p["smear_rot"] = 0.06
	p["smear_scale"] = Vector2(1.06, 0.94)
	return p


func _pose_elbow_slash(t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.24, 0.70)
	var wind: float = w.x
	var imp: float = w.y

	p["hip_off"] = Vector2(imp * 12.0 - wind * 6.0, 6.0)
	p["torso_rot"] = -0.22 * wind + 0.30 * imp
	p["head_rot"] = -0.14 * imp
	p["leg_f_rot"] = -0.26 - 0.24 * imp
	p["knee_f_rot"] = 0.32 + 0.26 * imp
	p["leg_b_rot"] = 0.24 + 0.28 * imp
	p["arm_f_rot"] = 0.55 * wind - 0.92 * imp
	p["arm_f_off"] = Vector2(-12.0 * wind + 22.0 * imp, -10.0 * imp)
	p["arm_b_rot"] = -0.45 * imp
	p["weapon_rot"] = -0.65 * imp

	p["smear_vis"] = t >= 0.24 and t <= 0.70
	p["smear_off"] = Vector2(8.0, -14.0)
	p["smear_rot"] = -0.42
	p["smear_scale"] = Vector2(0.96, 0.96)
	return p


func _pose_stomp_kick(t: float) -> Dictionary:
	# Phouma's heavy boot stomp-kick: chambers heavy knee high then rams forward-down
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.28, 0.72)
	var wind: float = w.x
	var imp: float = w.y

	p["hip_off"] = Vector2(imp * 8.0 - wind * 4.0, 2.0 + imp * 4.0)
	p["torso_rot"] = -0.18 * wind - 0.24 * imp
	p["head_rot"] = 0.14 * imp
	# Back leg plants solidly; front leg chambers up then thrusts forward-low
	p["leg_b_rot"] = 0.18 + 0.16 * imp
	p["knee_b_rot"] = 0.20 + 0.14 * imp
	p["leg_f_rot"] = -0.20 - 1.18 * wind - 1.06 * imp
	p["knee_f_rot"] = 0.24 + 1.15 * wind + 0.14 * imp
	# Counter-balance arms & weapon tucked naturally during kick
	p["arm_f_rot"] = -0.58 - 0.28 * imp
	p["arm_f_off"] = Vector2(-8.0 * imp, 4.0)
	p["arm_b_rot"] = 0.52 * imp
	p["weapon_rot"] = -0.55 * imp

	p["smear_vis"] = t >= 0.28 and t <= 0.72
	p["smear_off"] = Vector2(18.0, 44.0)
	p["smear_rot"] = 0.34
	p["smear_scale"] = Vector2(1.14, 1.04)
	return p


func _pose_spin_kick(t: float) -> Dictionary:
	# Long's fast martial spinning mid-kick
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.25, 0.72)
	var wind: float = w.x
	var imp: float = w.y

	p["hip_off"] = Vector2(imp * 10.0 - wind * 6.0, -4.0 * imp)
	p["torso_rot"] = 0.18 * wind - 0.32 * imp
	p["head_rot"] = 0.18 * imp
	p["leg_b_rot"] = 0.16 + 0.12 * imp
	p["knee_b_rot"] = 0.16 + 0.10 * imp
	p["leg_f_rot"] = -0.18 - 0.95 * wind - 1.48 * imp
	p["knee_f_rot"] = 0.22 + 1.25 * wind + 0.08 * imp
	p["arm_f_rot"] = -0.68 - 0.32 * imp
	p["arm_f_off"] = Vector2(-10.0 * imp, 0.0)
	p["arm_b_rot"] = 0.62 * imp
	p["weapon_rot"] = -0.62 * imp

	p["smear_vis"] = t >= 0.25 and t <= 0.72
	p["smear_off"] = Vector2(22.0, 24.0)
	p["smear_rot"] = -0.06
	p["smear_scale"] = Vector2(1.18, 1.02)
	return p


func _pose_knee_shoulder_check(t: float) -> Dictionary:
	# PaChai's Muay Thai driving knee + lunging shoulder bash
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.26, 0.72)
	var wind: float = w.x
	var imp: float = w.y

	p["hip_off"] = Vector2(imp * 16.0 - wind * 8.0, -6.0 * imp + 6.0 * wind)
	p["torso_rot"] = -0.22 * wind + 0.26 * imp
	p["head_rot"] = -0.10 * imp
	p["leg_f_rot"] = -0.20 - 1.16 * imp
	p["knee_f_rot"] = 0.24 + 1.28 * imp
	p["leg_b_rot"] = 0.22 + 0.34 * imp
	p["knee_b_rot"] = 0.16
	p["arm_f_rot"] = -0.42 - 0.42 * wind + 0.35 * imp
	p["arm_b_rot"] = 0.35 * wind - 0.45 * imp
	p["weapon_rot"] = -0.45 * imp

	p["smear_vis"] = t >= 0.26 and t <= 0.72
	p["smear_off"] = Vector2(16.0, 12.0)
	p["smear_rot"] = -0.22
	p["smear_scale"] = Vector2(1.12, 1.08)
	return p


func _pose_whip_hook(t: float) -> Dictionary:
	# Anong's wide arcing back-to-front whip hook
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.26, 0.72)
	var wind: float = w.x
	var imp: float = w.y

	p["hip_off"] = Vector2(imp * 14.0 - wind * 8.0, 4.0)
	p["torso_rot"] = -0.28 * wind + 0.32 * imp
	p["head_rot"] = -0.14 * imp
	p["leg_f_rot"] = -0.22 - 0.32 * imp
	p["knee_f_rot"] = 0.22 + 0.30 * imp
	p["leg_b_rot"] = 0.20 + 0.34 * imp
	p["arm_f_rot"] = -1.05 * wind + 0.18 * imp
	p["arm_f_off"] = Vector2(-18.0 * wind + 36.0 * imp, -6.0 * imp)
	p["arm_b_rot"] = 0.45 * wind - 0.55 * imp
	p["weapon_rot"] = 0.28 * imp

	p["smear_vis"] = t >= 0.26 and t <= 0.72
	p["smear_off"] = Vector2(24.0, -6.0)
	p["smear_rot"] = 0.14
	p["smear_scale"] = Vector2(1.24, 1.12)
	return p


func _pose_double_palm(t: float) -> Dictionary:
	# Phouma's simultaneous twin-arm powerhouse chest slam
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.30, 0.74)
	var wind: float = w.x
	var imp: float = w.y

	p["hip_off"] = Vector2(imp * 14.0 - wind * 10.0, 6.0 + wind * 4.0)
	p["torso_rot"] = -0.24 * wind + 0.30 * imp
	p["head_rot"] = -0.12 * imp
	p["leg_f_rot"] = -0.24 - 0.32 * imp
	p["knee_f_rot"] = 0.32 + 0.32 * imp
	p["leg_b_rot"] = 0.24 + 0.32 * imp
	p["arm_f_rot"] = -0.95 * wind - 0.04 * imp
	p["arm_f_off"] = Vector2(-16.0 * wind + 34.0 * imp, -4.0 * imp)
	p["arm_b_rot"] = 0.65 * wind - 0.14 * imp
	p["arm_b_off"] = Vector2(-14.0 * wind + 32.0 * imp, -8.0 * imp)
	p["weapon_rot"] = 0.22 * imp

	p["smear_vis"] = t >= 0.30 and t <= 0.74
	p["smear_off"] = Vector2(22.0, -4.0)
	p["smear_rot"] = 0.04
	p["smear_scale"] = Vector2(1.28, 1.18)
	return p


func _pose_high_roundhouse(t: float) -> Dictionary:
	# Long's soaring high roundhouse kick finisher
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.28, 0.74)
	var wind: float = w.x
	var imp: float = w.y

	p["hip_off"] = Vector2(imp * 10.0 - wind * 6.0, -8.0 * imp)
	p["torso_rot"] = 0.16 * wind - 0.40 * imp
	p["head_rot"] = 0.22 * imp
	p["leg_b_rot"] = 0.14 + 0.10 * imp
	p["knee_b_rot"] = 0.12 + 0.08 * imp
	p["leg_f_rot"] = -0.20 - 1.05 * wind - 1.92 * imp
	p["knee_f_rot"] = 0.20 + 1.32 * wind + 0.04 * imp
	p["arm_f_rot"] = -0.78 - 0.28 * imp
	p["arm_f_off"] = Vector2(-12.0 * imp, 4.0)
	p["arm_b_rot"] = 0.72 * imp
	p["weapon_rot"] = -0.72 * imp

	p["smear_vis"] = t >= 0.28 and t <= 0.74
	p["smear_off"] = Vector2(24.0, -14.0)
	p["smear_rot"] = -0.44
	p["smear_scale"] = Vector2(1.34, 1.24)
	return p


func _pose_rising_tiger_kick(t: float) -> Dictionary:
	# PaChai's vertical skyward rising tiger kick launcher finisher
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.28, 0.74)
	var wind: float = w.x
	var imp: float = w.y

	p["hip_off"] = Vector2(imp * 8.0, 8.0 * wind - 14.0 * imp)
	p["torso_rot"] = 0.22 * wind - 0.44 * imp
	p["head_rot"] = 0.20 * imp
	p["leg_b_rot"] = 0.18 + 0.12 * imp
	p["knee_b_rot"] = 0.34 * wind + 0.08 * imp
	p["leg_f_rot"] = -0.18 - 0.85 * wind - 2.04 * imp
	p["knee_f_rot"] = 0.32 + 1.20 * wind + 0.04 * imp
	p["arm_f_rot"] = -0.82 * imp
	p["arm_b_rot"] = 0.75 * imp
	p["weapon_rot"] = -0.75 * imp

	p["smear_vis"] = t >= 0.28 and t <= 0.74
	p["smear_off"] = Vector2(18.0, -28.0)
	p["smear_rot"] = -0.86
	p["smear_scale"] = Vector2(1.30, 1.26)
	return p


func _pose_snap_kick(t: float) -> Dictionary:
	# Anong's upright, razor-sharp long-reach front snap kick
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.26, 0.74)
	var wind: float = w.x
	var imp: float = w.y

	p["hip_off"] = Vector2(imp * 12.0 - wind * 4.0, -5.0 * imp)
	p["torso_rot"] = 0.10 * wind - 0.28 * imp
	p["head_rot"] = 0.14 * imp
	p["leg_b_rot"] = 0.16 + 0.10 * imp
	p["knee_b_rot"] = 0.12
	p["leg_f_rot"] = -0.18 - 1.10 * wind - 1.78 * imp
	p["knee_f_rot"] = 0.20 + 1.38 * wind + 0.04 * imp
	p["arm_f_rot"] = -0.58 - 0.22 * imp
	p["arm_b_rot"] = 0.56 * imp
	p["weapon_rot"] = -0.58 * imp

	p["smear_vis"] = t >= 0.26 and t <= 0.74
	p["smear_off"] = Vector2(28.0, 2.0)
	p["smear_rot"] = -0.24
	p["smear_scale"] = Vector2(1.36, 1.12)
	return p


func _pose_hammer_haymaker(t: float) -> Dictionary:
	# Phouma's / Boar Bruiser's colossal overhead powerhouse haymaker
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.32, 0.76)
	var wind: float = w.x
	var imp: float = w.y

	p["hip_off"] = Vector2(imp * 16.0 - wind * 10.0, 4.0 + imp * 8.0)
	p["torso_rot"] = -0.34 * wind + 0.38 * imp
	p["head_rot"] = -0.14 * imp
	p["leg_f_rot"] = -0.24 - 0.36 * imp
	p["knee_f_rot"] = 0.30 + 0.38 * imp
	p["leg_b_rot"] = 0.26 + 0.36 * imp
	p["arm_f_rot"] = -1.62 * wind + 0.42 * imp
	p["arm_f_off"] = Vector2(-18.0 * wind + 36.0 * imp, -12.0 * wind + 8.0 * imp)
	p["arm_b_rot"] = 0.52 * wind - 0.62 * imp
	p["weapon_rot"] = -0.45 * wind + 0.55 * imp

	p["smear_vis"] = t >= 0.32 and t <= 0.76
	p["smear_off"] = Vector2(24.0, 6.0)
	p["smear_rot"] = 0.46
	p["smear_scale"] = Vector2(1.38, 1.32)
	return p


func _pose_air_kick(clip_name: String, t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.16, 0.80)
	var imp: float = w.y
	var high: bool = clip_name == "anong_air_reach"

	p["torso_rot"] = -0.26 * imp
	p["head_rot"] = 0.12 * imp
	p["leg_f_rot"] = -0.45 - (1.28 if high else 1.05) * imp
	p["knee_f_rot"] = 0.45 * (1.0 - imp) + 0.05
	p["leg_b_rot"] = 0.38 * imp
	p["knee_b_rot"] = 1.18 * imp
	p["arm_f_rot"] = -0.78 * imp
	p["arm_b_rot"] = 0.68 * imp
	p["weapon_rot"] = -0.62 * imp

	p["smear_vis"] = t >= 0.16 and t <= 0.80
	p["smear_off"] = Vector2(24.0, 14.0 if not high else -4.0)
	p["smear_rot"] = -0.18 if high else 0.14
	p["smear_scale"] = Vector2(1.22, 1.05)
	return p


func _pose_air_knee(t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.16, 0.80)
	var imp: float = w.y

	p["torso_rot"] = 0.22 * imp
	p["leg_f_rot"] = -1.32 * imp
	p["knee_f_rot"] = 1.42 * imp
	p["leg_b_rot"] = 0.44 * imp
	p["knee_b_rot"] = 0.96 * imp
	p["arm_f_rot"] = -0.62 * imp
	p["arm_b_rot"] = -0.38 * imp
	p["smear_vis"] = t >= 0.16 and t <= 0.80
	p["smear_off"] = Vector2(18.0, 18.0)
	p["smear_rot"] = -0.12
	p["smear_scale"] = Vector2(1.10, 1.06)
	return p


func _pose_body_splash(t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var imp: float = _smooth(minf(1.0, t * 3.5))
	p["root_rot"] = 0.58 * imp
	p["torso_rot"] = 0.25 * imp
	p["leg_f_rot"] = -0.82 * imp
	p["knee_f_rot"] = 1.25 * imp
	p["leg_b_rot"] = -0.45 * imp
	p["knee_b_rot"] = 1.15 * imp
	p["arm_f_rot"] = -0.85 * imp
	p["arm_b_rot"] = 0.65 * imp
	p["smear_vis"] = t >= 0.18 and t <= 0.82
	p["smear_off"] = Vector2(12.0, 26.0)
	p["smear_rot"] = 0.72
	p["smear_scale"] = Vector2(1.32, 1.24)
	return p


func _pose_weapon_swing(clip_name: String, t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var is_poke: bool = clip_name == "attack_staff_poke"
	var w: Vector3 = _strike_weights(t, 0.28, 0.72)
	var wind: float = w.x
	var imp: float = w.y

	p["hip_off"] = Vector2(imp * 14.0 - wind * 8.0, 5.0)
	p["torso_rot"] = -0.22 * wind + 0.28 * imp
	p["leg_f_rot"] = -0.24 - 0.34 * imp
	p["knee_f_rot"] = 0.28 + 0.34 * imp
	p["leg_b_rot"] = 0.24 + 0.34 * imp
	p["arm_f_rot"] = (-0.52 * wind - 0.04 * imp) if is_poke else (-1.28 * wind + 0.34 * imp)
	p["arm_f_off"] = Vector2(-16.0 * wind + 36.0 * imp, -6.0 * wind)
	p["arm_b_rot"] = 0.35 * wind - 0.45 * imp
	p["weapon_rot"] = 0.08 * imp if is_poke else (-0.38 * wind + 0.52 * imp)

	p["smear_vis"] = t >= 0.28 and t <= 0.72
	p["smear_off"] = Vector2(28.0, -4.0)
	p["smear_rot"] = 0.0 if is_poke else 0.32
	p["smear_scale"] = Vector2(1.34, 1.12)
	return p


func _pose_launcher(t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.24, 0.72)
	var wind: float = w.x
	var imp: float = w.y

	p["hip_off"] = Vector2(imp * 10.0, 12.0 * wind - 16.0 * imp)
	p["torso_rot"] = 0.22 * wind - 0.28 * imp
	p["head_rot"] = -0.14 * imp
	p["leg_f_rot"] = -0.32 * wind - 0.44 * imp
	p["knee_f_rot"] = 0.56 * wind + 0.22 * imp
	p["leg_b_rot"] = 0.28 * wind + 0.22 * imp
	p["arm_f_rot"] = 0.65 * wind - 1.38 * imp
	p["arm_f_off"] = Vector2(-14.0 * wind + 24.0 * imp, 8.0 * wind - 14.0 * imp)
	p["arm_b_rot"] = 0.48 * imp
	p["weapon_rot"] = -0.45 * imp

	p["smear_vis"] = t >= 0.24 and t <= 0.72
	p["smear_off"] = Vector2(18.0, -26.0)
	p["smear_rot"] = -0.96
	p["smear_scale"] = Vector2(1.24, 1.24)
	return p


func _pose_special(clip_name: String, t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.22, 0.78)
	var wind: float = w.x
	var imp: float = w.y
	var active: bool = t >= 0.22 and t <= 0.78

	if clip_name == "long_hundred_fists":
		var flur: float = sin(t * 42.0)
		p["hip_off"] = Vector2(12.0 * imp, 6.0)
		p["torso_rot"] = 0.22 * imp + flur * 0.08
		p["leg_f_rot"] = -0.38 * imp
		p["knee_f_rot"] = 0.44 * imp
		p["leg_b_rot"] = 0.40 * imp
		p["arm_f_rot"] = -0.12 + flur * 0.36
		p["arm_f_off"] = Vector2(22.0 + flur * 18.0, -6.0 + flur * 10.0)
		p["arm_b_rot"] = -0.12 - flur * 0.36
		p["arm_b_off"] = Vector2(22.0 - flur * 18.0, -6.0 - flur * 10.0)
		p["smear_vis"] = active
		p["smear_off"] = Vector2(26.0, -6.0)
		p["smear_rot"] = flur * 0.35
		p["smear_scale"] = Vector2(1.48, 1.36)
		return p

	if clip_name == "pachai_whirlwind_sweep":
		p["hip_off"] = Vector2(8.0 * imp, 18.0 * imp)
		p["torso_rot"] = -0.34 * imp
		p["leg_b_rot"] = 0.32 * imp
		p["knee_b_rot"] = 0.72 * imp
		p["leg_f_rot"] = -1.32 * imp
		p["knee_f_rot"] = 0.08
		p["arm_f_rot"] = -0.82 * imp
		p["arm_b_rot"] = 0.68 * imp
		p["smear_vis"] = active
		p["smear_off"] = Vector2(24.0, 38.0)
		p["smear_rot"] = 0.22
		p["smear_scale"] = Vector2(1.52, 1.18)
		return p

	if clip_name == "phouma_quake_slam":
		p["hip_off"] = Vector2(10.0 * imp, -18.0 * wind + 18.0 * imp)
		p["torso_rot"] = -0.34 * wind + 0.44 * imp
		p["leg_f_rot"] = -0.44 * imp
		p["knee_f_rot"] = 0.68 * imp
		p["leg_b_rot"] = 0.38 * imp
		p["knee_b_rot"] = 0.56 * imp
		p["arm_f_rot"] = -1.75 * wind + 0.68 * imp
		p["arm_b_rot"] = -1.55 * wind + 0.58 * imp
		p["arm_f_off"] = Vector2(22.0 * imp, 14.0 * imp)
		p["smear_vis"] = active
		p["smear_off"] = Vector2(26.0, 22.0)
		p["smear_rot"] = 0.62
		p["smear_scale"] = Vector2(1.56, 1.44)
		return p

	if clip_name == "anong_thunderclap_wave":
		p["hip_off"] = Vector2(16.0 * imp - 8.0 * wind, 4.0)
		p["torso_rot"] = -0.26 * wind + 0.28 * imp
		p["leg_f_rot"] = -0.42 * imp
		p["knee_f_rot"] = 0.44 * imp
		p["leg_b_rot"] = 0.42 * imp
		p["arm_f_rot"] = -1.15 * wind - 0.05 * imp
		p["arm_b_rot"] = 0.95 * wind - 0.05 * imp
		p["arm_f_off"] = Vector2(36.0 * imp - 14.0 * wind, -4.0)
		p["arm_b_off"] = Vector2(34.0 * imp - 14.0 * wind, -4.0)
		p["smear_vis"] = active
		p["smear_off"] = Vector2(34.0, -4.0)
		p["smear_scale"] = Vector2(1.54, 1.38)
		return p

	# Default dynamic dragon blitz / rising tiger / blazing fist / boss enrage
	var pulse: float = sin(t * 28.0) if active else 0.0
	p["hip_off"] = Vector2(16.0 * imp - 8.0 * wind, -6.0 * imp)
	p["torso_rot"] = -0.22 * wind + 0.26 * imp
	p["leg_f_rot"] = -0.44 * imp - (0.75 * maxf(0.0, pulse) if clip_name in ["long_golden_dragon_rush", "pachai_rising_tiger"] else 0.0)
	p["knee_f_rot"] = 0.48 * imp
	p["leg_b_rot"] = 0.44 * imp
	p["arm_f_rot"] = -0.95 * wind + (-0.12 + pulse * 0.42) * imp
	p["arm_f_off"] = Vector2(34.0 * imp - 16.0 * wind, -6.0 * imp)
	p["arm_b_rot"] = 0.35 * wind - 0.55 * imp
	p["smear_vis"] = active
	p["smear_off"] = Vector2(26.0, -6.0)
	p["smear_rot"] = pulse * 0.32
	p["smear_scale"] = Vector2(1.46, 1.34)
	return p


func _pose_sling_shot(t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.38, 0.72)
	var wind: float = w.x
	var imp: float = w.y

	p["hip_off"] = Vector2(-6.0 * wind + 8.0 * imp, 6.0)
	p["torso_rot"] = -0.24 * wind + 0.22 * imp
	p["leg_f_rot"] = -0.34
	p["knee_f_rot"] = 0.48
	p["leg_b_rot"] = 0.30
	p["arm_f_rot"] = (-1.15 + sin(t * 24.0) * 0.35) * wind + 0.14 * imp
	p["arm_f_off"] = Vector2(20.0 * imp, -8.0 * wind)
	p["smear_vis"] = t >= 0.38 and t <= 0.68
	p["smear_off"] = Vector2(14.0, -10.0)
	p["smear_scale"] = Vector2(0.85, 0.85)
	return p


func _pose_club_slam(t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.44, 0.74)
	var wind: float = w.x
	var imp: float = w.y

	p["hip_off"] = Vector2(14.0 * imp - 8.0 * wind, -10.0 * wind + 14.0 * imp)
	p["torso_rot"] = -0.26 * wind + 0.32 * imp
	p["head_rot"] = -0.14 * wind + 0.10 * imp
	p["leg_f_rot"] = -0.28 - 0.28 * imp
	p["knee_f_rot"] = 0.34 + 0.38 * imp
	p["leg_b_rot"] = 0.28 + 0.24 * imp
	p["arm_f_rot"] = -1.65 * wind + 0.68 * imp
	p["arm_b_rot"] = -0.65 * wind + 0.35 * imp
	p["smear_vis"] = t >= 0.42 and t <= 0.74
	p["smear_off"] = Vector2(40.0, 12.0)
	p["smear_rot"] = 0.56
	p["smear_scale"] = Vector2(1.90, 1.85)
	return p


func _pose_heavy_sweep_charge(clip_name: String, t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.36, 0.78)
	var wind: float = w.x
	var imp: float = w.y
	var is_charge: bool = clip_name in ["attack_shoulder_charge", "attack_bull_charge"]

	p["hip_off"] = Vector2(18.0 * imp - 10.0 * wind, 8.0 * imp)
	p["torso_rot"] = -0.20 * wind + (0.36 if is_charge else 0.28) * imp
	p["leg_f_rot"] = -0.34 - (0.35 * sin(t * 20.0) if is_charge else 0.24) * imp
	p["knee_f_rot"] = 0.48 * imp
	p["leg_b_rot"] = 0.36 + (0.35 * sin(t * 20.0) if is_charge else 0.24) * imp
	p["arm_f_rot"] = -0.88 * wind + 0.08 * imp
	p["arm_f_off"] = Vector2(36.0 * imp - 16.0 * wind, 0.0)
	p["arm_b_rot"] = 0.42 * imp
	p["smear_vis"] = t >= 0.36 and t <= 0.78
	p["smear_off"] = Vector2(34.0, 0.0)
	p["smear_scale"] = Vector2(1.58, 1.28)
	return p


func _pose_grab_hold() -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var strain: float = sin(_anim_time * 12.0) * 0.04
	p["hip_off"] = Vector2(4.0, 6.0)
	p["torso_rot"] = 0.16 + strain
	p["leg_f_rot"] = -0.28
	p["knee_f_rot"] = 0.38
	p["leg_b_rot"] = 0.26
	p["arm_f_rot"] = -0.14
	p["arm_f_off"] = Vector2(16.0, 0.0)
	p["arm_b_rot"] = -0.12
	p["arm_b_off"] = Vector2(14.0, 0.0)
	return p


func _pose_grab_throw(t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var w: Vector3 = _strike_weights(t, 0.40, 0.80)
	var wind: float = w.x
	var imp: float = w.y

	p["hip_off"] = Vector2(12.0 * imp - 8.0 * wind, 6.0 * wind)
	p["torso_rot"] = -0.32 * wind + 0.36 * imp
	p["leg_f_rot"] = -0.32 * imp
	p["knee_f_rot"] = 0.36 * imp
	p["leg_b_rot"] = 0.32 * imp
	p["arm_f_rot"] = -1.32 * wind + 0.22 * imp
	p["arm_b_rot"] = -1.10 * wind + 0.14 * imp
	p["smear_vis"] = t >= 0.40 and t <= 0.78
	p["smear_off"] = Vector2(20.0, -8.0)
	p["smear_rot"] = 0.34
	p["smear_scale"] = Vector2(1.25, 1.15)
	return p


func _pose_hurt(clip_name: String, t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var recoil: float = 1.0 - _smooth(t) * 0.45
	var mult: float = 1.3 if clip_name == "hurt_stagger" else (0.65 if clip_name == "hurt_armor" else 1.0)
	p["root_pos"] = Vector2(-10.0 * mult * recoil, 0.0)
	p["torso_rot"] = -0.26 * mult * recoil
	p["head_rot"] = -0.22 * mult * recoil
	p["leg_f_rot"] = -0.18
	p["knee_f_rot"] = 0.24
	p["leg_b_rot"] = 0.22
	p["arm_f_rot"] = 0.38 * mult * recoil
	p["arm_b_rot"] = 0.32 * mult * recoil
	return p


func _pose_knockdown_air(t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	p["root_rot"] = -1.10 - t * 0.46
	p["root_pos"] = Vector2(0.0, -38.0)
	p["leg_f_rot"] = -0.45
	p["knee_f_rot"] = 0.55
	p["leg_b_rot"] = 0.25
	p["knee_b_rot"] = 0.35
	p["arm_f_rot"] = -0.85
	p["arm_b_rot"] = 0.65
	return p


func _pose_knockdown_ground() -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	p["root_rot"] = -1.52
	p["root_pos"] = Vector2(-24.0, -28.0)
	p["leg_f_rot"] = -0.08
	p["knee_f_rot"] = 0.16
	p["leg_b_rot"] = 0.10
	p["knee_b_rot"] = 0.10
	p["arm_f_rot"] = 0.22
	p["arm_b_rot"] = -0.18
	return p


func _pose_getup(t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var u: float = _smooth(t)
	p["root_rot"] = lerpf(-1.35, 0.0, u)
	p["root_pos"] = Vector2(lerpf(-18.0, 0.0, u), lerpf(-22.0, 0.0, u))
	p["hip_off"] = Vector2(0.0, (1.0 - u) * 14.0)
	p["torso_rot"] = (1.0 - u) * 0.28
	p["leg_f_rot"] = lerpf(-0.62, -0.18, u)
	p["knee_f_rot"] = lerpf(0.95, 0.22, u)
	return p


func _pose_dizzy() -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var sway: float = sin(_anim_time * 6.0)
	p["hip_off"] = Vector2(sway * 6.0, 6.0)
	p["torso_rot"] = sway * 0.20
	p["head_rot"] = -sway * 0.26
	p["leg_f_rot"] = -0.22
	p["knee_f_rot"] = 0.34
	p["leg_b_rot"] = 0.22
	p["knee_b_rot"] = 0.28
	p["arm_f_rot"] = 0.35 + sway * 0.22
	p["arm_b_rot"] = 0.25 - sway * 0.22
	return p


func _pose_defeat_poof(t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var s: float = maxf(0.15, 1.0 - t * 0.85)
	p["root_scale"] = Vector2(s, s)
	p["root_rot"] = t * 4.5
	return p


func _pose_intro_drop(t: float) -> Dictionary:
	var p: Dictionary = _make_neutral_pose()
	var u: float = _smooth(t)
	p["hip_off"] = Vector2(0.0, sin(u * PI) * 16.0)
	p["torso_rot"] = lerpf(-0.14, 0.16, u)
	p["leg_f_rot"] = -0.34
	p["knee_f_rot"] = 0.54
	p["leg_b_rot"] = 0.30
	p["arm_f_rot"] = lerpf(-0.45, -1.05, u)
	return p
