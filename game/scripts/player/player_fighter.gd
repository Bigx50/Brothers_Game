class_name PlayerFighter
extends FighterBase
## Playable brother controller integrating Castle Crashers live XP, level-up shockwave,
## move unlocks, permanent weapons, Elemental Martial Wisps, Egg Roll pouch, and SoR4 CutoutRig.

const WISP_SCENE: PackedScene = preload("res://characters/elemental_wisp.tscn")
const LEVEL_UP_VFX_SCENE: PackedScene = preload("res://vfx/level_up_shockwave.tscn")
const COMBO_DECAY_SEC: float = 2.4

@export var player_slot: int = 1
@export var character_id: String = "long"

var stats_resource: CharacterStatsResource
var effective_stats: Dictionary = {}
var combo_count: int = 0
var max_combo_reached: int = 0
var combo_decay_timer: float = 0.0
var combo_taunt_triggered: bool = false
var low_hp_callout_sent: bool = false
var grabbed_target: FighterBase
var current_mood: String = "neutral"
var wisp_follower: ElementalWispFollower
var launcher_attack: AttackData


func _ready() -> void:
	team = "player"
	super._ready()
	add_to_group("players")
	_build_launcher_attack()
	if expression_ctrl != null:
		expression_ctrl.mood_changed.connect(_on_mood_changed)
	ProgressionManager.progression_changed.connect(_on_progression_changed)
	apply_character(character_id)
	if state_machine != null:
		state_machine.setup(self)


func _exit_tree() -> void:
	if ProgressionManager.progression_changed.is_connected(_on_progression_changed):
		ProgressionManager.progression_changed.disconnect(_on_progression_changed)
	if is_instance_valid(wisp_follower):
		wisp_follower.queue_free()


func _build_launcher_attack() -> void:
	launcher_attack = AttackData.new()
	launcher_attack.attack_id = "rising_launcher"
	launcher_attack.damage = 16
	launcher_attack.knockback = Vector2(95.0, 0.0)
	launcher_attack.launch_z_velocity = 540.0
	launcher_attack.hitstun_sec = 0.42
	launcher_attack.hitstop_sec = 0.06
	launcher_attack.lane_tolerance = 32.0
	launcher_attack.z_min = 0.0
	launcher_attack.z_max = 150.0
	launcher_attack.hitbox_size = Vector2(118.0, 96.0)
	launcher_attack.hitbox_offset = Vector2(64.0, -96.0)
	launcher_attack.windup_sec = 0.09
	launcher_attack.active_sec = 0.14
	launcher_attack.recovery_sec = 0.16
	launcher_attack.lunge_speed = 95.0
	launcher_attack.meter_gain = 10.0
	launcher_attack.causes_knockdown = false


func apply_character(next_id: String) -> void:
	character_id = next_id
	stats_resource = ProgressionManager.get_character_resource(character_id)
	effective_stats = ProgressionManager.get_effective_stats(character_id)

	max_hp = int(effective_stats["max_hp"])
	current_hp = max_hp
	move_speed = float(effective_stats["move_speed"])
	jump_velocity = stats_resource.base_jump_velocity
	special_meter = 40.0

	load_actor_visuals(character_id)
	_sync_equipped_gear()
	if player_ring != null:
		player_ring.modulate = stats_resource.primary_color
		player_ring.visible = true

	_emit_hud_update()


func refresh_progression_stats(refill_hp: bool = false) -> void:
	if stats_resource == null:
		return
	var prev_max: int = max_hp
	effective_stats = ProgressionManager.get_effective_stats(character_id)
	max_hp = int(effective_stats["max_hp"])
	if refill_hp:
		current_hp = max_hp
	elif max_hp > prev_max:
		current_hp = mini(max_hp, current_hp + (max_hp - prev_max))
	else:
		current_hp = mini(max_hp, current_hp)
	move_speed = float(effective_stats["move_speed"])
	_sync_equipped_gear()
	_emit_hud_update()


func _sync_equipped_gear() -> void:
	var wpn: WeaponDataResource = ProgressionManager.get_equipped_weapon(character_id)
	if cutout_rig != null:
		cutout_rig.set_equipped_weapon(wpn)
	var wisp_res: ElementalWispResource = ProgressionManager.get_equipped_wisp(character_id)
	if is_instance_valid(wisp_follower):
		wisp_follower.apply_wisp(wisp_res)
	elif get_parent() != null and wisp_res != null:
		wisp_follower = WISP_SCENE.instantiate() as ElementalWispFollower
		get_parent().add_child.call_deferred(wisp_follower)
		call_deferred(&"_apply_deferred_wisp_setup")


func _apply_deferred_wisp_setup() -> void:
	if is_instance_valid(wisp_follower):
		wisp_follower.setup(self, ProgressionManager.get_equipped_wisp(character_id))


func _on_progression_changed(changed_id: String) -> void:
	if changed_id == character_id and is_inside_tree():
		refresh_progression_stats(false)


func _physics_process(delta: float) -> void:
	if combo_decay_timer > 0.0:
		combo_decay_timer -= delta
		if combo_decay_timer <= 0.0 and combo_count > 0:
			combo_count = 0
			combo_taunt_triggered = false
			CombatEventBus.combo_updated.emit(0)
	super._physics_process(delta)


func action_name(suffix: String) -> StringName:
	return StringName("p%d_%s" % [player_slot, suffix])


func get_move_input() -> Vector2:
	var dir: Vector2 = Vector2(
		Input.get_axis(action_name("left"), action_name("right")),
		Input.get_axis(action_name("up"), action_name("down"))
	)
	if dir.length() > 1.0:
		dir = dir.normalized()
	return dir


func is_slot_just_pressed(suffix: String) -> bool:
	return Input.is_action_just_pressed(action_name(suffix))


func award_live_xp(raw_amount: int) -> Dictionary:
	if raw_amount <= 0 or is_dead:
		return {"levels_gained": 0, "new_level": ProgressionManager.get_level(character_id), "unlocked_moves": []}
	var res: Dictionary = ProgressionManager.add_xp(character_id, raw_amount, true)
	if int(res["levels_gained"]) > 0:
		trigger_level_up_shockwave(int(res["new_level"]), res["unlocked_moves"] as Array)
	else:
		_emit_hud_update()
	return res


func trigger_level_up_shockwave(new_level: int, unlocked_moves: Array = []) -> void:
	refresh_progression_stats(true)
	low_hp_callout_sent = false
	set_mood("laugh", 1.8)
	spawn_floating_text(tr("ui_level_up_01"), Color(1.0, 0.88, 0.22, 1.0), 46)
	if get_parent() != null:
		var shock: LevelUpShockwaveVfx = LEVEL_UP_VFX_SCENE.instantiate() as LevelUpShockwaveVfx
		shock.global_position = global_position
		get_parent().add_child(shock)
		shock.setup(self, 270.0)
	CombatEventBus.level_up_fx_requested.emit(character_id, new_level, unlocked_moves)
	_emit_hud_update()


func try_consume_egg_roll_potion() -> bool:
	if is_dead or current_hp >= max_hp:
		return false
	if not ProgressionManager.consume_egg_roll_potion(character_id):
		return false
	var heal_amt: int = maxi(25, int(round(float(max_hp) * 0.45)))
	AudioManager.play_sfx("pickup")
	eat_egg_roll(heal_amt)
	return true


func try_start_launcher() -> bool:
	if not MoveUnlockTable.has_rising_launcher(ProgressionManager.get_level(character_id)):
		return false
	state_machine.transition_to("attack", {"launcher": true})
	return true


func try_start_special(slot_index: int) -> bool:
	if stats_resource == null:
		return false
	if slot_index == 2 and not ProgressionManager.is_second_special_unlocked(character_id):
		CombatEventBus.callout_requested.emit(character_id, "ui_special2_locked_01", "neutral", false)
		return false
	var atk: AttackData = stats_resource.special_1 if slot_index == 1 else stats_resource.special_2
	if atk == null:
		return false
	if special_meter < atk.meter_cost:
		CombatEventBus.callout_requested.emit(character_id, "ui_meter_low_01", "grit", false)
		return false
	special_meter = maxf(0.0, special_meter - atk.meter_cost)
	set_mood("grit", 1.1)
	_emit_hud_update()
	state_machine.transition_to("special", {"attack": atk, "slot_index": slot_index})
	return true


func try_start_grab() -> bool:
	var target: FighterBase = find_grabbable_enemy()
	if target == null:
		return false
	grabbed_target = target
	state_machine.transition_to("grab", {"target": target})
	return true


func find_grabbable_enemy() -> FighterBase:
	var reach: float = 92.0 + (stats_resource.grab_range_bonus if stats_resource != null else 0.0)
	var best: FighterBase = null
	var best_dist: float = INF
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if not (node is FighterBase):
			continue
		var enemy: FighterBase = node as FighterBase
		if enemy.is_dead or enemy.is_invulnerable() or not enemy.is_grounded() or enemy.is_grabbed():
			continue
		if enemy.has_method("is_grabbable") and not bool(enemy.call("is_grabbable")):
			continue
		var dy: float = absf(enemy.global_position.y - global_position.y)
		var dx: float = absf(enemy.global_position.x - global_position.x)
		if dy <= 30.0 and dx <= reach and dx < best_dist:
			best = enemy
			best_dist = dx
	return best


func get_active_reach_multiplier() -> float:
	var base_reach: float = stats_resource.reach_multiplier if stats_resource != null else 1.0
	base_reach += float(effective_stats.get("reach_bonus", 0.0))
	if pipe_uses > 0:
		return base_reach * 1.32
	return base_reach


func calculate_outgoing_damage(attack: AttackData) -> int:
	var mult: float = float(effective_stats.get("damage_multiplier", 1.0))
	if attack.is_special:
		mult *= float(effective_stats.get("special_multiplier", 1.0))
	elif pipe_uses > 0:
		mult *= 1.25
	return maxi(1, int(round(float(attack.damage) * mult)))


func calculate_incoming_damage(raw_damage: int) -> int:
	var mit: float = float(effective_stats.get("defense_mitigation", 0.0))
	return maxi(1, int(round(float(raw_damage) * (1.0 - mit))))


func on_attack_connected(defender: FighterBase, attack: AttackData) -> void:
	super.on_attack_connected(defender, attack)
	combo_count += 1
	max_combo_reached = maxi(max_combo_reached, combo_count)
	combo_decay_timer = COMBO_DECAY_SEC
	CombatEventBus.combo_updated.emit(combo_count)

	# Castle Crashers live per-hit XP tick!
	var hit_xp: int = 3 if attack.is_special else (2 if attack.causes_knockdown else 1)
	award_live_xp(hit_xp)

	# Equipped Troll-Root Club quake proc or Lv 8 Elemental Combo Finisher AoE splash
	var wpn: WeaponDataResource = ProgressionManager.get_equipped_weapon(character_id)
	if attack.causes_knockdown and not attack.is_special:
		if wpn.element_proc == "quake":
			_anim_spawn_ground_crack()
		if MoveUnlockTable.has_elemental_finisher(ProgressionManager.get_level(character_id)):
			_trigger_elemental_finisher_splash(defender)

	var meter_mult: float = float(effective_stats.get("meter_gain_multiplier", 1.0))
	special_meter = minf(max_special_meter, special_meter + attack.meter_gain * meter_mult)
	if not attack.is_special and pipe_uses > 0:
		pipe_uses = maxi(0, pipe_uses - 1)
	if combo_count >= 10 and not combo_taunt_triggered and stats_resource != null:
		combo_taunt_triggered = true
		set_mood("laugh", 1.4)
		CombatEventBus.callout_requested.emit(character_id, stats_resource.combo_taunt_id, "laugh", false)
	_emit_hud_update()


func _trigger_elemental_finisher_splash(primary_target: FighterBase) -> void:
	if get_tree() == null:
		return
	var spi: int = int(effective_stats.get("spi", 5))
	var splash_atk: AttackData = AttackData.new()
	splash_atk.attack_id = "elemental_finisher_splash"
	splash_atk.damage = 6 + spi
	splash_atk.knockback = Vector2(210.0, 0.0)
	splash_atk.launch_z_velocity = 220.0
	splash_atk.hitstun_sec = 0.25
	splash_atk.hitstop_sec = 0.03
	splash_atk.causes_knockdown = true
	splash_atk.is_special = true
	AudioManager.play_sfx("special_burst", 0.08)
	var origin: Vector2 = primary_target.global_position if primary_target != null else global_position
	spawn_hit_spark(origin + Vector2(0.0, -90.0), true)
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if not (node is FighterBase) or node == primary_target:
			continue
		var enemy: FighterBase = node as FighterBase
		if enemy.is_dead:
			continue
		var dx: float = absf(enemy.global_position.x - origin.x)
		var dy: float = absf(enemy.global_position.y - origin.y)
		if dx <= 170.0 and dy <= 44.0 and enemy.z_height <= 120.0:
			enemy.receive_hit(self, splash_atk)


func eat_egg_roll(heal_amount: int) -> void:
	heal(heal_amount)
	low_hp_callout_sent = float(current_hp) / float(max_hp) <= 0.25
	set_mood("laugh", 1.4)
	if stats_resource != null and not stats_resource.food_callout_id.is_empty():
		CombatEventBus.callout_requested.emit(character_id, stats_resource.food_callout_id, "laugh", false)
	_emit_hud_update()


func pickup_pipe(uses: int) -> void:
	pipe_uses = uses
	set_mood("grit", 1.1)
	if stats_resource != null and not stats_resource.pipe_taunt_id.is_empty():
		CombatEventBus.callout_requested.emit(character_id, stats_resource.pipe_taunt_id, "laugh", false)
	_emit_hud_update()


func celebrate_wave_clear() -> void:
	var wisp_heal: int = int(effective_stats.get("wave_clear_heal", 0))
	if wisp_heal > 0 and current_hp < max_hp:
		heal(wisp_heal)
	set_mood("laugh", 1.6)
	if stats_resource != null and not stats_resource.wave_taunt_id.is_empty():
		CombatEventBus.callout_requested.emit(character_id, stats_resource.wave_taunt_id, "laugh", false)
	_emit_hud_update()


func set_mood(mood: String, duration: float) -> void:
	current_mood = mood
	if expression_ctrl != null:
		expression_ctrl.set_mood(mood, duration)
	_emit_hud_update()


func _on_mood_changed(new_mood: String) -> void:
	current_mood = new_mood
	_emit_hud_update()


func _on_hit_received(_attacker: FighterBase, attack: AttackData, _final_damage: int) -> void:
	if grabbed_target != null and is_instance_valid(grabbed_target) and grabbed_target.grabbed_by == self:
		grabbed_target.release_grab()
	grabbed_target = null
	hitbox.deactivate()
	set_mood("hurt", 1.0)
	if current_hp <= 0:
		is_dead = true
		state_machine.transition_to("knockdown", {"fatal": true})
		defeated.emit(self)
		CombatEventBus.player_defeated.emit()
		_emit_hud_update()
		return
	if float(current_hp) / float(max_hp) <= 0.25 and not low_hp_callout_sent:
		low_hp_callout_sent = true
		CombatEventBus.callout_requested.emit(character_id, "all_lowhp_01", "hurt", false)
	if attack.causes_knockdown or not is_grounded():
		if stats_resource != null and not stats_resource.hurt_callout_id.is_empty():
			CombatEventBus.callout_requested.emit(character_id, stats_resource.hurt_callout_id, "hurt", false)
		state_machine.transition_to("knockdown", {"fatal": false})
	else:
		hitstun_timer = attack.hitstun_sec
		invuln_timer = maxf(invuln_timer, 0.18)
		state_machine.transition_to("hurt")
	_emit_hud_update()


func refresh_hud_only() -> void:
	_emit_hud_update()


func _emit_hud_update() -> void:
	CombatEventBus.player_hud_updated.emit(
		character_id,
		current_hp,
		max_hp,
		special_meter,
		max_special_meter,
		pipe_uses,
		current_mood
	)
