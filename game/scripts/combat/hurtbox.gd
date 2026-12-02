class_name Hurtbox
extends Area2D
## Depth-aware Hurtbox storing a fighter's vertical Z extent for 2.5D hit validation.

@export var z_min: float = 0.0
@export var z_max: float = 112.0

var owner_fighter: FighterBase


func get_world_z_min() -> float:
	if owner_fighter == null:
		return z_min
	return owner_fighter.z_height + z_min


func get_world_z_max() -> float:
	if owner_fighter == null:
		return z_max
	return owner_fighter.z_height + z_max
