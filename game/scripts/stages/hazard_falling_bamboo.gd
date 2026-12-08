class_name HazardFallingBamboo
extends Node2D
## Animated Stage 1 environmental hazard: creaking bamboo snare with 0.65s telegraph -> slam knockdown.

const VFX_TELEGRAPH: PackedScene = preload("res://vfx/telegraph_ring.tscn")
const VFX_DUST: PackedScene = preload("res://vfx/dust_puff.tscn")
const VFX_CRACK: PackedScene = preload("res://vfx/ground_crack.tscn")

@export var cycle_cooldown_sec: float = 4.2
@export var telegraph_lead_sec: float = 0.65
@export var lane_tolerance: float = 34.0
@export var hit_half_width: float = 95.0
@export var hazard_damage: int = 16

var _state: String = "idle"
var _timer: float = 2.0
var _slam_angle: float = -1.45
var _hazard_attack: AttackData

@onready var stalk_pivot: Node2D = $StalkPivot


func _ready() -> void:
	add_to_group("stage_hazards")
	_timer = cycle_cooldown_sec * 0.5
	_hazard_attack = AttackData.new()
	_hazard_attack.attack_id = "hazard_falling_bamboo"
	_hazard_attack.damage = hazard_damage
	_hazard_attack.knockback = Vector2(210.0, 0.0)
	_hazard_attack.launch_z_velocity = 240.0
	_hazard_attack.hitstun_sec = 0.34
	_hazard_attack.hitstop_sec = 0.05
	_hazard_attack.causes_knockdown = true
	_update_visual()


func _physics_process(delta: float) -> void:
	_timer -= delta
	match _state:
		"idle":
			if _timer <= 0.0 and _any_fighter_nearby():
				_enter_telegraph()
		"telegraph":
			_slam_angle = -1.45 + sin(_timer * 32.0) * 0.09
			_update_visual()
			if _timer <= 0.0:
				_execute_slam()
		"down":
			if _timer <= 0.0:
				_state = "reset"
				_timer = 0.65
		"reset":
			var t: float = clampf(1.0 - (_timer / 0.65), 0.0, 1.0)
			_slam_angle = lerpf(0.0, -1.45, t)
			_update_visual()
			if _timer <= 0.0:
				_state = "idle"
				_timer = cycle_cooldown_sec


func _any_fighter_nearby() -> bool:
	for group_name: String in ["players", "enemies"]:
		for node: Node in get_tree().get_nodes_in_group(group_name):
			if node is FighterBase:
				var f: FighterBase = node as FighterBase
				if not f.is_dead and absf(f.global_position.x - global_position.x) <= 420.0:
					return true
	return false


func _enter_telegraph() -> void:
	_state = "telegraph"
	_timer = telegraph_lead_sec
	if get_parent() != null:
		var ring: TelegraphRingVfx = VFX_TELEGRAPH.instantiate() as TelegraphRingVfx
		ring.global_position = global_position + Vector2(90.0, 0.0)
		get_parent().add_child(ring)
		ring.setup(telegraph_lead_sec, hit_half_width)


func _execute_slam() -> void:
	_state = "down"
	_timer = 0.85
	_slam_angle = 0.0
	_update_visual()
	AudioManager.play_sfx("boss_slam")
	CombatEventBus.screen_shake_requested.emit(6.0, 0.16)
	if get_parent() != null:
		var impact_pos: Vector2 = global_position + Vector2(90.0, 0.0)
		var puff: DustPuffVfx = VFX_DUST.instantiate() as DustPuffVfx
		puff.global_position = impact_pos
		get_parent().add_child(puff)
		puff.setup(1.1)
		var crack: GroundCrackVfx = VFX_CRACK.instantiate() as GroundCrackVfx
		crack.global_position = impact_pos
		get_parent().add_child(crack)
		crack.setup(0.85)
	_apply_hazard_hits()


func _apply_hazard_hits() -> void:
	if _hazard_attack == null:
		return
	var impact_x: float = global_position.x + 90.0
	for group_name: String in ["players", "enemies"]:
		for node: Node in get_tree().get_nodes_in_group(group_name):
			if not (node is FighterBase):
				continue
			var f: FighterBase = node as FighterBase
			if f.is_dead or f.is_invulnerable():
				continue
			if absf(f.global_position.x - impact_x) <= hit_half_width and absf(f.global_position.y - global_position.y) <= lane_tolerance and f.z_height <= 115.0:
				f.receive_hit(null, _hazard_attack, impact_x)


func _update_visual() -> void:
	if stalk_pivot != null:
		stalk_pivot.rotation = _slam_angle
