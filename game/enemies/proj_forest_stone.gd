class_name ForestStoneProjectile
extends Node2D
## Depth-aware glowing forest nut/stone projectile fired by Highland Sling Imp.

const SPEED: float = 520.0
const MAX_LIFE_SEC: float = 2.4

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

	for node: Node in get_tree().get_nodes_in_group("players"):
		if not (node is PlayerFighter):
			continue
		var player: PlayerFighter = node as PlayerFighter
		if player.is_dead or player.is_invulnerable():
			continue
		var dx: float = absf(player.global_position.x - global_position.x)
		var dy: float = absf(player.global_position.y - lane_y)
		if dx <= 38.0 and dy <= 28.0 and player.z_height <= 100.0:
			if shooter != null and is_instance_valid(shooter) and attack_data != null:
				player.receive_hit(shooter, attack_data)
			queue_free()
			return
