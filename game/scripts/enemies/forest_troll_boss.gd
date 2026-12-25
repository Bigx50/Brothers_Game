class_name ForestTrollBoss
extends EnemyFighter
## Stage 1 Bamboo Hollow Boss with full 5-move choreography, dizzy punish window, and 50% enrage.

var enraged: bool = false
var is_dizzy: bool = false
var last_telegraph_lead_sec: float = 0.0
var _intro_played: bool = false
var _attack_cycle: int = 0

var club_slam_attack: AttackData
var club_sweep_attack: AttackData
var bull_charge_attack: AttackData


func _ready() -> void:
	actor_id = "forest_troll"
	if archetype == null:
		archetype = load("res://data/enemies/forest_troll.tres") as EnemyArchetypeResource
	_init_boss_attacks()
	super._ready()
	add_to_group("bosses")
	_emit_boss_hud(true)


func _init_boss_attacks() -> void:
	assert(archetype != null, "ForestTrollBoss requires forest_troll.tres archetype")
	club_slam_attack = archetype.primary_attack
	club_sweep_attack = archetype.secondary_attack
	bull_charge_attack = archetype.tertiary_attack
	assert(club_slam_attack != null and club_sweep_attack != null and bull_charge_attack != null, "forest_troll.tres must define primary, secondary, and tertiary attacks")


func start_boss_intro() -> void:
	if _intro_played:
		return
	_intro_played = true
	if state_machine != null and state_machine.has_node("Intro"):
		state_machine.transition_to("intro")
	else:
		play_intro_callout()


func play_intro_callout() -> void:
	CombatEventBus.callout_requested.emit("troll", "troll_intro_01", "grit", true)
	_emit_boss_hud(true)


func is_grabbable() -> bool:
	return is_dizzy


func choose_next_attack() -> AttackData:
	var moves: Array[AttackData] = [club_slam_attack, club_sweep_attack, bull_charge_attack]
	var chosen: AttackData = moves[_attack_cycle % moves.size()]
	_attack_cycle += 1
	return chosen


func get_cadence_multiplier() -> float:
	return 1.15 if enraged else 1.0


func _on_hit_received(attacker: FighterBase, attack: AttackData, _final_damage: int) -> void:
	hitbox.deactivate()
	set_telegraph(0.0)

	if current_hp <= 0:
		is_dead = true
		is_dizzy = false
		release_grab()
		if not _reward_emitted and archetype != null:
			_reward_emitted = true
			CombatEventBus.enemy_defeated.emit(archetype.xp_reward, archetype.score_reward)
			_spawn_boss_loot()
		_emit_boss_hud(false)
		state_machine.transition_to("defeat")
		defeated.emit(self)
		return

	# Trigger 50% HP enrage once
	if not enraged and float(current_hp) <= float(max_hp) * 0.5:
		enraged = true
		release_grab()
		move_speed = archetype.move_speed * 1.15
		if anim_player != null:
			anim_player.speed_scale = 1.15
		_emit_boss_hud(true)
		state_machine.transition_to("enrage")
		return

	# Preserve 2.0s dizzy/grabbable punish window across light combo hits so players can complete combos or throw
	if is_dizzy and not attack.is_special and not attack.causes_knockdown and attack.launch_z_velocity <= 0.0:
		play_anim("hurt_armor", true)
		_emit_boss_hud(true)
		return

	# Super-armor flinch (hurt_armor) on light non-finisher hits unless dizzy
	var super_armored: bool = (
		not is_dizzy
		and not attack.is_special
		and not attack.causes_knockdown
	)
	if super_armored:
		if state_machine != null and state_machine.current_state_name != "attack":
			play_anim("hurt_armor", true)
		_emit_boss_hud(true)
		return

	is_dizzy = false
	hitstun_timer = attack.hitstun_sec
	state_machine.transition_to("hurt")
	_emit_boss_hud(true)


func _emit_boss_hud(visible_state: bool) -> void:
	var name_id: String = archetype.display_name_id if archetype != null else "ui_hud_boss_troll_01"
	CombatEventBus.boss_hud_updated.emit(visible_state, name_id, current_hp, max_hp)


func _spawn_boss_loot() -> void:
	if get_parent() == null:
		return
	var lo: float = stage_min_x + 24.0
	var hi: float = stage_max_x - 24.0
	for i: int in range(6):
		var coin: GoldCoinPickup = GOLD_COIN_SCENE.instantiate() as GoldCoinPickup
		coin.global_position = Vector2(clampf(global_position.x, lo, hi), clampf(global_position.y, lane_min_y, lane_max_y))
		get_parent().add_child(coin)
		var ang: float = (float(i) / 6.0) * TAU
		coin.setup(15, Vector2(cos(ang) * 145.0, sin(ang) * 48.0), lo, hi)
	var owner_id: String = target_player.character_id if (target_player != null and is_instance_valid(target_player)) else GameManager.selected_character_id
	if not ProgressionManager.has_weapon(owner_id, "troll_root_club") and not _has_pending_weapon_drop("troll_root_club"):
		var wdrop: WeaponPickup = WEAPON_DROP_SCENE.instantiate() as WeaponPickup
		wdrop.weapon_id = "troll_root_club"
		wdrop.global_position = Vector2(clampf(global_position.x - 48.0, lo, hi), clampf(global_position.y + 12.0, lane_min_y, lane_max_y))
		get_parent().add_child(wdrop)
