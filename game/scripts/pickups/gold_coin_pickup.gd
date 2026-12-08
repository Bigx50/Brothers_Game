class_name GoldCoinPickup
extends Node2D
## Bouncy 2.5D Gold Coin pickup with stage X/Y clamping, z_height check, and magnetic pull.

@export var gold_value: int = 10

var z_height: float = 28.0
var z_velocity: float = 260.0
var scatter_vel: Vector2 = Vector2.ZERO
var min_x: float = 80.0
var max_x: float = 5360.0
var _collected: bool = false
var _spin_t: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var shadow: Sprite2D = $GroundShadow


func setup(amount: int, launch_dir: Vector2 = Vector2.ZERO, next_min_x: float = 80.0, next_max_x: float = 5360.0) -> void:
	gold_value = maxi(1, amount)
	min_x = next_min_x
	max_x = next_max_x
	scatter_vel = launch_dir if launch_dir != Vector2.ZERO else Vector2(randf_range(-110.0, 110.0), randf_range(-42.0, 42.0))
	z_velocity = randf_range(240.0, 340.0)
	global_position.x = clampf(global_position.x, min_x, max_x)
	global_position.y = clampf(global_position.y, 620.0, 955.0)


func _physics_process(delta: float) -> void:
	if _collected:
		return
	_spin_t += delta
	if z_height > 0.0 or z_velocity > 0.0:
		z_velocity -= 1150.0 * delta
		z_height += z_velocity * delta
		global_position += scatter_vel * delta
		global_position.x = clampf(global_position.x, min_x, max_x)
		global_position.y = clampf(global_position.y, 620.0, 955.0)
		if z_height <= 0.0:
			z_height = 0.0
			if absf(z_velocity) > 120.0:
				z_velocity = absf(z_velocity) * 0.42
				scatter_vel *= 0.45
			else:
				z_velocity = 0.0
				scatter_vel = Vector2.ZERO

	if sprite != null:
		sprite.position.y = -24.0 - z_height + sin(_spin_t * 6.0) * 3.0
		sprite.scale.x = 0.72 + absf(cos(_spin_t * 5.2)) * 0.28
	if shadow != null:
		shadow.position = Vector2.ZERO
		var s: float = clampf(1.0 - z_height / 240.0, 0.4, 1.0)
		shadow.scale = Vector2(0.32 * s, 0.32 * s)

	_check_magnet_and_collect(delta)


func _check_magnet_and_collect(delta: float) -> void:
	if get_tree() == null:
		return
	for node: Node in get_tree().get_nodes_in_group("players"):
		if not (node is PlayerFighter):
			continue
		var p: PlayerFighter = node as PlayerFighter
		if p.is_dead:
			continue
		var eff: Dictionary = ProgressionManager.get_effective_stats(p.character_id)
		var magnet_r: float = float(eff.get("magnet_radius", 68.0))
		var dist: float = global_position.distance_to(p.global_position)
		if dist <= magnet_r + 80.0 and z_height < 48.0:
			var pull: Vector2 = (p.global_position - global_position).normalized()
			global_position += pull * 420.0 * delta
			global_position.x = clampf(global_position.x, min_x, max_x)
			global_position.y = clampf(global_position.y, 620.0, 955.0)
		if dist <= 52.0 and z_height < 48.0 and p.z_height < 56.0:
			collect_for(p)
			return


func collect_for(player: PlayerFighter) -> void:
	if _collected or player == null:
		return
	_collected = true
	var gained: int = ProgressionManager.add_gold(player.character_id, gold_value, true)
	AudioManager.play_sfx("coin_pickup", 0.08)
	player.spawn_floating_text(GameManager.format_line("ui_gold_gain_01", {"n": gained}), Color(1.0, 0.88, 0.24, 1.0))
	player.refresh_hud_only()
	queue_free()
