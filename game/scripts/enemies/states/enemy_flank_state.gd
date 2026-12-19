class_name EnemyFlankState
extends FighterState
## Non-token enemies circle and flank around the player playing walk/hop_move/walk_stomp.

var _repoll_timer: float = 0.0
var _standing_hold_timer: float = 0.0


func enter(_payload: Dictionary = {}) -> void:
	var enemy: EnemyFighter = fighter as EnemyFighter
	fighter.current_pose = "move"
	fighter.play_anim(enemy.get_walk_clip_name())
	_repoll_timer = 0.35
	_standing_hold_timer = 0.0


func physics_update(delta: float) -> void:
	var enemy: EnemyFighter = fighter as EnemyFighter
	if enemy.target_player == null or enemy.target_player.is_dead:
		state_machine.transition_to("idle")
		return

	enemy.face_target()
	_repoll_timer -= delta
	if _repoll_timer <= 0.0:
		_repoll_timer = 0.35
		if enemy.attack_cooldown_timer <= 0.0 and enemy.request_attack_token():
			state_machine.transition_to("approach")
			return

	var flank_dist: float = enemy.archetype.flank_distance if enemy.archetype != null else 190.0
	var offset: Vector2 = Vector2(flank_dist, 0.0)
	if enemy.token_manager != null:
		offset = enemy.token_manager.get_flank_slot_offset(enemy, enemy.target_player, flank_dist)
	var goal: Vector2 = enemy.target_player.global_position + offset
	goal.y = clampf(goal.y, enemy.lane_min_y, enemy.lane_max_y)

	var delta_vec: Vector2 = goal - enemy.global_position
	var dist: float = delta_vec.length()
	if _standing_hold_timer > 0.0:
		_standing_hold_timer = maxf(0.0, _standing_hold_timer - delta)
		if dist <= 46.0:
			enemy.current_pose = "idle"
			enemy.play_anim("idle")
			enemy.apply_ground_velocity(Vector2.ZERO)
			return
	if dist <= 26.0:
		_standing_hold_timer = 0.45
		enemy.current_pose = "idle"
		enemy.play_anim("idle")
		enemy.apply_ground_velocity(Vector2.ZERO)
		return

	enemy.current_pose = "move"
	enemy.play_anim(enemy.get_walk_clip_name())
	var dir: Vector2 = delta_vec.normalized()
	var speed: float = enemy.move_speed * 0.85
	enemy.apply_ground_velocity(Vector2(dir.x * speed, dir.y * speed * FighterBase.Y_SPEED_RATIO))
