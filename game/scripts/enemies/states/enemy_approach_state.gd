class_name EnemyApproachState
extends FighterState
## Token-holding enemy closes into strike/sling lane playing walk, hop_move, or walk_stomp.

var _approach_elapsed: float = 0.0


func enter(_payload: Dictionary = {}) -> void:
	var enemy: EnemyFighter = fighter as EnemyFighter
	_approach_elapsed = 0.0
	fighter.current_pose = "move"
	fighter.play_anim(enemy.get_walk_clip_name())


func physics_update(delta: float) -> void:
	var enemy: EnemyFighter = fighter as EnemyFighter
	if enemy.target_player == null or enemy.target_player.is_dead:
		enemy.release_attack_token()
		state_machine.transition_to("idle")
		return

	_approach_elapsed += delta
	var is_boss: bool = enemy.archetype != null and enemy.archetype.is_boss
	var has_tok: bool = is_boss or enemy.token_manager == null or enemy.token_manager.has_token(enemy)
	if not has_tok:
		state_machine.transition_to("flank")
		return

	enemy.face_target()
	var atk_range: float = enemy.archetype.attack_range if enemy.archetype != null else 110.0
	var desired_side: float = -1.0 if enemy.global_position.x < enemy.target_player.global_position.x else 1.0
	var stand_dist: float = (atk_range * 0.78) if not enemy.is_ranged_minion() else 340.0
	var target_pos: Vector2 = Vector2(
		enemy.target_player.global_position.x + desired_side * stand_dist,
		enemy.target_player.global_position.y
	)

	var dx: float = absf(enemy.global_position.x - enemy.target_player.global_position.x)
	var dy: float = absf(enemy.global_position.y - enemy.target_player.global_position.y)
	var pinned_at_wall: bool = (enemy.global_position.x <= enemy.stage_min_x + 16.0 or enemy.global_position.x >= enemy.stage_max_x - 16.0)
	var in_range: bool = dx <= atk_range and (
		not enemy.is_ranged_minion()
		or dx >= 180.0
		or pinned_at_wall
		or _approach_elapsed >= 1.1
	)
	if in_range and dy <= 22.0 and enemy.attack_cooldown_timer <= 0.0:
		state_machine.transition_to("attack")
		return

	var to_spot: Vector2 = target_pos - enemy.global_position
	var dir: Vector2 = to_spot.normalized() if to_spot.length() > 4.0 else Vector2.ZERO
	enemy.apply_ground_velocity(Vector2(dir.x * enemy.move_speed, dir.y * enemy.move_speed * FighterBase.Y_SPEED_RATIO))
