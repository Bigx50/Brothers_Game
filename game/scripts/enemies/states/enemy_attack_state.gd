class_name EnemyAttackState
extends FighterState
## Telegraphed enemy strike state driving red rim pulse, telegraph_ring, 12 FPS clip, and Sling Imp shot.

var _attack: AttackData
var _elapsed: float = 0.0
var _hitbox_on: bool = false
var _projectile_fired: bool = false


func enter(_payload: Dictionary = {}) -> void:
	var enemy: EnemyFighter = fighter as EnemyFighter
	_attack = enemy.choose_next_attack()
	if _attack == null:
		state_machine.transition_to("idle")
		return
	_elapsed = 0.0
	_hitbox_on = false
	_projectile_fired = false
	enemy.face_target()
	if enemy.token_manager != null and enemy.target_player != null:
		enemy.token_manager.renew_token(enemy, enemy.target_player)
	enemy.current_pose = "attack"
	enemy.hitbox.deactivate()
	if not _attack.attack_id.is_empty():
		enemy.play_anim(_attack.attack_id, true)
	if _attack.causes_knockdown or _attack.windup_sec >= 0.30:
		enemy.spawn_telegraph_ring(maxf(0.32, _attack.windup_sec), 92.0, Vector2(46.0 * float(enemy.facing), 0.0))


func exit() -> void:
	var enemy: EnemyFighter = fighter as EnemyFighter
	enemy.hitbox.deactivate()
	enemy.set_telegraph(0.0)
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
		var pulse: float = clampf(_elapsed / maxf(0.01, _attack.windup_sec), 0.0, 1.0)
		enemy.set_telegraph(pulse)
		enemy.apply_ground_velocity(Vector2.ZERO)
	elif _elapsed < active_end:
		enemy.set_telegraph(0.0)
		if enemy.is_ranged_minion():
			if not _projectile_fired:
				_projectile_fired = true
				enemy.fire_sling_projectile(_attack)
		else:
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
