class_name HitSparkVfx
extends Node2D
## Bold 12 FPS comic starburst impact VFX (#FFF4B8 core, #FF8C24 spikes, #1E1918 ink).

const STEP_SEC: float = 1.0 / 12.0
const TOTAL_FRAMES: int = 4
const INK_COLOR: Color = Color(0.118, 0.098, 0.094, 1.0)
const OUTER_COLOR: Color = Color(1.0, 0.549, 0.141, 1.0)
const CORE_COLOR: Color = Color(1.0, 0.957, 0.722, 1.0)

var _elapsed: float = 0.0
var _frame: int = 0
var _dir: float = 1.0


func setup(direction: int = 1, burst_scale: float = 1.0) -> void:
	_dir = float(direction)
	scale = Vector2(burst_scale, burst_scale)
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
	var radius: float = 28.0 + float(_frame) * 14.0
	var inner: float = radius * (0.46 if _frame < 2 else 0.62)
	var alpha: float = 1.0 - float(_frame) * 0.22
	var pts: PackedVector2Array = PackedVector2Array()
	var spikes: int = 8
	for i: int in range(spikes * 2):
		var ang: float = (TAU * float(i)) / float(spikes * 2) + 0.18 * _dir
		var r: float = radius if (i % 2 == 0) else inner
		if i % 4 == 0:
			r *= 1.24
		pts.append(Vector2(cos(ang) * r, sin(ang) * r))

	var ink_pts: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		ink_pts.append(p * 1.12)
	draw_colored_polygon(ink_pts, Color(INK_COLOR.r, INK_COLOR.g, INK_COLOR.b, alpha))
	draw_colored_polygon(pts, Color(OUTER_COLOR.r, OUTER_COLOR.g, OUTER_COLOR.b, alpha))
	if _frame < 3:
		draw_circle(Vector2.ZERO, inner * 0.75, Color(CORE_COLOR.r, CORE_COLOR.g, CORE_COLOR.b, alpha))
