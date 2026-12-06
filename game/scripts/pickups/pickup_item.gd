class_name PickupItem
extends Node2D
## Depth-aware stage pickup supporting cel-shaded Egg Roll heals and Metal Pipe weapons.

@export_enum("egg_roll", "pipe") var pickup_type: String = "egg_roll"
@export var heal_amount: int = 55
@export var pipe_uses: int = 6

var _bob_time: float = 0.0
var _collected: bool = false

@onready var item_sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D


func _physics_process(delta: float) -> void:
	if _collected:
		return
	_bob_time += delta
	if item_sprite != null:
		item_sprite.position.y = -24.0 + sin(_bob_time * 4.5) * 4.5
	for node: Node in get_tree().get_nodes_in_group("players"):
		if not (node is PlayerFighter):
			continue
		var player: PlayerFighter = node as PlayerFighter
		if player.is_dead or not player.is_grounded():
			continue
		var dx: float = absf(player.global_position.x - global_position.x)
		var dy: float = absf(player.global_position.y - global_position.y)
		if dx <= 54.0 and dy <= 34.0:
			_collect(player)
			return


func _collect(player: PlayerFighter) -> void:
	_collected = true
	AudioManager.play_sfx("pickup")
	if pickup_type == "egg_roll":
		player.eat_egg_roll(heal_amount)
	else:
		player.pickup_pipe(pipe_uses)
	queue_free()
