class_name FighterBase
extends CharacterBody2D
## 2.5D belt-scroller fighter base class with unified CanvasGroup Streets of Rage 4 Comic Cel CutoutRig,
## AnimationTree, hitstop freeze/jitter, dynamic floor-plane shadow, and floating combat numbers.

signal health_changed(current_hp: int, max_hp: int)
signal defeated(fighter: FighterBase)

const DEFAULT_GRAVITY_Z: float = 1750.0
const Y_SPEED_RATIO: float = 0.68
const OUTLINE_SHADER: Shader = preload("res://shaders/character_outline_flash.gdshader")
const SOR4_COMPOSITE_SHADER: Shader = preload("res://shaders/sor4_cel_composite.gdshader")
const VFX_HIT_SPARK: PackedScene = preload("res://vfx/hit_spark.tscn")
const VFX_DUST_PUFF: PackedScene = preload("res://vfx/dust_puff.tscn")
const VFX_GROUND_CRACK: PackedScene = preload("res://vfx/ground_crack.tscn")
const VFX_TELEGRAPH_RING: PackedScene = preload("res://vfx/telegraph_ring.tscn")
const VFX_DAMAGE_NUMBER: PackedScene = preload("res://vfx/floating_damage_number.tscn")

@export var team: String = "player"
@export var actor_id: String = "long"
@export var max_hp: int = 120
@export var move_speed: float = 320.0
@export var jump_velocity: float = 640.0
@export var gravity_z: float = DEFAULT_GRAVITY_Z

var current_hp: int = 120
var z_height: float = 0.0
var z_velocity: float = 0.0
var facing: int = 1
var is_dead: bool = false

var lane_min_y: float = 620.0
var lane_max_y: float = 955.0
var stage_min_x: float = 80.0
var stage_max_x: float = 5440.0

var hitstop_timer: float = 0.0
var invuln_timer: float = 0.0
var hitstun_timer: float = 0.0
var knockback_velocity: Vector2 = Vector2.ZERO
var special_meter: float = 0.0
var max_special_meter: float = 100.0
var pipe_uses: int = 0
var current_pose: String = "idle"
var grabbed_by: FighterBase = null

var _flash_timer: float = 0.0
var _telegraph_amount: float = 0.0
var _squash_scale: Vector2 = Vector2.ONE
var _hitstop_jitter_x: float = 0.0
var _base_shadow_scale: Vector2 = Vector2.ONE
var _body_mat: ShaderMaterial
var _composite_mat: ShaderMaterial
var _anim_playback: AnimationNodeStateMachinePlayback

var shadow_node: Node2D
var player_ring: Sprite2D
var visual_pivot: Node2D
var body_sprite: Sprite2D
var character_composite: CanvasGroup
var cutout_rig: CutoutRig
var weapon_socket: Node2D
var hitbox: Hitbox
var hurtbox: Hurtbox
var vfx_socket: Marker2D
var anim_player: AnimationPlayer
var anim_tree: AnimationTree
var expression_ctrl: ExpressionController
var state_machine: StateMachine


func _ready() -> void:
	current_hp = max_hp
	_resolve_rig_nodes()
	if shadow_node != null:
		_base_shadow_scale = shadow_node.scale
	_setup_body_shader()
	_setup_sor4_cutout_composite()
	if hitbox != null:
		hitbox.owner_fighter = self
	if hurtbox != null:
		hurtbox.owner_fighter = self
	_configure_collision_layers()
	_sync_depth_visuals()


func _resolve_rig_nodes() -> void:
	shadow_node = get_node_or_null("GroundShadow") as Node2D
	player_ring = get_node_or_null("PlayerRing") as Sprite2D
	visual_pivot = get_node_or_null("VisualPivot") as Node2D
	body_sprite = get_node_or_null("VisualPivot/BodySprite") as Sprite2D
	weapon_socket = get_node_or_null("VisualPivot/WeaponSocket") as Node2D
	hitbox = get_node_or_null("VisualPivot/HitboxPivot/Hitbox") as Hitbox
	hurtbox = get_node_or_null("VisualPivot/Hurtbox") as Hurtbox
	vfx_socket = get_node_or_null("VisualPivot/VfxSocket") as Marker2D
	anim_player = get_node_or_null("AnimationPlayer") as AnimationPlayer
	anim_tree = get_node_or_null("AnimationTree") as AnimationTree
	expression_ctrl = get_node_or_null("ExpressionController") as ExpressionController
	state_machine = get_node_or_null("StateMachine") as StateMachine


func _setup_body_shader() -> void:
	if body_sprite == null:
		return
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = OUTLINE_SHADER
	mat.resource_local_to_scene = true
	body_sprite.material = mat
	_body_mat = mat


func _setup_sor4_cutout_composite() -> void:
	if visual_pivot == null:
		return
	character_composite = visual_pivot.get_node_or_null("CharacterComposite") as CanvasGroup
	if character_composite == null:
		character_composite = CanvasGroup.new()
		character_composite.name = "CharacterComposite"
		character_composite.fit_margin = 48.0
		character_composite.clear_margin = 48.0
		visual_pivot.add_child(character_composite)
	var cmat: ShaderMaterial = ShaderMaterial.new()
	cmat.shader = SOR4_COMPOSITE_SHADER
	cmat.resource_local_to_scene = true
	character_composite.material = cmat
	_composite_mat = cmat

	cutout_rig = character_composite.get_node_or_null("CutoutRig") as CutoutRig
	if cutout_rig == null:
		cutout_rig = CutoutRig.new()
		cutout_rig.name = "CutoutRig"
		character_composite.add_child(cutout_rig)


func _set_shader_param(param: StringName, val: Variant) -> void:
	if _body_mat != null:
		_body_mat.set_shader_parameter(param, val)
	if _composite_mat != null:
		_composite_mat.set_shader_parameter(param, val)


func load_actor_visuals(next_actor_id: String) -> void:
	actor_id = next_actor_id
	var spec: Dictionary = AnimClipSpec.get_actor_spec(actor_id)
	if spec.is_empty():
		return
	var sheet_path: String = String(spec.get("sheet_path", ""))
	var lib_path: String = String(spec.get("anim_lib_path", ""))
	var cols: int = int(spec.get("columns", 8))
	var rows: int = AnimClipSpec.get_row_count(spec)

	if body_sprite != null and not sheet_path.is_empty() and ResourceLoader.exists(sheet_path):
		body_sprite.texture = load(sheet_path) as Texture2D
		body_sprite.hframes = cols
		body_sprite.vframes = rows
		body_sprite.frame = 0
		var cell_h: float = float((spec.get("cell_size", [320, 320]) as Array)[1])
		body_sprite.position = Vector2(0.0, -(cell_h * 0.42))

	if cutout_rig != null and cutout_rig.setup_actor(actor_id):
		if body_sprite != null:
			body_sprite.visible = false
		if character_composite != null:
			character_composite.visible = true
		cutout_rig.set_clip("idle", 0.5, true)
	elif body_sprite != null:
		body_sprite.visible = true

	if anim_player != null and not lib_path.is_empty() and ResourceLoader.exists(lib_path):
		var lib: AnimationLibrary = load(lib_path) as AnimationLibrary
		if lib != null:
			if anim_player.has_animation_library(&""):
				anim_player.remove_animation_library(&"")
			anim_player.add_animation_library(&"", lib)
			if anim_tree != null and FighterAnimTreeBuilder.configure_tree(anim_tree, anim_player, actor_id):
				_anim_playback = anim_tree.get(&"parameters/playback") as AnimationNodeStateMachinePlayback
			elif anim_player.has_animation(&"idle"):
				anim_player.play(&"idle")


func _configure_collision_layers() -> void:
	collision_layer = 1
	collision_mask = 1
	if team == "player":
		if hurtbox != null:
			hurtbox.collision_layer = 2
			hurtbox.collision_mask = 0
		if hitbox != null:
			hitbox.collision_layer = 0
			hitbox.collision_mask = 8 | 16
	else:
		if hurtbox != null:
			hurtbox.collision_layer = 8
			hurtbox.collision_mask = 0
		if hitbox != null:
			hitbox.collision_layer = 0
			hitbox.collision_mask = 2


func _physics_process(delta: float) -> void:
	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)
	var show_blink: bool = (invuln_timer > 0.0 and current_pose != "special" and not is_dead)
	_set_shader_param(&"invuln_blink", 1.0 if show_blink else 0.0)
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		_set_shader_param(&"flash_amount", 1.0 if _flash_timer > 0.0 else 0.0)
	_squash_scale = _squash_scale.move_toward(Vector2.ONE, delta * 2.4)

	# True hitstop freeze: pause AnimationTree + CutoutRig + apply micro-vibration jitter
	if hitstop_timer > 0.0:
		hitstop_timer = maxf(0.0, hitstop_timer - delta)
		_set_anim_paused(true)
		_hitstop_jitter_x = 3.0 if (int(hitstop_timer * 120.0) % 2 == 0) else -3.0
		_sync_depth_visuals()
		return
	if _hitstop_jitter_x != 0.0 or (anim_tree != null and not anim_tree.active):
		_hitstop_jitter_x = 0.0
		_set_anim_paused(false)

	step_vertical_z(delta)
	if state_machine != null:
		state_machine.step(delta)
	if cutout_rig != null:
		cutout_rig.set_pipe_override(pipe_uses > 0)
		cutout_rig.step_pose(delta, false)
	clamp_to_playfield()
	_sync_depth_visuals()
	if weapon_socket != null:
		weapon_socket.visible = pipe_uses > 0 and (cutout_rig == null or not cutout_rig.has_valid_textures())


func _set_anim_paused(paused_state: bool) -> void:
	if anim_tree != null:
		anim_tree.active = not paused_state
	elif anim_player != null:
		anim_player.speed_scale = 0.0 if paused_state else 1.0


func step_vertical_z(delta: float) -> void:
	if z_height > 0.0 or z_velocity > 0.0:
		z_velocity -= gravity_z * delta
		z_height += z_velocity * delta
		if z_height <= 0.0:
			z_height = 0.0
			z_velocity = 0.0
			trigger_squash(Vector2(1.12, 0.88))
			_anim_spawn_dust()
			AudioManager.play_sfx("land")
			_on_landed()


func _sync_depth_visuals() -> void:
	if visual_pivot != null:
		visual_pivot.position = Vector2(_hitstop_jitter_x, -z_height)
		visual_pivot.scale = Vector2(float(facing) * _squash_scale.x, _squash_scale.y)
	if shadow_node != null:
		shadow_node.position = Vector2.ZERO
		var s: float = clampf(1.0 - (z_height / 360.0), 0.38, 1.0)
		shadow_node.scale = Vector2(s, s) * _base_shadow_scale
		shadow_node.modulate.a = clampf(0.86 - (z_height / 440.0), 0.28, 0.86)
	if player_ring != null:
		player_ring.position = Vector2.ZERO


func clamp_to_playfield() -> void:
	global_position.y = clampf(global_position.y, lane_min_y, lane_max_y)
	global_position.x = clampf(global_position.x, stage_min_x, stage_max_x)


func is_grounded() -> bool:
	return z_height <= 0.001 and z_velocity <= 0.0


func is_invulnerable() -> bool:
	return invuln_timer > 0.0


func is_grabbed() -> bool:
	if grabbed_by == null:
		return false
	if not is_instance_valid(grabbed_by) or grabbed_by.is_dead:
		grabbed_by = null
		return false
	return true


func release_grab() -> void:
	grabbed_by = null


func start_jump(custom_velocity: float = -1.0, play_sfx: bool = true) -> void:
	z_velocity = jump_velocity if custom_velocity < 0.0 else custom_velocity
	z_height = maxf(z_height, 0.1)
	trigger_squash(Vector2(0.88, 1.14))
	_anim_spawn_dust()
	if play_sfx:
		AudioManager.play_sfx("jump")


func apply_ground_velocity(move_vec: Vector2) -> void:
	velocity = move_vec
	move_and_slide()
	clamp_to_playfield()


func play_anim(clip_name: String, force_restart: bool = false, rig_clip_override: String = "") -> void:
	var clip_dur: float = 0.45
	if anim_player != null and anim_player.has_animation(StringName(clip_name)):
		clip_dur = maxf(0.14, anim_player.get_animation(StringName(clip_name)).length)
		if _anim_playback != null and anim_tree != null:
			if force_restart or _anim_playback.get_current_node() != StringName(clip_name):
				_anim_playback.start(StringName(clip_name), true)
		elif force_restart or anim_player.current_animation != clip_name:
			anim_player.play(StringName(clip_name))
	if cutout_rig != null:
		var target_rig_clip: String = rig_clip_override if not rig_clip_override.is_empty() else clip_name
		cutout_rig.set_clip(target_rig_clip, clip_dur, force_restart)


func trigger_flash(duration: float = 0.08) -> void:
	_flash_timer = duration
	_set_shader_param(&"flash_amount", 1.0)


func set_telegraph(amount: float) -> void:
	_telegraph_amount = clampf(amount, 0.0, 1.0)
	_set_shader_param(&"telegraph_amount", _telegraph_amount)


func trigger_squash(pulse: Vector2 = Vector2(1.12, 0.88)) -> void:
	_squash_scale = pulse


func spawn_damage_number(amount: int, is_heavy: bool = false, is_heal: bool = false) -> void:
	if get_parent() == null or amount <= 0:
		return
	var num: FloatingDamageNumber = VFX_DAMAGE_NUMBER.instantiate() as FloatingDamageNumber
	num.global_position = global_position + Vector2(randf_range(-18.0, 18.0), -135.0 - z_height)
	get_parent().add_child(num)
	num.setup(amount, is_heavy, is_heal)


func spawn_floating_text(label_text: String, tint: Color, font_size: int = 34) -> void:
	if get_parent() == null or label_text.is_empty():
		return
	var num: FloatingDamageNumber = VFX_DAMAGE_NUMBER.instantiate() as FloatingDamageNumber
	num.global_position = global_position + Vector2(randf_range(-12.0, 12.0), -165.0 - z_height)
	get_parent().add_child(num)
	num.setup_text(label_text, tint, font_size)


func spawn_hit_spark(world_pos: Vector2, is_heavy: bool = false) -> void:
	if get_parent() == null:
		return
	var spark: HitSparkVfx = VFX_HIT_SPARK.instantiate() as HitSparkVfx
	spark.global_position = world_pos
	get_parent().add_child(spark)
	spark.setup(facing, 1.35 if is_heavy else 0.95)


func spawn_telegraph_ring(lead_sec: float, radius_px: float = 115.0, offset: Vector2 = Vector2.ZERO) -> void:
	if get_parent() == null:
		return
	var ring: TelegraphRingVfx = VFX_TELEGRAPH_RING.instantiate() as TelegraphRingVfx
	ring.global_position = global_position + offset
	get_parent().add_child(ring)
	ring.setup(lead_sec, radius_px)


func _anim_play_sfx(sfx_name: String) -> void:
	AudioManager.play_sfx(sfx_name)


func _anim_spawn_dust() -> void:
	if get_parent() == null:
		return
	var puff: DustPuffVfx = VFX_DUST_PUFF.instantiate() as DustPuffVfx
	puff.global_position = global_position
	get_parent().add_child(puff)
	puff.setup(1.25 if actor_id == "forest_troll" else 0.85)


func _anim_spawn_ground_crack() -> void:
	if get_parent() == null:
		return
	var crack: GroundCrackVfx = VFX_GROUND_CRACK.instantiate() as GroundCrackVfx
	crack.global_position = global_position + Vector2(68.0 * float(facing), 0.0)
	get_parent().add_child(crack)
	crack.setup(1.35 if actor_id == "forest_troll" else 0.95)
	AudioManager.play_sfx("boss_slam")


func calculate_outgoing_damage(attack: AttackData) -> int:
	return attack.damage


func calculate_incoming_damage(raw_damage: int) -> int:
	return maxi(1, raw_damage)


func receive_hit(attacker: FighterBase, attack: AttackData, fallback_source_x: float = NAN) -> void:
	if is_dead or is_invulnerable():
		return
	var valid_attacker: bool = attacker != null and is_instance_valid(attacker)
	var raw_damage: int = attacker.calculate_outgoing_damage(attack) if valid_attacker else attack.damage
	var final_damage: int = calculate_incoming_damage(raw_damage)
	var is_heavy: bool = attack.is_special or attack.causes_knockdown
	current_hp = maxi(0, current_hp - final_damage)
	hitstop_timer = maxf(hitstop_timer, attack.hitstop_sec)
	trigger_flash(0.08)
	trigger_squash(Vector2(1.12, 0.88))
	AudioManager.play_sfx("hit_heavy" if is_heavy else "hit_light")
	spawn_damage_number(final_damage, is_heavy, false)
	spawn_hit_spark(global_position + Vector2(0.0, -90.0 - z_height), is_heavy)

	var source_x: float = attacker.global_position.x if valid_attacker else (global_position.x if is_nan(fallback_source_x) else fallback_source_x)
	var push_dir: float = 1.0 if global_position.x >= source_x else -1.0
	var kb_mult: float = 1.0
	if valid_attacker and attacker is PlayerFighter:
		kb_mult += float((attacker as PlayerFighter).effective_stats.get("knockback_bonus", 0.0))
	knockback_velocity = Vector2(attack.knockback.x * push_dir * kb_mult, attack.knockback.y)
	if attack.launch_z_velocity > 0.0:
		z_velocity = maxf(z_velocity, attack.launch_z_velocity)
		z_height = maxf(z_height, 2.0)

	health_changed.emit(current_hp, max_hp)
	_on_hit_received(attacker if valid_attacker else null, attack, final_damage)


func heal(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	var before: int = current_hp
	current_hp = mini(max_hp, current_hp + amount)
	spawn_damage_number(current_hp - before, false, true)
	health_changed.emit(current_hp, max_hp)


func on_attack_connected(_defender: FighterBase, attack: AttackData) -> void:
	hitstop_timer = maxf(hitstop_timer, attack.hitstop_sec * 0.85)
	if attack.is_special:
		CombatEventBus.screen_shake_requested.emit(8.0, 0.22)
	elif attack.causes_knockdown:
		CombatEventBus.screen_shake_requested.emit(4.0, 0.14)


func _on_hit_received(_attacker: FighterBase, _attack: AttackData, _final_damage: int) -> void:
	pass


func _on_landed() -> void:
	pass
