class_name CutoutRig
extends Node2D
## Articulated Streets of Rage 4 painted 2D cutout rig mounted inside VisualPivot/CharacterComposite (CanvasGroup).
## Uses Snappy Hybrid animation: smooth 60 FPS idle breathing/locomotion + stepped combat impact poses & comic smears.

const ACTOR_PROFILES: Dictionary = {
	"long": {"legs_y": -56.0, "torso_y": -136.0, "head_y": -202.0, "arm_f": Vector2(18.0, -142.0), "arm_b": Vector2(-18.0, -138.0), "smear": "res://art/vfx/smear_gold.png", "scale": 1.0},
	"pachai": {"legs_y": -58.0, "torso_y": -140.0, "head_y": -208.0, "arm_f": Vector2(18.0, -144.0), "arm_b": Vector2(-18.0, -140.0), "smear": "res://art/vfx/smear_green.png", "scale": 1.0},
	"anong": {"legs_y": -60.0, "torso_y": -144.0, "head_y": -212.0, "arm_f": Vector2(22.0, -148.0), "arm_b": Vector2(-18.0, -144.0), "smear": "res://art/vfx/smear_blue.png", "scale": 1.0},
	"phouma": {"legs_y": -56.0, "torso_y": -142.0, "head_y": -210.0, "arm_f": Vector2(26.0, -146.0), "arm_b": Vector2(-24.0, -142.0), "smear": "res://art/vfx/smear_red.png", "scale": 1.04},
	"bamboo_stalker": {"legs_y": -58.0, "torso_y": -138.0, "head_y": -202.0, "arm_f": Vector2(22.0, -140.0), "arm_b": Vector2(-18.0, -136.0), "smear": "res://art/vfx/smear_gold.png", "scale": 1.0},
	"boar_bruiser": {"legs_y": -62.0, "torso_y": -150.0, "head_y": -218.0, "arm_f": Vector2(30.0, -154.0), "arm_b": Vector2(-28.0, -148.0), "smear": "res://art/vfx/smear_red.png", "scale": 1.05},
	"sling_imp": {"legs_y": -36.0, "torso_y": -86.0, "head_y": -132.0, "arm_f": Vector2(14.0, -88.0), "arm_b": Vector2(-14.0, -86.0), "smear": "res://art/vfx/smear_amber.png", "scale": 1.0},
	"forest_troll": {"legs_y": -108.0, "torso_y": -270.0, "head_y": -386.0, "arm_f": Vector2(72.0, -264.0), "arm_b": Vector2(-62.0, -258.0), "smear": "res://art/vfx/smear_amber.png", "scale": 1.0},
}

var actor_id: String = "long"
var _profile: Dictionary = {}
var _anim_time: float = 0.0
var _active_clip: String = "idle"
var _clip_elapsed: float = 0.0
var _clip_duration: float = 0.5
var _custom_weapon_tex: Texture2D
var _show_custom_weapon: bool = false
var _pipe_override: bool = false
var _pipe_tex: Texture2D

var root_pivot: Node2D
var arm_back_sprite: Sprite2D
var legs_a_sprite: Sprite2D
var legs_b_sprite: Sprite2D
var torso_pivot: Node2D
var torso_sprite: Sprite2D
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

	arm_back_sprite = Sprite2D.new()
	arm_back_sprite.name = "ArmBack"
	root_pivot.add_child(arm_back_sprite)

	legs_a_sprite = Sprite2D.new()
	legs_a_sprite.name = "LegsA"
	root_pivot.add_child(legs_a_sprite)

	legs_b_sprite = Sprite2D.new()
	legs_b_sprite.name = "LegsB"
	legs_b_sprite.visible = false
	root_pivot.add_child(legs_b_sprite)

	torso_pivot = Node2D.new()
	torso_pivot.name = "TorsoPivot"
	root_pivot.add_child(torso_pivot)

	torso_sprite = Sprite2D.new()
	torso_sprite.name = "Torso"
	torso_pivot.add_child(torso_sprite)

	head_sprite = Sprite2D.new()
	head_sprite.name = "Head"
	torso_pivot.add_child(head_sprite)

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

	var smear_path: String = String(_profile.get("smear", "res://art/vfx/smear_gold.png"))
	if ResourceLoader.exists(smear_path):
		smear_sprite.texture = load(smear_path) as Texture2D

	var s: float = float(_profile.get("scale", 1.0))
	root_pivot.scale = Vector2(s, s)
	_apply_rest_layout()
	return true


func has_valid_textures() -> bool:
	return (
		head_sprite != null and head_sprite.texture != null
		and torso_sprite != null and torso_sprite.texture != null
		and arm_front_sprite != null and arm_front_sprite.texture != null
		and legs_a_sprite != null and legs_a_sprite.texture != null
	)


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
		_active_clip = clip_name
		_clip_elapsed = 0.0
		_clip_duration = maxf(0.12, duration_sec)
		_evaluate_pose()


func step_pose(delta: float, is_paused: bool = false) -> void:
	if is_paused or root_pivot == null:
		return
	_anim_time += delta
	_clip_elapsed += delta
	_evaluate_pose()


func _apply_rest_layout() -> void:
	var legs_h: float = float(legs_a_sprite.texture.get_height()) if legs_a_sprite.texture != null else 110.0
	var torso_h: float = float(torso_sprite.texture.get_height()) if torso_sprite.texture != null else 104.0
	var head_h: float = float(head_sprite.texture.get_height()) if head_sprite.texture != null else 88.0
	var arm_w: float = float(arm_front_sprite.texture.get_width()) if arm_front_sprite.texture != null else 96.0
	var torso_w: float = float(torso_sprite.texture.get_width()) if torso_sprite.texture != null else 96.0

	var legs_y: float = -legs_h * 0.5 + 4.0
	var torso_y: float = -legs_h - torso_h * 0.42 + 16.0
	var head_y: float = torso_y - torso_h * 0.44 - head_h * 0.34 + 10.0
	var shoulder_x: float = -torso_w * 0.14
	var shoulder_y: float = -torso_h * 0.16

	legs_a_sprite.position = Vector2(0.0, legs_y)
	legs_b_sprite.position = Vector2(0.0, legs_y)
	torso_pivot.position = Vector2(0.0, torso_y)
	torso_sprite.position = Vector2.ZERO
	head_sprite.position = Vector2(4.0, head_y - torso_y)
	arm_front_pivot.position = Vector2(shoulder_x, shoulder_y)
	var arm_off_y: float = 52.0 if actor_id == "forest_troll" else 4.0
	arm_front_sprite.position = Vector2(arm_w * 0.34, arm_off_y)
	weapon_sprite.position = Vector2(arm_w * 0.72, -4.0)
	arm_back_sprite.position = Vector2(torso_w * 0.24, torso_y - torso_h * 0.08)
	smear_sprite.position = Vector2(arm_w * 0.85, torso_y - 4.0)


func _evaluate_pose() -> void:
	if root_pivot == null:
		return
	_apply_rest_layout()
	var t: float = clampf(_clip_elapsed / maxf(0.08, _clip_duration), 0.0, 1.0)
	var base_s: float = float(_profile.get("scale", 1.0))
	# Reset dynamic transforms
	root_pivot.scale = Vector2(base_s, base_s)
	root_pivot.rotation = 0.0
	root_pivot.position = Vector2.ZERO
	torso_pivot.rotation = 0.0
	head_sprite.rotation = 0.0
	arm_front_pivot.rotation = 0.0
	arm_back_sprite.rotation = 0.0
	legs_a_sprite.visible = true
	legs_b_sprite.visible = false
	legs_a_sprite.rotation = 0.0
	legs_b_sprite.rotation = 0.0
	smear_sprite.visible = false
	smear_sprite.rotation = 0.0
	smear_sprite.scale = Vector2.ONE

	match _active_clip:
		"idle":
			# Smooth 60 FPS fighting stance breathing
			var breath: float = sin(_anim_time * 4.2)
			torso_pivot.position.y += breath * 3.5
			torso_pivot.rotation = breath * 0.028
			arm_front_pivot.rotation = -0.18 + breath * 0.06
			arm_back_sprite.rotation = 0.14 - breath * 0.05
			head_sprite.position.y += breath * 1.4
		"walk", "walk_stomp", "hop_move":
			var rate: float = 10.5 if _active_clip == "walk" else (7.0 if _active_clip == "walk_stomp" else 11.5)
			var cyc: float = _anim_time * rate
			var use_b: bool = sin(cyc) > 0.0
			legs_a_sprite.visible = not use_b
			legs_b_sprite.visible = use_b
			var hop: float = -absf(cos(cyc)) * (22.0 if _active_clip == "hop_move" else 7.5)
			root_pivot.position.y = hop
			torso_pivot.rotation = 0.09
			arm_front_pivot.rotation = -0.35 + sin(cyc) * 0.32
			arm_back_sprite.rotation = -sin(cyc) * 0.35
		"jump_rise", "jump_fall":
			var rising: bool = _active_clip == "jump_rise"
			legs_a_sprite.visible = false
			legs_b_sprite.visible = true
			torso_pivot.rotation = -0.10 if rising else 0.12
			arm_front_pivot.rotation = -0.65 if rising else -0.25
			arm_back_sprite.rotation = 0.35
		"attack_1", "attack_2", "attack_3", "attack_4", "pipe_attack", "air_attack", "attack_staff_poke", "attack_haymaker", "attack_sling_shot":
			_pose_snappy_strike(t, _active_clip)
		"attack_launcher":
			# Rising upward uppercut launcher
			var active: bool = t >= 0.24 and t <= 0.72
			torso_pivot.rotation = -0.24 if active else 0.18
			torso_pivot.position.y += -14.0 if active else 8.0
			arm_front_pivot.rotation = -1.25 if active else 0.55
			arm_front_pivot.position.x += 20.0 if active else -14.0
			smear_sprite.visible = active
			smear_sprite.rotation = -0.95
			smear_sprite.scale = Vector2(1.18, 1.18)
		"special_1", "special_2", "enrage_half_hp":
			var active: bool = t >= 0.22 and t <= 0.78
			torso_pivot.rotation = 0.22 if active else -0.18
			arm_front_pivot.rotation = -0.12 + (sin(t * 28.0) * 0.45 if active else -0.95)
			arm_front_pivot.position.x += 34.0 if active else -16.0
			arm_back_sprite.rotation = -0.55 if active else 0.35
			smear_sprite.visible = active
			smear_sprite.scale = Vector2(1.42, 1.32)
			smear_sprite.rotation = sin(t * 20.0) * 0.35
		"attack_club_slam":
			var slam_down: bool = t >= 0.44
			torso_pivot.rotation = 0.24 if slam_down else -0.22
			arm_front_pivot.rotation = 0.65 if slam_down else -1.55
			smear_sprite.visible = t >= 0.42 and t <= 0.72
			smear_sprite.rotation = 0.55
			smear_sprite.scale = Vector2(1.85, 1.85)
		"attack_club_sweep", "attack_shoulder_charge", "attack_bull_charge":
			var active: bool = t >= 0.36 and t <= 0.78
			torso_pivot.rotation = 0.28 if active else -0.18
			arm_front_pivot.rotation = 0.08 if active else -0.85
			arm_front_pivot.position.x += 38.0 if active else -18.0
			smear_sprite.visible = active
			smear_sprite.scale = Vector2(1.55, 1.25)
		"grab_hold":
			torso_pivot.rotation = 0.14
			arm_front_pivot.rotation = -0.15
			arm_front_pivot.position.x += 16.0
		"grab_throw":
			var release: bool = t >= 0.42
			torso_pivot.rotation = 0.32 if release else -0.28
			arm_front_pivot.rotation = 0.15 if release else -1.25
			smear_sprite.visible = release and t <= 0.78
		"hurt_light", "hurt_armor", "hurt_stagger":
			torso_pivot.rotation = -0.24
			head_sprite.rotation = -0.18
			arm_front_pivot.rotation = 0.35
			root_pivot.position.x = -10.0
		"knockdown_air":
			root_pivot.rotation = -1.15 - t * 0.45
			root_pivot.position.y = -40.0
		"knockdown_ground", "defeat_collapse":
			root_pivot.rotation = -1.52
			root_pivot.position = Vector2(-24.0, -28.0)
		"getup":
			root_pivot.rotation = lerpf(-1.35, 0.0, t)
			root_pivot.position.y = lerpf(-22.0, 0.0, t)
		"state_dizzy":
			var sway: float = sin(_anim_time * 6.5)
			torso_pivot.rotation = sway * 0.18
			head_sprite.rotation = -sway * 0.22
		"defeat_poof":
			root_pivot.scale = Vector2(base_s, base_s) * maxf(0.15, 1.0 - t * 0.85)
			root_pivot.rotation = t * 4.5
		"intro_drop":
			torso_pivot.rotation = 0.16 if t > 0.55 else -0.12
			arm_front_pivot.rotation = -0.95 if t > 0.55 else -0.45


func _pose_snappy_strike(t: float, clip_name: String) -> void:
	# Snappy SoR4 3-beat combat cadence: anticipation -> stepped impact hold -> recovery
	var is_heavy: bool = clip_name in ["attack_3", "attack_4", "pipe_attack", "attack_haymaker"]
	var windup_end: float = 0.25 if not is_heavy else 0.30
	var active_end: float = 0.68 if not is_heavy else 0.74
	if t < windup_end:
		# Pull-back anticipation
		torso_pivot.rotation = -0.16
		arm_front_pivot.rotation = -0.78 if clip_name != "attack_3" else 0.42
		arm_front_pivot.position.x -= 14.0
		arm_back_sprite.rotation = 0.28
	elif t <= active_end:
		# Stepped impact hold + comic smear
		torso_pivot.rotation = 0.22 if clip_name != "attack_3" else -0.12
		arm_front_pivot.position.x += 34.0 if is_heavy else 24.0
		if clip_name == "attack_3":
			arm_front_pivot.rotation = -0.72
		elif clip_name == "attack_4":
			arm_front_pivot.rotation = 0.14
			legs_a_sprite.visible = false
			legs_b_sprite.visible = true
		else:
			arm_front_pivot.rotation = -0.06
		arm_back_sprite.rotation = -0.45
		smear_sprite.visible = true
		smear_sprite.scale = Vector2(1.22, 1.15) if is_heavy else Vector2(0.92, 0.92)
		smear_sprite.rotation = -0.35 if clip_name == "attack_3" else 0.08
	else:
		# Crisp recovery settle
		var rec: float = (t - active_end) / maxf(0.05, 1.0 - active_end)
		torso_pivot.rotation = lerpf(0.18, 0.0, rec)
		arm_front_pivot.rotation = lerpf(0.05, -0.18, rec)
		arm_front_pivot.position.x += lerpf(16.0, 0.0, rec)
