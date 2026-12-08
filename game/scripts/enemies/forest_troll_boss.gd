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
	club_slam_attack = AttackData.new()
	club_slam_attack.attack_id = "attack_club_slam"
	club_slam_attack.damage = 26
	club_slam_attack.knockback = Vector2(360.0, 0.0)
	club_slam_attack.launch_z_velocity = 320.0
	club_slam_attack.hitstun_sec = 0.38
	club_slam_attack.hitstop_sec = 0.085
	club_slam_attack.lane_tolerance = 44.0
	club_slam_attack.z_min = 0.0
	club_slam_attack.z_max = 140.0
	club_slam_attack.hitbox_size = Vector2(210.0, 88.0)
	club_slam_attack.hitbox_offset = Vector2(106.0, -96.0)
	club_slam_attack.windup_sec = 4.0 / 12.0  # 0.333s >= 0.30s telegraph lead
	club_slam_attack.active_sec = 2.0 / 12.0
	club_slam_attack.recovery_sec = 3.0 / 12.0
	club_slam_attack.lunge_speed = 60.0
	club_slam_attack.causes_knockdown = true

	club_sweep_attack = AttackData.new()
	club_sweep_attack.attack_id = "attack_club_sweep"
	club_sweep_attack.damage = 20
	club_sweep_attack.knockback = Vector2(340.0, 0.0)
	club_sweep_attack.launch_z_velocity = 180.0
	club_sweep_attack.hitstun_sec = 0.32
	club_sweep_attack.hitstop_sec = 0.07
	club_sweep_attack.lane_tolerance = 42.0
	club_sweep_attack.z_min = 0.0
	club_sweep_attack.z_max = 145.0
	club_sweep_attack.hitbox_size = Vector2(230.0, 84.0)
	club_sweep_attack.hitbox_offset = Vector2(110.0, -110.0)
	club_sweep_attack.windup_sec = 3.0 / 12.0
	club_sweep_attack.active_sec = 2.0 / 12.0
	club_sweep_attack.recovery_sec = 2.0 / 12.0
	club_sweep_attack.lunge_speed = 90.0
	club_sweep_attack.causes_knockdown = false

	bull_charge_attack = AttackData.new()
	bull_charge_attack.attack_id = "attack_bull_charge"
	bull_charge_attack.damage = 28
	bull_charge_attack.knockback = Vector2(440.0, 0.0)
	bull_charge_attack.launch_z_velocity = 360.0
	bull_charge_attack.hitstun_sec = 0.42
	bull_charge_attack.hitstop_sec = 0.09
	bull_charge_attack.lane_tolerance = 38.0
	bull_charge_attack.z_min = 0.0
	bull_charge_attack.z_max = 150.0
	bull_charge_attack.hitbox_size = Vector2(180.0, 84.0)
	bull_charge_attack.hitbox_offset = Vector2(88.0, -104.0)
	bull_charge_attack.windup_sec = 4.0 / 12.0
	bull_charge_attack.active_sec = 4.0 / 12.0
	bull_charge_attack.recovery_sec = 2.0 / 12.0
	bull_charge_attack.lunge_speed = 520.0
	bull_charge_attack.causes_knockdown = true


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
