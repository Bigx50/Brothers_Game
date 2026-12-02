class_name CartoonFighterVisual
extends Node2D
## Layered cartoon placeholder silhouette matching each brother & Stage 1 enemy design.

var style_id: String = "long"
var primary_color: Color = Color(0.95, 0.72, 0.08, 1.0)
var accent_color: Color = Color(0.11, 0.12, 0.14, 1.0)
var secondary_color: Color = Color(0.15, 0.25, 0.45, 1.0)
var facing: int = 1
var anim_pose: String = "idle"
var anim_time: float = 0.0
var flash_timer: float = 0.0
var telegraph_ratio: float = 0.0
var has_pipe: bool = false

const SKIN_COLOR: Color = Color(0.92, 0.67, 0.45, 1.0)
const OUTLINE_COLOR: Color = Color(0.1, 0.08, 0.08, 1.0)


func update_visual(delta: float, next_facing: int, next_pose: String, pipe_active: bool) -> void:
	facing = next_facing
	anim_pose = next_pose
	has_pipe = pipe_active
	anim_time += delta
	if flash_timer > 0.0:
		flash_timer = maxf(0.0, flash_timer - delta)
	queue_redraw()


func trigger_flash(duration: float = 0.11) -> void:
	flash_timer = duration
	queue_redraw()


func _draw() -> void:
	var dir: float = float(facing)
	var bob: float = sin(anim_time * 9.0) * 3.0 if anim_pose == "move" else sin(anim_time * 3.5) * 1.5
	var body_w: float = 54.0 if style_id == "phouma" else (64.0 if style_id == "forest_troll" else 42.0)
	var body_h: float = 52.0 if style_id != "forest_troll" else 64.0
	var fill_main: Color = Color.WHITE if flash_timer > 0.0 else primary_color
	var fill_skin: Color = Color.WHITE if flash_timer > 0.0 else (Color(0.38, 0.58, 0.28, 1.0) if style_id == "forest_troll" else SKIN_COLOR)

	if telegraph_ratio > 0.0:
		var warn_col: Color = Color(1.0, 0.25, 0.18, 0.35 + telegraph_ratio * 0.45)
		draw_circle(Vector2(0.0, -56.0), 46.0 + telegraph_ratio * 14.0, warn_col)

	if anim_pose == "knockdown":
		draw_set_transform(Vector2(0.0, -24.0), -1.45 * dir, Vector2.ONE)
	else:
		draw_set_transform(Vector2(0.0, bob), 0.0, Vector2.ONE)

	# Legs / Sneakers
	var stride: float = sin(anim_time * 13.0) * 10.0 if anim_pose == "move" else 0.0
	_draw_outlined_rect(Rect2(-16.0 - stride * 0.5, -34.0, 14.0, 26.0), secondary_color)
	_draw_outlined_rect(Rect2(2.0 + stride * 0.5, -34.0, 14.0, 26.0), secondary_color)
	_draw_outlined_rect(Rect2(-18.0 - stride * 0.5, -10.0, 18.0, 10.0), fill_main)
	_draw_outlined_rect(Rect2(0.0 + stride * 0.5, -10.0, 18.0, 10.0), fill_main)

	# Torso
	_draw_outlined_rect(Rect2(-body_w * 0.5, -34.0 - body_h, body_w, body_h), fill_main)
	if style_id == "long":
		draw_circle(Vector2(10.0 * dir, -66.0), 6.0, accent_color)
		draw_circle(Vector2(10.0 * dir, -66.0), 3.0, primary_color)
	elif style_id == "pachai":
		_draw_outlined_rect(Rect2(-22.0, -86.0, 44.0, 11.0), Color(0.14, 0.58, 0.24, 1.0))
	elif style_id == "anong":
		draw_arc(Vector2(2.0 * dir, -72.0), 10.0, 0.2, PI - 0.2, 12, Color(0.95, 0.78, 0.2, 1.0), 3.0)
	elif style_id == "phouma":
		_draw_outlined_rect(Rect2(-15.0, -82.0, 30.0, 46.0), secondary_color)

	# Head
	var head_y: float = -34.0 - body_h - 20.0
	var head_r: float = 22.0 if style_id != "forest_troll" else 26.0
	draw_circle(Vector2(0.0, head_y), head_r + 2.5, OUTLINE_COLOR)
	draw_circle(Vector2(0.0, head_y), head_r, fill_skin)

	# Directional Eyes
	var eye_x: float = 7.0 * dir
	draw_circle(Vector2(eye_x - 4.0 * dir, head_y - 2.0), 3.0, OUTLINE_COLOR)
	draw_circle(Vector2(eye_x + 5.0 * dir, head_y - 2.0), 3.0, OUTLINE_COLOR)

	# Signature Headgear / Glasses
	_draw_headgear(head_y, head_r, dir)

	# Striking / Guarding Fist + Directional Indicator
	var punch_ext: float = 34.0 if (anim_pose == "attack" or anim_pose == "special") else 16.0
	var fist_pos: Vector2 = Vector2((body_w * 0.42 + punch_ext) * dir, -64.0)
	var glove_col: Color = accent_color if style_id != "phouma" else primary_color
	if anim_pose == "special":
		draw_circle(fist_pos, 22.0, Color(fill_main.r, fill_main.g, fill_main.b, 0.45))
	draw_circle(fist_pos, 11.5, OUTLINE_COLOR)
	draw_circle(fist_pos, 9.0, glove_col)

	if has_pipe:
		var pipe_start: Vector2 = fist_pos
		var pipe_end: Vector2 = fist_pos + Vector2(56.0 * dir, -14.0 if anim_pose != "attack" else 4.0)
		draw_line(pipe_start, pipe_end, OUTLINE_COLOR, 10.0)
		draw_line(pipe_start, pipe_end, Color(0.76, 0.8, 0.85, 1.0), 6.0)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_headgear(head_y: float, head_r: float, dir: float) -> void:
	match style_id:
		"long", "anong":
			var cap_col: Color = Color(0.12, 0.12, 0.14, 1.0)
			var brim_col: Color = accent_color if style_id == "anong" else cap_col
			draw_arc(Vector2(0.0, head_y - 4.0), head_r, PI, TAU, 18, cap_col, 12.0)
			_draw_outlined_rect(Rect2(0.0 if dir > 0.0 else -26.0, head_y - 12.0, 26.0, 6.0), brim_col)
		"pachai":
			draw_arc(Vector2(0.0, head_y - 2.0), head_r + 1.0, PI * 0.9, TAU + 0.3, 20, accent_color, 13.0)
			_draw_outlined_rect(Rect2(-12.0 + 4.0 * dir, head_y - 18.0, 24.0, 10.0), Color(0.62, 0.38, 0.16, 1.0))
		"phouma":
			_draw_outlined_rect(Rect2(-24.0, head_y - 26.0, 48.0, 14.0), accent_color)
			_draw_outlined_rect(Rect2(-30.0, head_y - 13.0, 60.0, 5.0), accent_color)
			# Glasses
			draw_rect(Rect2(1.0 * dir - 9.0, head_y - 7.0, 9.0, 7.0), Color(0.12, 0.18, 0.28, 1.0), false, 2.5)
			draw_rect(Rect2(1.0 * dir + 2.0, head_y - 7.0, 9.0, 7.0), Color(0.12, 0.18, 0.28, 1.0), false, 2.5)
		"forest_troll":
			var tusk_x: float = 11.0 * dir
			draw_colored_polygon(PackedVector2Array([
				Vector2(tusk_x - 4.0, head_y + 10.0),
				Vector2(tusk_x + 4.0, head_y + 10.0),
				Vector2(tusk_x + 2.0 * dir, head_y - 2.0),
			]), Color(0.95, 0.93, 0.82, 1.0))
		_:
			_draw_outlined_rect(Rect2(-20.0, head_y - 15.0, 40.0, 7.0), accent_color)


func _draw_outlined_rect(rect: Rect2, fill: Color) -> void:
	draw_rect(rect.grow(2.0), OUTLINE_COLOR, true)
	draw_rect(rect, fill, true)
