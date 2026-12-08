class_name ForestStoneProjectile
extends Node2D
## Depth-aware glowing forest nut/stone projectile fired by Highland Sling Imp (jumpable via z_height >= 58).

const SPEED: float = 520.0
const MAX_LIFE_SEC: float = 2.4

@export var jump_clear_z: float = 58.0

var direction: int = 1
var lane_y: float = 750.0
var shooter: FighterBase
var attack_data: AttackData
var _elapsed: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D


func setup(owner_enemy: FighterBase, dir: int, atk: AttackData) -> void:
	shooter = owner_enemy
	direction = dir
	attack_data = atk
	lane_y = owner_enemy.global_position.y
	global_position = owner_enemy.global_position + Vector2(36.0 * float(dir), 0.0)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= MAX_LIFE_SEC:
		queue_free()
		return
	global_position.x += SPEED * float(direction) * delta
	if sprite != null:
		sprite.rotation += delta * 12.0 * float(direction)

	var lane_tol: float = attack_data.lane_tolerance if attack_data != null else 28.0
	for node: Node in get_tree().get_nodes_in_group("players"):
		if not (node is PlayerFighter):
			continue
		var player: PlayerFighter = node as PlayerFighter
		if player.is_dead or player.is_invulnerable():
			continue
		var dx: float = absf(player.global_position.x - global_position.x)
		var dy: float = absf(player.global_position.y - lane_y)
		if dx <= 38.0 and dy <= lane_tol and player.z_height < jump_clear_z:
			if attack_data != null:
				var valid_shooter: FighterBase = shooter if (shooter != null and is_instance_valid(shooter)) else null
				player.receive_hit(valid_shooter, attack_data, global_position.x)
			queue_free()
			return
