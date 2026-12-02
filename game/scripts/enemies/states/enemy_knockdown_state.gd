class_name EnemyKnockdownState
extends FighterState
## Enemy knockdown arc, juggle landing, and KO fade-out cleanup.

var _fatal: bool = false
var _ground_timer: float = 0.0

const GROUND_RECOVER_SEC: float = 0.65
const KO_DESPAWN_SEC: float = 0.75


func enter(payload: Dictionary = {}) -> void:
	var enemy: EnemyFighter = fighter as EnemyFighter
	enemy.release_attack_token()
	_fatal = bool(payload.get("fatal", false))
	_ground_timer = 0.0
	enemy.current_pose = "knockdown"
	if enemy.z_height <= 1.0 and enemy.z_velocity <= 0.0:
		enemy.start_jump(250.0)


func physics_update(delta: float) -> void:
	fighter.apply_ground_velocity(fighter.knockback_velocity)
	fighter.knockback_velocity = fighter.knockback_velocity.move_toward(Vector2.ZERO, 580.0 * delta)
	if fighter.is_grounded():
		_ground_timer += delta
		if _fatal:
			fighter.modulate.a = clampf(1.0 - (_ground_timer / KO_DESPAWN_SEC), 0.0, 1.0)
			if _ground_timer >= KO_DESPAWN_SEC:
				fighter.queue_free()
		elif _ground_timer >= GROUND_RECOVER_SEC:
			fighter.invuln_timer = 0.4
			state_machine.transition_to("idle")
