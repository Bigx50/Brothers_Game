class_name EnemyIdleState
extends FighterState
## Brief decision state playing 12 FPS idle before routing to approach or flank.

var _think_timer: float = 0.0


func enter(_payload: Dictionary = {}) -> void:
	fighter.current_pose = "idle"
	fighter.velocity = Vector2.ZERO
	fighter.play_anim("idle")
	_think_timer = randf_range(0.22, 0.38)


func physics_update(delta: float) -> void:
	if fighter.is_grabbed():
		state_machine.transition_to("hurt")
		return
	var enemy: EnemyFighter = fighter as EnemyFighter
	if enemy.target_player == null or enemy.target_player.is_dead:
		return
	enemy.face_target()
	_think_timer -= delta
	if _think_timer > 0.0:
		return
	if enemy.attack_cooldown_timer <= 0.0 and enemy.request_attack_token():
		state_machine.transition_to("approach")
	else:
		state_machine.transition_to("flank")
