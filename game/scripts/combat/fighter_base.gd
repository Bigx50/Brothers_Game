class_name FighterBase
extends CharacterBody2D
## 2.5D belt-scroller fighter base class with z_height jumping/juggling and depth-aware combat.

signal health_changed(current_hp: int, max_hp: int)
signal defeated(fighter: FighterBase)

const DEFAULT_GRAVITY_Z: float = 1750.0
const Y_SPEED_RATIO: float = 0.68

@export var team: String = "player"
@export var max_hp: int = 120
@export var move_speed: float = 320.0
@export var jump_velocity: float = 640.0
@export var gravity_z: float = DEFAULT_GRAVITY_Z

var current_hp: int = 120
var z_height: float = 0.0
var z_velocity: float = 0.0
var facing: int = 1
var is_dead: bool = false

var lane_min_y: float = 600.0
var lane_max_y: float = 960.0
var stage_min_x: float = 80.0
var stage_max_x: float = 4200.0

var hitstop_timer: float = 0.0
var invuln_timer: float = 0.0
var hitstun_timer: float = 0.0
var knockback_velocity: Vector2 = Vector2.ZERO
var special_meter: float = 0.0
var max_special_meter: float = 100.0
var pipe_uses: int = 0
var current_pose: String = "idle"

@onready var shadow_node: Node2D = $Shadow
@onready var visual_pivot: Node2D = $VisualPivot
@onready var visual: CartoonFighterVisual = $VisualPivot/Visual
@onready var hitbox: Hitbox = $Hitbox
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var state_machine: StateMachine = $StateMachine


func _ready() -> void:
	current_hp = max_hp
	if hitbox != null:
		hitbox.owner_fighter = self
	if hurtbox != null:
		hurtbox.owner_fighter = self
	_configure_collision_layers()
	_sync_depth_visuals()


func _configure_collision_layers() -> void:
	collision_layer = 0
	collision_mask = 0
	if team == "player":
		if hurtbox != null:
			hurtbox.collision_layer = 2
			hurtbox.collision_mask = 0
		if hitbox != null:
			hitbox.collision_layer = 0
			hitbox.collision_mask = 8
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
	if hitstop_timer > 0.0:
		hitstop_timer = maxf(0.0, hitstop_timer - delta)
		_sync_depth_visuals()
		return

	step_vertical_z(delta)
	if state_machine != null:
		state_machine.step(delta)
	clamp_to_playfield()
	_sync_depth_visuals()
	if visual != null:
		visual.update_visual(delta, facing, current_pose, pipe_uses > 0)


func step_vertical_z(delta: float) -> void:
	if z_height > 0.0 or z_velocity > 0.0:
		z_velocity -= gravity_z * delta
		z_height += z_velocity * delta
		if z_height <= 0.0:
			z_height = 0.0
			z_velocity = 0.0
			_on_landed()


func _sync_depth_visuals() -> void:
	if visual_pivot != null:
		visual_pivot.position.y = -z_height
	if shadow_node != null:
		shadow_node.position.y = 0.0
		var scale_factor: float = clampf(1.0 - (z_height / 380.0), 0.42, 1.0)
		shadow_node.scale = Vector2(scale_factor, scale_factor)


func clamp_to_playfield() -> void:
	global_position.y = clampf(global_position.y, lane_min_y, lane_max_y)
	global_position.x = clampf(global_position.x, stage_min_x, stage_max_x)


func is_grounded() -> bool:
	return z_height <= 0.001 and z_velocity <= 0.0


func is_invulnerable() -> bool:
	return invuln_timer > 0.0


func start_jump(custom_velocity: float = -1.0) -> void:
	z_velocity = jump_velocity if custom_velocity < 0.0 else custom_velocity
	z_height = maxf(z_height, 0.1)


func apply_ground_velocity(move_vec: Vector2) -> void:
	velocity = move_vec
	move_and_slide()
	clamp_to_playfield()


func calculate_outgoing_damage(attack: AttackData) -> int:
	return attack.damage


func calculate_incoming_damage(raw_damage: int) -> int:
	return maxi(1, raw_damage)


func receive_hit(attacker: FighterBase, attack: AttackData) -> void:
	if is_dead or is_invulnerable():
		return
	var raw_damage: int = attacker.calculate_outgoing_damage(attack)
	var final_damage: int = calculate_incoming_damage(raw_damage)
	current_hp = maxi(0, current_hp - final_damage)
	hitstop_timer = maxf(hitstop_timer, attack.hitstop_sec)
	if visual != null:
		visual.trigger_flash(0.12)

	var push_dir: float = 1.0 if global_position.x >= attacker.global_position.x else -1.0
	knockback_velocity = Vector2(attack.knockback.x * push_dir, attack.knockback.y)
	if attack.launch_z_velocity > 0.0:
		z_velocity = maxf(z_velocity, attack.launch_z_velocity)
		z_height = maxf(z_height, 2.0)

	health_changed.emit(current_hp, max_hp)
	_on_hit_received(attacker, attack, final_damage)


func heal(amount: int) -> void:
	if is_dead or amount <= 0:
		return
	current_hp = mini(max_hp, current_hp + amount)
	health_changed.emit(current_hp, max_hp)


func on_attack_connected(_defender: FighterBase, attack: AttackData) -> void:
	hitstop_timer = maxf(hitstop_timer, attack.hitstop_sec * 0.85)


func _on_hit_received(_attacker: FighterBase, _attack: AttackData, _final_damage: int) -> void:
	pass


func _on_landed() -> void:
	pass
