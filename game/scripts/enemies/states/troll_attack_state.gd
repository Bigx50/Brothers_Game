class_name TrollAttackState
extends FighterState
## Executes Forest Troll club slam (w/ telegraph_ring >= 0.30s), club sweep, and bull charge -> dizzy.

var _attack: AttackData
var _elapsed: float = 0.0
var _hitbox_on: bool = false
var _bonked_wall: bool = false


func enter(_payload: Dictionary = {}) -> void:
	var boss: ForestTrollBoss = fighter as ForestTrollBoss
	_attack = boss.choose_next_attack()
	_elapsed = 0.0
	_hitbox_on = false
	_bonked_wall = false
	boss.face_target()
	boss.hitbox.deactivate()
	boss.play_anim(_attack.attack_id, true)

	var cadence: float = boss.get_cadence_multiplier()
	var effective_windup: float = maxf(0.32, _attack.windup_sec / cadence)
	boss.last_telegraph_lead_sec = effective_windup
	if _attack.attack_id == "attack_club_slam":
		boss.spawn_telegraph_ring(effective_windup, 138.0, Vector2(106.0 * float(boss.facing), 0.0))
	elif _attack.attack_id == "attack_bull_charge":
		boss.spawn_telegraph_ring(effective_windup, 110.0, Vector2(60.0 * float(boss.facing), 0.0))


func exit() -> void:
	var boss: ForestTrollBoss = fighter as ForestTrollBoss
	boss.hitbox.deactivate()
	boss.set_telegraph(0.0)
	if boss.archetype != null:
		boss.attack_cooldown_timer = boss.archetype.attack_cooldown_sec / boss.get_cadence_multiplier()


func physics_update(delta: float) -> void:
	var boss: ForestTrollBoss = fighter as ForestTrollBoss
	if _attack == null:
		state_machine.transition_to("idle")
		return
	var cadence: float = boss.get_cadence_multiplier()
	var windup: float = maxf(0.32, _attack.windup_sec / cadence)
	var active_dur: float = _attack.active_sec / cadence
	var recov_dur: float = _attack.recovery_sec / cadence
	var active_end: float = windup + active_dur
	var total_dur: float = active_end + recov_dur

	_elapsed += delta
	if _elapsed < windup:
		boss.set_telegraph(clampf(_elapsed / windup, 0.0, 1.0))
		boss.apply_ground_velocity(Vector2.ZERO)
	elif _elapsed < active_end:
		boss.set_telegraph(0.0)
		if not _hitbox_on:
			_hitbox_on = true
			boss.hitbox.activate(_attack, boss.facing, 1.0)
			if _attack.attack_id == "attack_club_slam":
				boss._anim_spawn_ground_crack()
				CombatEventBus.screen_shake_requested.emit(12.0, 0.25)
		boss.apply_ground_velocity(Vector2(_attack.lunge_speed * float(boss.facing) * cadence, 0.0))
		if _attack.attack_id == "attack_bull_charge":
			if boss.global_position.x <= boss.stage_min_x + 28.0 or boss.global_position.x >= boss.stage_max_x - 28.0:
				_bonked_wall = true
				boss.hitbox.deactivate()
				CombatEventBus.screen_shake_requested.emit(10.0, 0.22)
				state_machine.transition_to("dizzy")
				return
	else:
		if _hitbox_on:
			_hitbox_on = false
			boss.hitbox.deactivate()
		boss.apply_ground_velocity(Vector2.ZERO)

	if _elapsed >= total_dur:
		if _attack.attack_id == "attack_bull_charge" and not _bonked_wall:
			state_machine.transition_to("dizzy")
		else:
			state_machine.transition_to("idle")
