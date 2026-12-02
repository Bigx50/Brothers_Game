class_name PlayerFighter
extends FighterBase
## Playable brother controller integrating ProgressionManager stats, combos, specials, and pickups.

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
var mood_timer: float = 0.0

const COMBO_DECAY_SEC: float = 2.4


func _ready() -> void:
	team = "player"
	super._ready()
	add_to_group("players")
	apply_character(character_id)
	if state_machine != null:
		state_machine.setup(self)


func apply_character(next_id: String) -> void:
	character_id = next_id
	stats_resource = ProgressionManager.get_character_resource(character_id)
	effective_stats = ProgressionManager.get_effective_stats(character_id)

	max_hp = int(effective_stats["max_hp"])
	current_hp = max_hp
	move_speed = float(effective_stats["move_speed"])
	jump_velocity = stats_resource.base_jump_velocity
	special_meter = 40.0

	if visual != null:
		visual.style_id = character_id
		visual.primary_color = stats_resource.primary_color
		visual.accent_color = stats_resource.accent_color
		visual.secondary_color = stats_resource.secondary_color
		visual_pivot.scale = stats_resource.body_scale

	_emit_hud_update()


func _physics_process(delta: float) -> void:
	if combo_decay_timer > 0.0:
		combo_decay_timer -= delta
		if combo_decay_timer <= 0.0 and combo_count > 0:
			combo_count = 0
			combo_taunt_triggered = false
			CombatEventBus.combo_updated.emit(0)
	if mood_timer > 0.0:
		mood_timer -= delta
		if mood_timer <= 0.0:
			current_mood = "neutral"
			_emit_hud_update()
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
	state_machine.transition_to("special", {"attack": atk})
	return true


func try_start_grab() -> bool:
	var target: FighterBase = find_grabbable_enemy()
	if target == null:
		return false
	grabbed_target = target
	state_machine.transition_to("grab", {"target": target})
	return true


func find_grabbable_enemy() -> FighterBase:
	var reach: float = 84.0 + (stats_resource.grab_range_bonus if stats_resource != null else 0.0)
	var best: FighterBase = null
	var best_dist: float = INF
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if not (node is FighterBase):
			continue
		var enemy: FighterBase = node as FighterBase
		if enemy.is_dead or enemy.is_invulnerable() or not enemy.is_grounded():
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

	var meter_mult: float = float(effective_stats.get("meter_gain_multiplier", 1.0))
	special_meter = minf(max_special_meter, special_meter + attack.meter_gain * meter_mult)
	if not attack.is_special and pipe_uses > 0:
		pipe_uses = maxi(0, pipe_uses - 1)
	if combo_count >= 10 and not combo_taunt_triggered and stats_resource != null:
		combo_taunt_triggered = true
		set_mood("laugh", 1.4)
		CombatEventBus.callout_requested.emit(character_id, stats_resource.combo_taunt_id, "laugh", false)
	_emit_hud_update()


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
	set_mood("laugh", 1.6)
	if stats_resource != null and not stats_resource.wave_taunt_id.is_empty():
		CombatEventBus.callout_requested.emit(character_id, stats_resource.wave_taunt_id, "laugh", false)
	_emit_hud_update()


func set_mood(mood: String, duration: float) -> void:
	current_mood = mood
	mood_timer = duration
	_emit_hud_update()


func _on_hit_received(_attacker: FighterBase, attack: AttackData, _final_damage: int) -> void:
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
		state_machine.transition_to("hurt")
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
