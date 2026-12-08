class_name EnemyKnockdownState
extends FighterState
## Enemy knockdown arc with snappy ground bounce -> getup or defeat_poof swirling leaf dissolve.

var _fatal: bool = false
var _ground_timer: float = 0.0
var _bounced_once: bool = false
var _poof_started: bool = false
var _getting_up: bool = false

const GROUND_RECOVER_SEC: float = 0.52
const GETUP_SEC: float = 0.34
const KO_DESPAWN_SEC: float = 0.42


func enter(payload: Dictionary = {}) -> void:
	var enemy: EnemyFighter = fighter as EnemyFighter
	enemy.release_attack_token()
	enemy.set_telegraph(0.0)
	_fatal = bool(payload.get("fatal", false))
	_ground_timer = 0.0
	_bounced_once = false
	_poof_started = false
	_getting_up = false
	enemy.current_pose = "knockdown"
	enemy.play_anim("knockdown_air", true)
	if enemy.z_height <= 1.0 and enemy.z_velocity <= 0.0:
		enemy.start_jump(255.0, false)


func physics_update(delta: float) -> void:
	fighter.apply_ground_velocity(fighter.knockback_velocity)
	fighter.knockback_velocity = fighter.knockback_velocity.move_toward(Vector2.ZERO, 560.0 * delta)
	if fighter.is_grounded():
		if not _bounced_once:
			_bounced_once = true
			fighter.knockback_velocity *= 0.5
			fighter.z_velocity = 165.0
			fighter.z_height = 2.0
			return
		_ground_timer += delta
		if _fatal:
			if not _poof_started:
				_poof_started = true
				fighter.play_anim("defeat_poof", true)
			if _ground_timer >= KO_DESPAWN_SEC:
				fighter.queue_free()
		elif not _getting_up and _ground_timer >= GROUND_RECOVER_SEC:
			_getting_up = true
			fighter.invuln_timer = 0.45
			if fighter.anim_player != null and fighter.anim_player.has_animation(&"getup"):
				fighter.play_anim("getup", true)
		elif _getting_up and _ground_timer >= GROUND_RECOVER_SEC + GETUP_SEC:
			state_machine.transition_to("idle")
