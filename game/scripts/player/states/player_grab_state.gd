class_name PlayerGrabState
extends FighterState
## Grapple hold and throw state playing grab_hold and full grab_throw release animation before returning to idle.

const MAX_HOLD_SEC: float = 0.85
const THROW_ANIM_SEC: float = 0.28

var _target: FighterBase
var _hold_timer: float = 0.0
var _throwing: bool = false
var _throw_timer: float = 0.0


func enter(payload: Dictionary = {}) -> void:
	_target = payload.get("target", null) as FighterBase
	_hold_timer = 0.0
	_throwing = false
	_throw_timer = 0.0
	if _target == null or _target.is_dead:
		state_machine.transition_to("idle")
		return
	fighter.current_pose = "attack"
	fighter.facing = 1 if _target.global_position.x >= fighter.global_position.x else -1
	fighter.play_anim("grab_hold", true)
	_target.grabbed_by = fighter
	_target.hitstun_timer = MAX_HOLD_SEC
	if _target.state_machine != null:
		_target.state_machine.transition_to("hurt")


func exit() -> void:
	var player: PlayerFighter = fighter as PlayerFighter
	if _target != null and is_instance_valid(_target) and _target.grabbed_by == fighter:
		_target.release_grab()
	if player.grabbed_target != null and is_instance_valid(player.grabbed_target) and player.grabbed_target.grabbed_by == fighter:
		player.grabbed_target.release_grab()
	player.grabbed_target = null
	_target = null
	_throwing = false
	_throw_timer = 0.0


func physics_update(delta: float) -> void:
	var player: PlayerFighter = fighter as PlayerFighter
	if _throwing:
		_throw_timer -= delta
		player.apply_ground_velocity(Vector2.ZERO)
		if _throw_timer <= 0.0:
			state_machine.transition_to("idle")
		return

	if _target == null or not is_instance_valid(_target) or _target.is_dead:
		state_machine.transition_to("idle")
		return

	_hold_timer += delta
	player.apply_ground_velocity(Vector2.ZERO)
	_target.global_position = Vector2(
		player.global_position.x + 56.0 * float(player.facing),
		player.global_position.y
	)
	_target.knockback_velocity = Vector2.ZERO

	var move_dir: Vector2 = player.get_move_input()
	if move_dir.x < -0.35:
		player.facing = -1
	elif move_dir.x > 0.35:
		player.facing = 1

	var should_throw: bool = (
		player.is_slot_just_pressed("attack")
		or player.is_slot_just_pressed("grab")
		or _hold_timer >= MAX_HOLD_SEC
	)
	if should_throw:
		_throwing = true
		_throw_timer = THROW_ANIM_SEC
		player.play_anim("grab_throw", true)
		_execute_throw(player)
		_target = null


func _execute_throw(player: PlayerFighter) -> void:
	var base_throw: AttackData = player.stats_resource.grab_throw_attack
	if base_throw == null or _target == null:
		return
	var scaled_throw: AttackData = base_throw.duplicate() as AttackData
	scaled_throw.damage = int(round(float(base_throw.damage) * player.stats_resource.grab_damage_bonus))
	_target.release_grab()
	player.grabbed_target = null
	_target.global_position.x = player.global_position.x + 40.0 * float(player.facing)
	var hp_before: int = _target.current_hp
	_target.receive_hit(player, scaled_throw)
	if _target.current_hp < hp_before or _target.is_dead:
		player.on_attack_connected(_target, scaled_throw)
	if player.character_id == "phouma":
		CombatEventBus.callout_requested.emit("phouma", "phouma_taunt_02", "laugh", false)
