class_name EnemyHurtState
extends FighterState
## Enemy hitstun recoil playing hurt_light and releasing any held attack token immediately.


func enter(_payload: Dictionary = {}) -> void:
	var enemy: EnemyFighter = fighter as EnemyFighter
	enemy.release_attack_token()
	enemy.set_telegraph(0.0)
	enemy.current_pose = "hurt"
	enemy.play_anim("hurt_light", true)


func physics_update(delta: float) -> void:
	fighter.hitstun_timer = maxf(0.0, fighter.hitstun_timer - delta)
	fighter.apply_ground_velocity(fighter.knockback_velocity)
	fighter.knockback_velocity = fighter.knockback_velocity.move_toward(Vector2.ZERO, 950.0 * delta)
	if fighter.hitstun_timer <= 0.0 and fighter.is_grounded():
		state_machine.transition_to("idle")
