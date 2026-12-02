class_name PlayerAttackState
extends FighterState
## Grounded multi-hit combo chain with input buffering and forward micro-lunge.

var _combo_index: int = 0
var _attack: AttackData
var _elapsed: float = 0.0
var _hitbox_on: bool = false
var _next_queued: bool = false


func enter(payload: Dictionary = {}) -> void:
	var player: PlayerFighter = fighter as PlayerFighter
	_combo_index = int(payload.get("combo_index", 0))
	var chain: Array[AttackData] = player.stats_resource.combo_attacks
	if chain.is_empty():
		state_machine.transition_to("idle")
		return
	_combo_index = clampi(_combo_index, 0, chain.size() - 1)
	_attack = chain[_combo_index]
	_elapsed = 0.0
	_hitbox_on = false
	_next_queued = false
	player.current_pose = "attack"
	player.hitbox.deactivate()


func exit() -> void:
	fighter.hitbox.deactivate()


func physics_update(delta: float) -> void:
	var player: PlayerFighter = fighter as PlayerFighter
	if _attack == null:
		state_machine.transition_to("idle")
		return

	if player.is_slot_just_pressed("special2") and player.try_start_special(2):
		return
	if player.is_slot_just_pressed("special") and player.try_start_special(1):
		return
	if player.is_slot_just_pressed("attack") and _elapsed >= _attack.windup_sec:
		_next_queued = true

	_elapsed += delta
	var active_end: float = _attack.windup_sec + _attack.active_sec
	var total_dur: float = active_end + _attack.recovery_sec

	if _elapsed >= _attack.windup_sec and _elapsed < active_end:
		if not _hitbox_on:
			_hitbox_on = true
			player.hitbox.activate(_attack, player.facing, player.get_active_reach_multiplier())
		player.apply_ground_velocity(Vector2(_attack.lunge_speed * float(player.facing), 0.0))
	else:
		if _hitbox_on:
			_hitbox_on = false
			player.hitbox.deactivate()
		player.apply_ground_velocity(Vector2.ZERO)

	if _elapsed >= total_dur:
		var chain: Array[AttackData] = player.stats_resource.combo_attacks
		if _next_queued and _combo_index + 1 < chain.size():
			state_machine.transition_to("attack", {"combo_index": _combo_index + 1})
		else:
			state_machine.transition_to("idle")
