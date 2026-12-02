class_name FighterState
extends Node
## Base class for modular FighterBase Finite State Machine states.

var fighter: FighterBase
var state_machine: StateMachine


func enter(_payload: Dictionary = {}) -> void:
	pass


func exit() -> void:
	pass


func physics_update(_delta: float) -> void:
	pass
