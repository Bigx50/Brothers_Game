class_name DustPuffVfx
extends Node2D
## Bold 12 FPS cartoon dust cloud VFX for footfalls, landings, skids, and slams.

const STEP_SEC: float = 1.0 / 12.0
const TOTAL_FRAMES: int = 5
const INK_COLOR: Color = Color(0.118, 0.098, 0.094, 1.0)
const DUST_LIGHT: Color = Color(0.92, 0.78, 0.62, 1.0)
const DUST_SHADE: Color = Color(0.72, 0.435, 0.294, 1.0)

var _elapsed: float = 0.0
var _frame: int = 0


func setup(puff_scale: float = 1.0) -> void:
	scale = Vector2(puff_scale, puff_scale)
	queue_redraw()


func _process(delta: float) -> void:
	_elapsed += delta
	var next_frame: int = int(floor(_elapsed / STEP_SEC))
	if next_frame >= TOTAL_FRAMES:
		queue_free()
		return
	if next_frame != _frame:
		_frame = next_frame
		queue_redraw()


func _draw() -> void:
	var spread: float = 10.0 + float(_frame) * 11.0
	var lift: float = -4.0 - float(_frame) * 6.0
	var rad: float = maxf(6.0, 20.0 - float(_frame) * 2.5)
	var alpha: float = clampf(1.0 - float(_frame) * 0.2, 0.15, 0.92)
	var offsets: Array[Vector2] = [
		Vector2(-spread, lift),
		Vector2(spread, lift),
		Vector2(0.0, lift - 6.0),
	]
	for pos: Vector2 in offsets:
		draw_circle(pos, rad + 3.0, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, alpha * 0.85))
		draw_circle(pos, rad, Color(DUST_SHADE.r, DUST_SHADE.g, DUST_SHADE.b, alpha))
		draw_circle(pos + Vector2(-2.0, -3.0), rad * 0.72, Color(DUST_LIGHT.r, DUST_LIGHT.g, DUST_LIGHT.b, alpha))
