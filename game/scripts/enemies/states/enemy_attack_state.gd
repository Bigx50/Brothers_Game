class_name EnemyAttackState
extends FighterState
## Telegraphed enemy strike state releasing attack token cleanly on exit.

var _attack: AttackData
var _elapsed: float = 0.0
var _hitbox_on: bool = false


func enter(_payload: Dictionary = {}) -> void:
	var enemy: EnemyFighter = fighter as EnemyFighter
	_attack = enemy.choose_next_attack()
	if _attack == null:
		state_machine.transition_to("idle")
		return
	_elapsed = 0.0
	_hitbox_on = false
	enemy.face_target()
	enemy.current_pose = "attack"
	enemy.hitbox.deactivate()


func exit() -> void:
	var enemy: EnemyFighter = fighter as EnemyFighter
	enemy.hitbox.deactivate()
	if enemy.visual != null:
		enemy.visual.telegraph_ratio = 0.0
	enemy.release_attack_token()
	if enemy.archetype != null:
		enemy.attack_cooldown_timer = enemy.archetype.attack_cooldown_sec


func physics_update(delta: float) -> void:
	var enemy: EnemyFighter = fighter as EnemyFighter
	if _attack == null:
		state_machine.transition_to("idle")
		return
	_elapsed += delta
	var active_end: float = _attack.windup_sec + _attack.active_sec
	var total_dur: float = active_end + _attack.recovery_sec

	if _elapsed < _attack.windup_sec:
		if enemy.visual != null and _attack.windup_sec > 0.0:
			enemy.visual.telegraph_ratio = clampf(_elapsed / _attack.windup_sec, 0.0, 1.0)
		enemy.apply_ground_velocity(Vector2.ZERO)
	elif _elapsed < active_end:
		if enemy.visual != null:
			enemy.visual.telegraph_ratio = 0.0
		if not _hitbox_on:
			_hitbox_on = true
			enemy.hitbox.activate(_attack, enemy.facing, 1.0)
		enemy.apply_ground_velocity(Vector2(_attack.lunge_speed * float(enemy.facing), 0.0))
	else:
		if _hitbox_on:
			_hitbox_on = false
			enemy.hitbox.deactivate()
		enemy.apply_ground_velocity(Vector2.ZERO)

	if _elapsed >= total_dur:
		state_machine.transition_to("flank")
