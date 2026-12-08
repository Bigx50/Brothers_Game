class_name HazardRollingLog
extends Node2D
## Animated Stage 1 Creek Bridge rolling mossy log hazard (28px Y-lane, jumpable via z_height >= 58).

const VFX_DUST: PackedScene = preload("res://vfx/dust_puff.tscn")

@export var min_x: float = 2780.0
@export var max_x: float = 4140.0
@export var roll_speed: float = 290.0
@export var lane_tolerance: float = 28.0
@export var jump_clear_z: float = 58.0
@export var hazard_damage: int = 14

var direction: int = -1
var _hit_cooldowns: Dictionary = {}
var _dust_timer: float = 0.0
var _hazard_attack: AttackData

@onready var log_sprite: Sprite2D = $LogSprite


func _ready() -> void:
	add_to_group("stage_hazards")
	_hazard_attack = AttackData.new()
	_hazard_attack.attack_id = "hazard_rolling_log"
	_hazard_attack.damage = hazard_damage
	_hazard_attack.knockback = Vector2(240.0, 0.0)
	_hazard_attack.launch_z_velocity = 220.0
	_hazard_attack.hitstun_sec = 0.3
	_hazard_attack.hitstop_sec = 0.045
	_hazard_attack.causes_knockdown = true


func _physics_process(delta: float) -> void:
	global_position.x += roll_speed * float(direction) * delta
	if global_position.x <= min_x:
		global_position.x = min_x
		direction = 1
	elif global_position.x >= max_x:
		global_position.x = max_x
		direction = -1

	if log_sprite != null:
		log_sprite.rotation += float(direction) * delta * 5.2

	_dust_timer -= delta
	if _dust_timer <= 0.0 and get_parent() != null:
		_dust_timer = 0.35
		var puff: DustPuffVfx = VFX_DUST.instantiate() as DustPuffVfx
		puff.global_position = global_position + Vector2(-22.0 * float(direction), 0.0)
		get_parent().add_child(puff)
		puff.setup(0.65)

	_tick_cooldowns(delta)
	_check_fighter_collisions()


func can_hit_fighter(fighter: FighterBase) -> bool:
	if fighter == null or fighter.is_dead or fighter.is_invulnerable():
		return false
	if _hit_cooldowns.has(fighter.get_instance_id()):
		return false
	var dx: float = absf(fighter.global_position.x - global_position.x)
	var dy: float = absf(fighter.global_position.y - global_position.y)
	return dx <= 52.0 and dy <= lane_tolerance and fighter.z_height < jump_clear_z


func _check_fighter_collisions() -> void:
	if _hazard_attack == null:
		return
	for group_name: String in ["players", "enemies"]:
		for node: Node in get_tree().get_nodes_in_group(group_name):
			if not (node is FighterBase):
				continue
			var f: FighterBase = node as FighterBase
			if can_hit_fighter(f):
				_hit_cooldowns[f.get_instance_id()] = 0.85
				f.receive_hit(null, _hazard_attack, global_position.x)


func _tick_cooldowns(delta: float) -> void:
	var expired: Array[int] = []
	for key: Variant in _hit_cooldowns.keys():
		var rem: float = float(_hit_cooldowns[key]) - delta
		if rem <= 0.0:
			expired.append(int(key))
		else:
			_hit_cooldowns[key] = rem
	for id: int in expired:
		_hit_cooldowns.erase(id)
