class_name PlayerKnockdownState
extends FighterState
## Knockdown arc with snappy ground bounce -> knockdown_ground -> getup with blinking i-frames.

var _fatal: bool = false
var _ground_timer: float = 0.0
var _bounced_once: bool = false
var _settled: bool = false
var _getting_up: bool = false

const GROUND_REST_SEC: float = 0.45
const GETUP_SEC: float = 0.34
const WAKEUP_INVULN_SEC: float = 0.95


func enter(payload: Dictionary = {}) -> void:
	_fatal = bool(payload.get("fatal", false))
	_ground_timer = 0.0
	_bounced_once = false
	_settled = false
	_getting_up = false
	fighter.current_pose = "knockdown"
	if not _fatal:
		fighter.invuln_timer = maxf(fighter.invuln_timer, 1.45)
	fighter.play_anim("knockdown_air", true)
	if fighter.z_height <= 1.0 and fighter.z_velocity <= 0.0:
		fighter.start_jump(250.0, false)


func physics_update(delta: float) -> void:
	fighter.apply_ground_velocity(fighter.knockback_velocity)
	fighter.knockback_velocity = fighter.knockback_velocity.move_toward(Vector2.ZERO, 600.0 * delta)

	if fighter.is_grounded():
		if not _bounced_once:
			_bounced_once = true
			fighter.knockback_velocity *= 0.55
			fighter.z_velocity = 175.0
			fighter.z_height = 2.0
			return
		if not _settled:
			_settled = true
			fighter.knockback_velocity *= 0.25
			fighter.play_anim("knockdown_ground", true)
			if not _fatal:
				fighter.invuln_timer = maxf(fighter.invuln_timer, GROUND_REST_SEC + GETUP_SEC)
		_ground_timer += delta
		if not _fatal and not _getting_up and _ground_timer >= GROUND_REST_SEC:
			_getting_up = true
			fighter.invuln_timer = maxf(fighter.invuln_timer, WAKEUP_INVULN_SEC)
			fighter.play_anim("getup", true)
		elif not _fatal and _getting_up and _ground_timer >= GROUND_REST_SEC + GETUP_SEC:
			state_machine.transition_to("idle")
