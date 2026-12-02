class_name PlayerHurtState
extends FighterState
## Brief hitstun recoil playing hurt_light 12 FPS clip.


func enter(_payload: Dictionary = {}) -> void:
	fighter.current_pose = "hurt"
	fighter.play_anim("hurt_light", true)


func physics_update(delta: float) -> void:
	fighter.hitstun_timer = maxf(0.0, fighter.hitstun_timer - delta)
	fighter.apply_ground_velocity(fighter.knockback_velocity)
	fighter.knockback_velocity = fighter.knockback_velocity.move_toward(Vector2.ZERO, 950.0 * delta)
	if fighter.hitstun_timer <= 0.0 and fighter.is_grounded():
		state_machine.transition_to("idle")
