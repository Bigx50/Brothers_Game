class_name FighterShadow
extends Node2D
## Draws a grounded oval shadow anchored at y = 0 regardless of z_height.

@export var radius_x: float = 34.0
@export var radius_y: float = 12.0


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, radius_y / maxf(radius_x, 1.0)))
	draw_circle(Vector2.ZERO, radius_x, Color(0.05, 0.06, 0.05, 0.42))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
