class_name StageCamera
extends Camera2D
## Belt-scroller Camera2D with damped micro screen-shake for heavy finishers, specials, and boss slams.

var _shake_intensity: float = 0.0
var _shake_timer: float = 0.0
var _shake_duration: float = 0.15


func _ready() -> void:
	CombatEventBus.screen_shake_requested.connect(add_shake)


func add_shake(intensity_px: float, duration_sec: float = 0.18) -> void:
	if intensity_px >= _shake_intensity or _shake_timer <= 0.0:
		_shake_intensity = intensity_px
		_shake_duration = maxf(0.05, duration_sec)
		_shake_timer = _shake_duration


func _process(delta: float) -> void:
	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		var decay: float = _shake_timer / _shake_duration
		var amp: float = _shake_intensity * decay
		offset = Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
	elif offset != Vector2.ZERO:
		offset = Vector2.ZERO
