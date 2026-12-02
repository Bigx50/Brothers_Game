class_name PickupItem
extends Node2D
## Depth-aware stage pickup supporting Egg Roll (HP heal) and Steel Pipe (reach boost).

@export_enum("egg_roll", "pipe") var pickup_type: String = "egg_roll"
@export var heal_amount: int = 55
@export var pipe_uses: int = 6

var _bob_time: float = 0.0
var _collected: bool = false


func _physics_process(delta: float) -> void:
	if _collected:
		return
	_bob_time += delta
	queue_redraw()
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
	if pickup_type == "egg_roll":
		player.eat_egg_roll(heal_amount)
	else:
		player.pickup_pipe(pipe_uses)
	queue_free()


func _draw() -> void:
	var bob: float = sin(_bob_time * 4.5) * 4.0
	# Grounded shadow
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, 22.0, Color(0.05, 0.06, 0.05, 0.35))
	draw_set_transform(Vector2(0.0, -14.0 + bob), 0.0, Vector2.ONE)

	if pickup_type == "egg_roll":
		# Warm golden crispy egg roll on a small leaf plate
		draw_circle(Vector2.ZERO, 22.0, Color(0.98, 0.92, 0.55, 0.25))
		draw_rect(Rect2(-20.0, -9.0, 40.0, 18.0), Color(0.18, 0.1, 0.04, 1.0), true)
		draw_rect(Rect2(-18.0, -7.0, 36.0, 14.0), Color(0.86, 0.56, 0.18, 1.0), true)
		draw_rect(Rect2(-13.0, -4.0, 26.0, 4.0), Color(0.98, 0.78, 0.36, 1.0), true)
	else:
		# Metallic cartoon steel pipe
		draw_circle(Vector2.ZERO, 24.0, Color(0.55, 0.85, 1.0, 0.22))
		draw_line(Vector2(-26.0, 6.0), Vector2(26.0, -8.0), Color(0.1, 0.12, 0.16, 1.0), 12.0)
		draw_line(Vector2(-26.0, 6.0), Vector2(26.0, -8.0), Color(0.75, 0.82, 0.88, 1.0), 7.0)
		draw_line(Vector2(-20.0, 3.0), Vector2(20.0, -7.0), Color(0.95, 0.98, 1.0, 1.0), 2.5)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
