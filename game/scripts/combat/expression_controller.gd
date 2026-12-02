class_name ExpressionController
extends Node
## Manages fighter HUD expression portrait mood (neutral, grit, hurt, laugh) with timed overrides.

signal mood_changed(new_mood: String)

var current_mood: String = "neutral"
var _override_timer: float = 0.0


func _physics_process(delta: float) -> void:
	if _override_timer > 0.0:
		_override_timer -= delta
		if _override_timer <= 0.0 and current_mood != "neutral":
			current_mood = "neutral"
			mood_changed.emit(current_mood)


func set_mood(mood: String, duration: float = 1.0) -> void:
	var valid: String = mood if mood in ["neutral", "grit", "hurt", "laugh"] else "neutral"
	var changed: bool = (valid != current_mood)
	current_mood = valid
	_override_timer = maxf(0.0, duration) if valid != "neutral" else 0.0
	if changed:
		mood_changed.emit(current_mood)


func reset_to_neutral() -> void:
	_override_timer = 0.0
	if current_mood != "neutral":
		current_mood = "neutral"
		mood_changed.emit(current_mood)
