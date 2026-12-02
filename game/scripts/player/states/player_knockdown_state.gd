class_name PlayerKnockdownState
extends FighterState
## Knockdown arc, ground bounce, and invulnerable wakeup recovery.

var _fatal: bool = false
var _ground_timer: float = 0.0
var _landed_once: bool = false

const GROUND_REST_SEC: float = 0.55
const WAKEUP_INVULN_SEC: float = 0.85


func enter(payload: Dictionary = {}) -> void:
	_fatal = bool(payload.get("fatal", false))
	_ground_timer = 0.0
	_landed_once = false
	fighter.current_pose = "knockdown"
	if fighter.z_height <= 1.0 and fighter.z_velocity <= 0.0:
		fighter.start_jump(240.0)


func physics_update(delta: float) -> void:
	fighter.apply_ground_velocity(fighter.knockback_velocity)
	fighter.knockback_velocity = fighter.knockback_velocity.move_toward(Vector2.ZERO, 620.0 * delta)

	if fighter.is_grounded():
		if not _landed_once:
			_landed_once = true
			fighter.knockback_velocity *= 0.35
		_ground_timer += delta
		if not _fatal and _ground_timer >= GROUND_REST_SEC:
			fighter.invuln_timer = WAKEUP_INVULN_SEC
			state_machine.transition_to("idle")
