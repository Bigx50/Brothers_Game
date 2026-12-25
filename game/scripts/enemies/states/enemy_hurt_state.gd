class_name EnemyHurtState
extends FighterState
## Enemy hitstun recoil playing hurt_light and releasing any held attack token immediately.


func enter(_payload: Dictionary = {}) -> void:
	var enemy: EnemyFighter = fighter as EnemyFighter
	enemy.release_attack_token()
	enemy.set_telegraph(0.0)
	enemy.current_pose = "hurt"
	var clip: String = "hurt_light"
	if enemy.anim_player != null and not enemy.anim_player.has_animation(&"hurt_light") and enemy.anim_player.has_animation(&"hurt_stagger"):
		clip = "hurt_stagger"
	enemy.play_anim(clip, true)


func physics_update(delta: float) -> void:
	if fighter.is_grabbed():
		fighter.knockback_velocity = Vector2.ZERO
		fighter.apply_ground_velocity(Vector2.ZERO)
		return
	fighter.hitstun_timer = maxf(0.0, fighter.hitstun_timer - delta)
	fighter.apply_ground_velocity(fighter.knockback_velocity)
	fighter.knockback_velocity = fighter.knockback_velocity.move_toward(Vector2.ZERO, 950.0 * delta)
	if fighter.hitstun_timer <= 0.0 and fighter.is_grounded():
		state_machine.transition_to("idle")
