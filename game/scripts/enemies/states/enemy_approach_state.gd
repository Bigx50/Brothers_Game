class_name EnemyApproachState
extends FighterState
## Token-holding enemy closes into strike lane and triggers EnemyAttackState.


func enter(_payload: Dictionary = {}) -> void:
	fighter.current_pose = "move"


func physics_update(_delta: float) -> void:
	var enemy: EnemyFighter = fighter as EnemyFighter
	if enemy.target_player == null or enemy.target_player.is_dead:
		enemy.release_attack_token()
		state_machine.transition_to("idle")
		return

	if not enemy.request_attack_token():
		state_machine.transition_to("flank")
		return

	enemy.face_target()
	var atk_range: float = enemy.archetype.attack_range if enemy.archetype != null else 95.0
	var desired_side: float = -1.0 if enemy.global_position.x < enemy.target_player.global_position.x else 1.0
	var target_pos: Vector2 = Vector2(
		enemy.target_player.global_position.x + desired_side * (atk_range * 0.78),
		enemy.target_player.global_position.y
	)

	var dx: float = absf(enemy.global_position.x - enemy.target_player.global_position.x)
	var dy: float = absf(enemy.global_position.y - enemy.target_player.global_position.y)
	if dx <= atk_range and dy <= 22.0 and enemy.attack_cooldown_timer <= 0.0:
		state_machine.transition_to("attack")
		return

	var to_spot: Vector2 = target_pos - enemy.global_position
	var dir: Vector2 = to_spot.normalized() if to_spot.length() > 4.0 else Vector2.ZERO
	enemy.apply_ground_velocity(Vector2(dir.x * enemy.move_speed, dir.y * enemy.move_speed * FighterBase.Y_SPEED_RATIO))
