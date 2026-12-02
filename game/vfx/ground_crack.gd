class_name GroundCrackVfx
extends Node2D
## Bold cel-shaded laterite ground fissure spawned by Phouma Quake Slam & Forest Troll slams.

const LIFE_SEC: float = 2.6
const INK_COLOR: Color = Color(0.118, 0.098, 0.094, 1.0)
const CRACK_EDGE: Color = Color(0.478, 0.263, 0.18, 1.0)

var _elapsed: float = 0.0


func setup(crack_scale: float = 1.0) -> void:
	scale = Vector2(crack_scale, crack_scale)
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= LIFE_SEC:
		queue_free()
		return
	if _elapsed > LIFE_SEC * 0.65:
		modulate.a = clampf(1.0 - ((_elapsed - LIFE_SEC * 0.65) / (LIFE_SEC * 0.35)), 0.0, 1.0)


func _draw() -> void:
	# Ground-plane ellipse perspective (flattened Y)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.38))
	draw_circle(Vector2.ZERO, 52.0, Color(CRACK_EDGE.r, CRACK_EDGE.g, CRACK_EDGE.b, 0.72))
	draw_circle(Vector2.ZERO, 24.0, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, 0.85))
	var rays: Array[Vector2] = [
		Vector2(94.0, 10.0), Vector2(-98.0, -8.0),
		Vector2(66.0, 56.0), Vector2(-72.0, 48.0),
		Vector2(54.0, -52.0), Vector2(-60.0, -48.0),
	]
	for tip: Vector2 in rays:
		var mid: Vector2 = tip * 0.52 + Vector2(tip.y * 0.18, -tip.x * 0.14)
		draw_line(Vector2.ZERO, mid, CRACK_EDGE, 9.0)
		draw_line(mid, tip, CRACK_EDGE, 5.0)
		draw_line(Vector2.ZERO, mid, INK_COLOR, 4.5)
		draw_line(mid, tip, INK_COLOR, 2.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
