class_name DustPuffVfx
extends Node2D
## Sprite-backed 12 FPS cel-shaded laterite dust puff VFX.

const STEP_SEC: float = 1.0 / 12.0
const TOTAL_FRAMES: int = 5

var _elapsed: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D


func setup(puff_scale: float = 1.0) -> void:
	scale = Vector2(puff_scale, puff_scale)
	if sprite != null:
		sprite.frame = 0


func _process(delta: float) -> void:
	_elapsed += delta
	var idx: int = int(floor(_elapsed / STEP_SEC))
	if idx >= TOTAL_FRAMES:
		queue_free()
		return
	if sprite != null:
		sprite.frame = idx
