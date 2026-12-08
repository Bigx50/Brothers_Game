class_name PlayerMoveState
extends FighterState
## 2.5D ground movement across X and Y-lane playing 12 FPS walk clip.


func enter(_payload: Dictionary = {}) -> void:
	fighter.current_pose = "move"
	fighter.play_anim("walk")


func physics_update(_delta: float) -> void:
	var player: PlayerFighter = fighter as PlayerFighter
	if player.is_slot_just_pressed("potion"):
		player.try_consume_egg_roll_potion()
	if player.is_slot_just_pressed("special2") and player.try_start_special(2):
		return
	if player.is_slot_just_pressed("special") and player.try_start_special(1):
		return
	if player.is_slot_just_pressed("grab"):
		if player.try_start_grab():
			return
		if player.try_start_launcher():
			return
	if player.is_slot_just_pressed("attack"):
		var dir_check: Vector2 = player.get_move_input()
		if dir_check.y < -0.5 and player.try_start_launcher():
			return
		state_machine.transition_to("attack", {"combo_index": 0})
		return
	if player.is_slot_just_pressed("jump") and player.is_grounded():
		state_machine.transition_to("jump")
		return

	var move_dir: Vector2 = player.get_move_input()
	if move_dir.length_squared() <= 0.01:
		state_machine.transition_to("idle")
		return

	if move_dir.x > 0.05:
		player.facing = 1
	elif move_dir.x < -0.05:
		player.facing = -1

	var speed: float = player.move_speed
	player.apply_ground_velocity(Vector2(move_dir.x * speed, move_dir.y * speed * FighterBase.Y_SPEED_RATIO))
