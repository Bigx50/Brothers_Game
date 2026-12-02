class_name PlayerJumpState
extends FighterState
## Airborne jump arc using z_height with jump_rise, jump_fall, and air_attack clips.

var _air_attack_used: bool = false
var _air_active_timer: float = 0.0


func enter(_payload: Dictionary = {}) -> void:
	_air_attack_used = false
	_air_active_timer = 0.0
	fighter.current_pose = "jump"
	fighter.start_jump()
	fighter.play_anim("jump_rise", true)


func exit() -> void:
	fighter.hitbox.deactivate()


func physics_update(delta: float) -> void:
	var player: PlayerFighter = fighter as PlayerFighter
	var move_dir: Vector2 = player.get_move_input()
	if move_dir.x > 0.05:
		player.facing = 1
	elif move_dir.x < -0.05:
		player.facing = -1

	var speed: float = player.move_speed * 0.92
	player.apply_ground_velocity(Vector2(move_dir.x * speed, move_dir.y * speed * FighterBase.Y_SPEED_RATIO * 0.75))

	if not _air_attack_used and player.is_slot_just_pressed("attack"):
		var air_atk: AttackData = player.stats_resource.air_attack if player.stats_resource != null else null
		if air_atk != null:
			_air_attack_used = true
			_air_active_timer = air_atk.active_sec
			player.current_pose = "attack"
			player.play_anim("air_attack", true)
			player.hitbox.activate(air_atk, player.facing, player.get_active_reach_multiplier())

	if _air_active_timer > 0.0:
		_air_active_timer -= delta
		if _air_active_timer <= 0.0:
			player.hitbox.deactivate()
			player.current_pose = "jump"
			player.play_anim("jump_fall")
	elif player.z_velocity < 0.0 and not _air_attack_used:
		player.play_anim("jump_fall")

	if player.is_grounded():
		state_machine.transition_to("idle")
