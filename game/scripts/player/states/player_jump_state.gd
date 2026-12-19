class_name PlayerJumpState
extends FighterState
## Airborne jump arc supporting Lv 1 single air kick and Lv 2 Castle Crashers Aerial 3-Hit Juggle Combo.

var _air_hits_used: int = 0
var _air_active_timer: float = 0.0
var _air_cooldown_timer: float = 0.0


func enter(_payload: Dictionary = {}) -> void:
	_air_hits_used = 0
	_air_active_timer = 0.0
	_air_cooldown_timer = 0.0
	fighter.current_pose = "jump"
	fighter.start_jump()
	fighter.play_anim("jump_rise", true)


func exit() -> void:
	fighter.hitbox.deactivate()


func get_max_air_hits(player: PlayerFighter) -> int:
	var lv: int = ProgressionManager.get_level(player.character_id)
	return 3 if MoveUnlockTable.has_aerial_combo(lv) else 1


func physics_update(delta: float) -> void:
	var player: PlayerFighter = fighter as PlayerFighter
	var move_dir: Vector2 = player.get_move_input()
	if move_dir.x > 0.05:
		player.facing = 1
	elif move_dir.x < -0.05:
		player.facing = -1

	var speed: float = player.move_speed * 0.92
	player.apply_ground_velocity(Vector2(move_dir.x * speed, move_dir.y * speed * FighterBase.Y_SPEED_RATIO * 0.75))

	if _air_cooldown_timer > 0.0:
		_air_cooldown_timer = maxf(0.0, _air_cooldown_timer - delta)

	var max_hits: int = get_max_air_hits(player)
	if _air_hits_used < max_hits and _air_cooldown_timer <= 0.0 and player.is_slot_just_pressed("attack"):
		var air_atk: AttackData = player.stats_resource.air_attack if player.stats_resource != null else null
		if air_atk != null:
			_air_hits_used += 1
			_air_active_timer = air_atk.active_sec
			_air_cooldown_timer = 0.14
			# Brief Castle Crashers aerial juggle hang on Lv 2+ combo chains
			if max_hits > 1 and _air_hits_used < max_hits:
				player.z_velocity = maxf(player.z_velocity, 155.0)
			player.current_pose = "attack"
			var air_rig_clip: String = air_atk.attack_id if not air_atk.attack_id.is_empty() else "air_attack"
			player.play_anim("air_attack", true, air_rig_clip)
			player.hitbox.activate(air_atk, player.facing, player.get_active_reach_multiplier())

	if _air_active_timer > 0.0:
		_air_active_timer -= delta
		if _air_active_timer <= 0.0:
			player.hitbox.deactivate()
			player.current_pose = "jump"
			player.play_anim("jump_fall")
	elif player.z_velocity < 0.0 and _air_hits_used == 0:
		player.play_anim("jump_fall")

	if player.is_grounded():
		state_machine.transition_to("idle")
