class_name PlayerSpecialState
extends FighterState
## Signature special move state driving special_1 / special_2 clips and special_cutin.tscn banner.

var _attack: AttackData
var _elapsed: float = 0.0
var _hitbox_on: bool = false


func enter(payload: Dictionary = {}) -> void:
	var player: PlayerFighter = fighter as PlayerFighter
	_attack = payload.get("attack", null) as AttackData
	var slot_index: int = int(payload.get("slot_index", 1))
	if _attack == null:
		state_machine.transition_to("idle")
		return
	_elapsed = 0.0
	_hitbox_on = false
	player.current_pose = "special"
	player.invuln_timer = maxf(player.invuln_timer, _attack.windup_sec + _attack.active_sec + 0.12)
	var spec_rig_clip: String = _attack.attack_id if not _attack.attack_id.is_empty() else ("special_%d" % clampi(slot_index, 1, 2))
	player.play_anim("special_%d" % clampi(slot_index, 1, 2), true, spec_rig_clip)
	AudioManager.play_sfx("special_burst")
	CombatEventBus.screen_shake_requested.emit(6.0, 0.18)
	if not _attack.callout_id.is_empty():
		CombatEventBus.special_cutin_requested.emit(player.character_id, _attack.callout_id)


func exit() -> void:
	fighter.hitbox.deactivate()


func physics_update(delta: float) -> void:
	var player: PlayerFighter = fighter as PlayerFighter
	if _attack == null:
		state_machine.transition_to("idle")
		return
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
		state_machine.transition_to("idle")
