class_name Hitbox
extends Area2D
## Depth-aware Hitbox enforcing |Δy| <= lane_tolerance AND overlapping z_height ranges.

signal hit_landed(defender: FighterBase, attack: AttackData)

var owner_fighter: FighterBase
var current_attack: AttackData
var active: bool = false
var _hit_instance_ids: Dictionary = {}

@onready var _shape_node: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	process_priority = 10
	monitoring = false
	monitorable = false
	area_entered.connect(_on_area_entered)


func _physics_process(_delta: float) -> void:
	if active and _shape_node != null and _shape_node.disabled:
		_shape_node.disabled = false
		_check_current_overlaps()


func _process(_delta: float) -> void:
	if active and _shape_node != null and _shape_node.disabled:
		_shape_node.disabled = false


func activate(attack: AttackData, _facing: int, reach_mult: float = 1.0) -> void:
	current_attack = attack
	_hit_instance_ids.clear()
	active = true
	if _shape_node != null:
		var rect: RectangleShape2D = _shape_node.shape as RectangleShape2D
		if rect == null:
			rect = RectangleShape2D.new()
			_shape_node.shape = rect
		rect.size = Vector2(attack.hitbox_size.x * reach_mult, attack.hitbox_size.y)
		# VisualPivot already flips scale.x = facing, so keep local offset positive-right
		_shape_node.position = Vector2(attack.hitbox_offset.x * reach_mult, attack.hitbox_offset.y)
		_shape_node.disabled = false
	monitoring = true
	_check_current_overlaps()


func deactivate() -> void:
	active = false
	current_attack = null
	_hit_instance_ids.clear()
	set_deferred(&"monitoring", false)
	if _shape_node != null:
		_shape_node.set_deferred(&"disabled", true)


func can_hit_hurtbox(target_hurtbox: Hurtbox) -> bool:
	if not active or current_attack == null or owner_fighter == null or target_hurtbox == null:
		return false
	var defender: FighterBase = target_hurtbox.owner_fighter
	if defender == null or defender == owner_fighter:
		return false
	if defender.team == owner_fighter.team:
		return false
	if defender.is_dead or defender.is_invulnerable():
		return false
	if _hit_instance_ids.has(defender.get_instance_id()):
		return false

	# Rule 2A: Y-lane depth tolerance check (default 28px)
	var dy: float = absf(owner_fighter.global_position.y - defender.global_position.y)
	if dy > current_attack.lane_tolerance:
		return false

	# Rule 2B: Vertical z_height interval overlap check
	var atk_z_min: float = owner_fighter.z_height + current_attack.z_min
	var atk_z_max: float = owner_fighter.z_height + current_attack.z_max
	var def_z_min: float = target_hurtbox.get_world_z_min()
	var def_z_max: float = target_hurtbox.get_world_z_max()
	return atk_z_min <= def_z_max and def_z_min <= atk_z_max


func try_hit_hurtbox(target_hurtbox: Hurtbox) -> bool:
	if not can_hit_hurtbox(target_hurtbox):
		return false
	var defender: FighterBase = target_hurtbox.owner_fighter
	_hit_instance_ids[defender.get_instance_id()] = true
	defender.receive_hit(owner_fighter, current_attack)
	owner_fighter.on_attack_connected(defender, current_attack)
	hit_landed.emit(defender, current_attack)
	return true


func _try_hit_prop(area: Area2D) -> bool:
	if not active or current_attack == null or owner_fighter == null or owner_fighter.team != "player":
		return false
	if owner_fighter.z_height > 48.0:
		return false
	var prop: Node = area.get_parent()
	if prop == null or not (prop is Node2D) or not prop.has_method("receive_prop_hit"):
		return false
	if _hit_instance_ids.has(prop.get_instance_id()):
		return false
	var prop_2d: Node2D = prop as Node2D
	if absf(owner_fighter.global_position.y - prop_2d.global_position.y) > current_attack.lane_tolerance + 10.0:
		return false
	_hit_instance_ids[prop.get_instance_id()] = true
	prop.call("receive_prop_hit", owner_fighter, current_attack)
	owner_fighter.spawn_hit_spark(prop_2d.global_position + Vector2(0.0, -48.0), false)
	return true


func _check_current_overlaps() -> void:
	for area: Area2D in get_overlapping_areas():
		if area is Hurtbox:
			try_hit_hurtbox(area as Hurtbox)
		else:
			_try_hit_prop(area)


func _on_area_entered(area: Area2D) -> void:
	if area is Hurtbox:
		try_hit_hurtbox(area as Hurtbox)
	else:
		_try_hit_prop(area)
