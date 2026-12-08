class_name FloatingDamageNumber
extends Node2D
## Arcade floating damage & heal pop-up number with punch-scale bounce and gravity arc.

const LIFE_SEC: float = 0.68

var _velocity: Vector2 = Vector2(0.0, -145.0)
var _elapsed: float = 0.0
var _peak_scale: float = 1.0

@onready var value_label: Label = $ValueLabel


func setup(amount: int, is_heavy: bool = false, is_heal: bool = false) -> void:
	if value_label == null:
		return
	value_label.text = ("+%d" % amount) if is_heal else str(amount)
	if is_heal:
		value_label.add_theme_color_override(&"font_color", Color(0.243, 0.878, 0.447, 1.0))
		value_label.add_theme_font_size_override(&"font_size", 34)
		_peak_scale = 1.25
	elif is_heavy:
		value_label.add_theme_color_override(&"font_color", Color(1.0, 0.839, 0.188, 1.0))
		value_label.add_theme_font_size_override(&"font_size", 44)
		_peak_scale = 1.48
	else:
		value_label.add_theme_color_override(&"font_color", Color(1.0, 0.992, 0.96, 1.0))
		value_label.add_theme_font_size_override(&"font_size", 32)
		_peak_scale = 1.15
	_velocity = Vector2(randf_range(-42.0, 42.0), -175.0 if is_heavy else -135.0)
	scale = Vector2(_peak_scale, _peak_scale)


func setup_text(label_text: String, tint: Color, font_size: int = 34) -> void:
	if value_label == null:
		return
	value_label.text = label_text
	value_label.add_theme_color_override(&"font_color", tint)
	value_label.add_theme_font_size_override(&"font_size", font_size)
	_peak_scale = 1.32
	_velocity = Vector2(randf_range(-24.0, 24.0), -155.0)
	scale = Vector2(_peak_scale, _peak_scale)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= LIFE_SEC:
		queue_free()
		return
	_velocity.y += 420.0 * delta
	position += _velocity * delta
	scale = scale.move_toward(Vector2.ONE, delta * 3.8)
	if _elapsed > LIFE_SEC * 0.55:
		modulate.a = clampf(1.0 - ((_elapsed - LIFE_SEC * 0.55) / (LIFE_SEC * 0.45)), 0.0, 1.0)
