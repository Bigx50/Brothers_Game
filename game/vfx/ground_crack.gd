class_name GroundCrackVfx
extends Node2D
## Sprite-backed red-earth fissure with initial debris burst spawned on heavy slams.

const LIFE_SEC: float = 2.6

var _elapsed: float = 0.0

@onready var debris: GPUParticles2D = $Debris


func setup(crack_scale: float = 1.0) -> void:
	scale = Vector2(crack_scale, crack_scale)
	if debris != null:
		debris.emitting = true


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= LIFE_SEC:
		queue_free()
		return
	if _elapsed > LIFE_SEC * 0.65:
		modulate.a = clampf(1.0 - ((_elapsed - LIFE_SEC * 0.65) / (LIFE_SEC * 0.35)), 0.0, 1.0)
