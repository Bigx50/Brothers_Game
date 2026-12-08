class_name HitSparkVfx
extends Node2D
## Sprite-backed 12 FPS comic starburst impact VFX with directional spark debris GPUParticles2D.

const STEP_SEC: float = 1.0 / 12.0
const TOTAL_FRAMES: int = 4

var _elapsed: float = 0.0
var _frame: int = 0

@onready var sprite: Sprite2D = $Sprite2D
@onready var sparks: GPUParticles2D = $Sparks


func setup(direction: int = 1, burst_scale: float = 1.0) -> void:
	scale = Vector2(float(direction) * burst_scale, burst_scale)
	if sprite != null:
		sprite.frame = 0
	if sparks != null:
		sparks.emitting = true


func _process(delta: float) -> void:
	_elapsed += delta
	var next_frame: int = int(floor(_elapsed / STEP_SEC))
	if next_frame < TOTAL_FRAMES and sprite != null:
		_frame = next_frame
		sprite.frame = _frame
	elif sprite != null:
		sprite.visible = false
	if _elapsed >= 0.42:
		queue_free()
