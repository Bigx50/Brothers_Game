class_name StateMachine
extends Node
## Strictly typed Finite State Machine delegating physics updates to child FighterState nodes.

signal state_changed(previous_state: String, next_state: String)

@export var initial_state_name: String = "idle"

var current_state: FighterState
var current_state_name: String = ""
var _states: Dictionary = {}
var _owner_fighter: FighterBase


func setup(owner_fighter: FighterBase) -> void:
	_owner_fighter = owner_fighter
	_states.clear()
	for child: Node in get_children():
		if child is FighterState:
			var state_node: FighterState = child as FighterState
			state_node.fighter = _owner_fighter
			state_node.state_machine = self
			_states[state_node.name.to_lower()] = state_node
	if _states.has(initial_state_name.to_lower()):
		transition_to(initial_state_name.to_lower())


func transition_to(target_name: String, payload: Dictionary = {}) -> void:
	var key: String = target_name.to_lower()
	if not _states.has(key):
		push_warning("StateMachine: Unknown state '%s'" % target_name)
		return
	var previous_name: String = current_state_name
	if current_state != null:
		current_state.exit()
	current_state = _states[key] as FighterState
	current_state_name = key
	current_state.enter(payload)
	state_changed.emit(previous_name, current_state_name)


func step(delta: float) -> void:
	if current_state != null:
		current_state.physics_update(delta)
