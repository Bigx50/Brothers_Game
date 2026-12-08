class_name StageCamera
extends Camera2D
## Belt-scroller Camera2D with damped directional trauma shake and subtle special zoom-punch.

var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
var _shake_duration: float = 0.15
var _shake_bias: Vector2 = Vector2.ZERO
var _zoom_punch: float = 0.0


func _ready() -> void:
	CombatEventBus.screen_shake_requested.connect(add_shake)
	CombatEventBus.special_cutin_requested.connect(_on_special_cutin)


func add_shake(intensity_px: float, duration_sec: float = 0.18) -> void:
	if intensity_px >= _shake_intensity or _shake_timer <= 0.0:
		_shake_intensity = intensity_px
		_shake_duration = maxf(0.05, duration_sec)
		_shake_timer = _shake_duration
		_shake_bias = Vector2.ZERO


func add_directional_shake(direction: Vector2, intensity_px: float, duration_sec: float = 0.16) -> void:
	add_shake(intensity_px, duration_sec)
	_shake_bias = direction.normalized() * intensity_px * 0.45


func trigger_zoom_punch(amount: float = 0.035) -> void:
	_zoom_punch = maxf(_zoom_punch, amount)


func _on_special_cutin(_character_id: String, _line_id: String) -> void:
	trigger_zoom_punch(0.038)


func _process(delta: float) -> void:
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		var decay: float = _shake_timer / _shake_duration
		var amp: float = _shake_intensity * decay
		offset = _shake_bias * decay + Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
	elif offset != Vector2.ZERO:
		offset = Vector2.ZERO

	if _zoom_punch > 0.001:
		_zoom_punch = move_toward(_zoom_punch, 0.0, delta * 0.16)
		var z: float = 1.0 + _zoom_punch
		zoom = Vector2(z, z)
	elif zoom != Vector2.ONE:
		zoom = Vector2.ONE
