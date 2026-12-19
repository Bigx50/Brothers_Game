class_name PlayerAttackState
extends FighterState
## Grounded multi-hit combo chain driving attack_1..4 / pipe_attack 12 FPS clips.

var _combo_index: int = 0
var _is_launcher: bool = false
var _attack: AttackData
var _elapsed: float = 0.0
var _hitbox_on: bool = false
var _next_queued: bool = false


func enter(payload: Dictionary = {}) -> void:
	var player: PlayerFighter = fighter as PlayerFighter
	_is_launcher = bool(payload.get("launcher", false))
	_elapsed = 0.0
	_hitbox_on = false
	_next_queued = false
	player.current_pose = "attack"
	player.hitbox.deactivate()

	if _is_launcher and player.launcher_attack != null:
		_attack = player.launcher_attack
		player.play_anim("attack_3", true)
		if player.cutout_rig != null:
			player.cutout_rig.set_clip("attack_launcher", 0.39, true)
		AudioManager.play_sfx("whoosh_heavy")
		return

	_combo_index = int(payload.get("combo_index", 0))
	var chain: Array[AttackData] = player.stats_resource.combo_attacks
	if chain.is_empty():
		state_machine.transition_to("idle")
		return
	_combo_index = clampi(_combo_index, 0, chain.size() - 1)
	_attack = chain[_combo_index]

	if player.pipe_uses > 0:
		player.play_anim("pipe_attack", true, "pipe_attack")
	else:
		var clip_num: int = clampi(_combo_index + 1, 1, 4)
		var rig_clip: String = _attack.attack_id if not _attack.attack_id.is_empty() else ("attack_%d" % clip_num)
		player.play_anim("attack_%d" % clip_num, true, rig_clip)


func exit() -> void:
	fighter.hitbox.deactivate()


func physics_update(delta: float) -> void:
	var player: PlayerFighter = fighter as PlayerFighter
	if _attack == null:
		state_machine.transition_to("idle")
		return

	if player.is_slot_just_pressed("special2") and player.try_start_special(2):
		return
	if player.is_slot_just_pressed("special") and player.try_start_special(1):
		return
	if not _is_launcher and player.is_slot_just_pressed("attack") and _elapsed >= _attack.windup_sec:
		_next_queued = true

	_elapsed += delta
	var active_end: float = _attack.windup_sec + _attack.active_sec
	var total_dur: float = active_end + _attack.recovery_sec

	if _elapsed >= _attack.windup_sec and _elapsed < active_end:
		if not _hitbox_on:
			_hitbox_on = true
			player.hitbox.activate(_attack, player.facing, player.get_active_reach_multiplier())
		player.apply_ground_velocity(Vector2(_attack.lunge_speed * float(player.facing), 0.0))
	else:
		if _hitbox_on:
			_hitbox_on = false
			player.hitbox.deactivate()
		player.apply_ground_velocity(Vector2.ZERO)

	if _elapsed >= total_dur:
		var chain: Array[AttackData] = player.stats_resource.combo_attacks
		if not _is_launcher and _next_queued and _combo_index + 1 < chain.size():
			state_machine.transition_to("attack", {"combo_index": _combo_index + 1})
		else:
			state_machine.transition_to("idle")
