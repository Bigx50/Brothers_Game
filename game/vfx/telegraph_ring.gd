class_name TelegraphRingVfx
extends Node2D
## Expanding red ground warning ring (#FF4D4D) displayed >= 0.30s before heavy enemy/boss hits.

const RING_COLOR: Color = Color(1.0, 0.302, 0.302, 1.0)
const INK_COLOR: Color = Color(0.118, 0.098, 0.094, 0.9)

var duration_sec: float = 0.38
var target_radius: float = 115.0
var _elapsed: float = 0.0


func setup(lead_time_sec: float = 0.38, radius_px: float = 115.0) -> void:
	duration_sec = maxf(0.30, lead_time_sec)
	target_radius = radius_px
	_elapsed = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= duration_sec:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_elapsed / maxf(0.01, duration_sec), 0.0, 1.0)
	var cur_r: float = lerpf(target_radius * 0.32, target_radius, t)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, cur_r, Color(RING_COLOR.r, RING_COLOR.g, RING_COLOR.b, 0.16 + t * 0.22))
	draw_arc(Vector2.ZERO, target_radius, 0.0, TAU, 36, INK_COLOR, 7.0)
	draw_arc(Vector2.ZERO, target_radius, 0.0, TAU, 36, Color(RING_COLOR.r, RING_COLOR.g, RING_COLOR.b, 0.85), 4.0)
	draw_arc(Vector2.ZERO, cur_r, 0.0, TAU, 32, Color(1.0, 0.85, 0.85, 0.95), 3.5)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
