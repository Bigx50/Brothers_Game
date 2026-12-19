class_name Stage01BambooHollow
extends Node2D
## Stage 1: Bamboo Hollow (4-Zone Hmong Highland Path) with WaveLock zones, 3 minions, props, and Forest Troll Boss.

const BROTHER_SCENE: PackedScene = preload("res://characters/brother_base.tscn")
const STALKER_SCENE: PackedScene = preload("res://enemies/bamboo_stalker.tscn")
const BOAR_SCENE: PackedScene = preload("res://enemies/boar_bruiser.tscn")
const IMP_SCENE: PackedScene = preload("res://enemies/sling_imp.tscn")
const TROLL_SCENE: PackedScene = preload("res://enemies/bosses/forest_troll_boss.tscn")
const KAWM_SCENE: PackedScene = preload("res://art/props/stage_01/prop_kawm_basket.tscn")
const CRATE_SCENE: PackedScene = preload("res://art/props/stage_01/prop_wood_crate.tscn")
const HAZARD_BAMBOO_SCENE: PackedScene = preload("res://art/props/stage_01/hazard_falling_bamboo.tscn")
const HAZARD_LOG_SCENE: PackedScene = preload("res://art/props/stage_01/hazard_rolling_log.tscn")

const STAGE_WIDTH: float = 5440.0
const VIEWPORT_HALF_W: float = 960.0
const LANE_MIN_Y: float = 620.0
const LANE_MAX_Y: float = 955.0

var player: PlayerFighter
var elapsed_time: float = 0.0
var stage_score: int = 0
var stage_xp_earned: int = 0
var waves_cleared: int = 0
var _current_zone_index: int = -1
var _zone_locked: bool = false
var _zone_min_x: float = 80.0
var _zone_max_x: float = STAGE_WIDTH - 80.0
var _stage_finished: bool = false
var _clear_transition_timer: float = -1.0
var _pending_summary: Dictionary = {}
var _stage_start_level: int = 1
var _stage_start_xp: int = 0
var _active_wave_enemies: Array[EnemyFighter] = []
var _zones: Array[Dictionary] = []
var _flash_light_energy: float = 0.0
var _light_time: float = 0.0

@onready var y_sort_entities: Node2D = $YSortEntities
@onready var token_manager: AttackTokenManager = $AttackTokenManager
@onready var stage_camera: StageCamera = $StageCamera
@onready var shrine_light: PointLight2D = get_node_or_null("StageLighting/SpiritMarkerLanternLight") as PointLight2D
@onready var gate_light: PointLight2D = get_node_or_null("StageLighting/VillageGateHearthLight") as PointLight2D
@onready var combat_flash_light: PointLight2D = get_node_or_null("StageLighting/CombatFlashLight") as PointLight2D


func _ready() -> void:
	GameManager.ensure_translations_loaded()
	AudioManager.play_bgm("stage_01")
	_setup_zones()
	_spawn_player()
	CombatEventBus.enemy_defeated.connect(_on_enemy_defeated)
	CombatEventBus.special_cutin_requested.connect(_on_special_light_pulse)
	CombatEventBus.level_up_fx_requested.connect(_on_level_up_light_pulse)
	CombatEventBus.screen_shake_requested.connect(_on_shake_light_pulse)
	CombatEventBus.wave_banner_requested.emit("ui_stage1_name_01")
	_play_stage_intro()


func _exit_tree() -> void:
	if CombatEventBus.enemy_defeated.is_connected(_on_enemy_defeated):
		CombatEventBus.enemy_defeated.disconnect(_on_enemy_defeated)
	if CombatEventBus.special_cutin_requested.is_connected(_on_special_light_pulse):
		CombatEventBus.special_cutin_requested.disconnect(_on_special_light_pulse)
	if CombatEventBus.level_up_fx_requested.is_connected(_on_level_up_light_pulse):
		CombatEventBus.level_up_fx_requested.disconnect(_on_level_up_light_pulse)
	if CombatEventBus.screen_shake_requested.is_connected(_on_shake_light_pulse):
		CombatEventBus.screen_shake_requested.disconnect(_on_shake_light_pulse)


func _setup_zones() -> void:
	_zones = [
		{
			"name": "Zone 1: Village Trail",
			"trigger_x": 360.0,
			"lock_min_x": 80.0,
			"lock_max_x": 1520.0,
			"is_boss": false,
			"spawns": [
				{"scene": STALKER_SCENE, "x": 1220.0, "y": 720.0},
				{"scene": STALKER_SCENE, "x": 1380.0, "y": 830.0},
				{"scene": STALKER_SCENE, "x": 1440.0, "y": 670.0},
			],
			"props": [
				{"scene": KAWM_SCENE, "drop": "pipe", "x": 860.0, "y": 760.0},
			],
		},
		{
			"name": "Zone 2: Bamboo Bend",
			"trigger_x": 1620.0,
			"lock_min_x": 1380.0,
			"lock_max_x": 2860.0,
			"is_boss": false,
			"spawns": [
				{"scene": STALKER_SCENE, "x": 2520.0, "y": 690.0},
				{"scene": BOAR_SCENE, "x": 2700.0, "y": 790.0},
				{"scene": IMP_SCENE, "x": 2780.0, "y": 890.0},
				{"scene": STALKER_SCENE, "x": 1460.0, "y": 850.0},
			],
			"props": [
				{"scene": CRATE_SCENE, "drop": "egg_roll", "x": 2120.0, "y": 730.0},
			],
		},
		{
			"name": "Zone 3: Creek Bridge",
			"trigger_x": 2980.0,
			"lock_min_x": 2720.0,
			"lock_max_x": 4200.0,
			"is_boss": false,
			"spawns": [
				{"scene": STALKER_SCENE, "x": 3880.0, "y": 680.0},
				{"scene": BOAR_SCENE, "x": 4020.0, "y": 780.0},
				{"scene": BOAR_SCENE, "x": 2800.0, "y": 840.0},
				{"scene": IMP_SCENE, "x": 4100.0, "y": 880.0},
				{"scene": STALKER_SCENE, "x": 3950.0, "y": 740.0},
			],
			"props": [
				{"scene": KAWM_SCENE, "drop": "egg_roll", "x": 3480.0, "y": 710.0},
				{"scene": CRATE_SCENE, "drop": "pipe", "x": 3620.0, "y": 880.0},
			],
		},
		{
			"name": "Zone 4: Troll Clearing",
			"trigger_x": 4280.0,
			"lock_min_x": 3920.0,
			"lock_max_x": 5360.0,
			"is_boss": true,
			"spawns": [
				{"scene": STALKER_SCENE, "x": 4040.0, "y": 700.0},
				{"scene": IMP_SCENE, "x": 5240.0, "y": 870.0},
			],
			"props": [
				{"scene": KAWM_SCENE, "drop": "egg_roll", "x": 4620.0, "y": 900.0},
			],
		},
	]


func _spawn_player() -> void:
	player = BROTHER_SCENE.instantiate() as PlayerFighter
	player.character_id = GameManager.selected_character_id
	_stage_start_level = ProgressionManager.get_level(player.character_id)
	_stage_start_xp = ProgressionManager.get_xp(player.character_id)
	player.global_position = Vector2(280.0, 770.0)
	player.lane_min_y = LANE_MIN_Y
	player.lane_max_y = LANE_MAX_Y
	player.stage_min_x = 80.0
	player.stage_max_x = STAGE_WIDTH - 80.0
	y_sort_entities.add_child(player)
	stage_camera.global_position = Vector2(VIEWPORT_HALF_W, 540.0)


func _play_stage_intro() -> void:
	CombatEventBus.callout_requested.emit(player.character_id, "all_battlecry_01", "grit", true)
	CombatEventBus.go_arrow_toggled.emit(false)


func _physics_process(delta: float) -> void:
	if _stage_finished:
		if _clear_transition_timer > 0.0:
			_clear_transition_timer -= delta
			if _clear_transition_timer <= 0.0:
				_clear_transition_timer = -1.0
				GameManager.go_to_results(_pending_summary)
		return
	if player == null:
		return
	elapsed_time += delta
	_update_stage_lighting(delta)
	_update_camera(delta)
	_check_zone_progression()


func _update_stage_lighting(delta: float) -> void:
	_light_time += delta
	if shrine_light != null:
		shrine_light.energy = 0.74 + sin(_light_time * 5.2) * 0.08 + sin(_light_time * 11.7) * 0.04
	if gate_light != null:
		gate_light.energy = 0.66 + sin(_light_time * 3.8 + 1.1) * 0.06
	if combat_flash_light != null and _flash_light_energy > 0.0:
		_flash_light_energy = move_toward(_flash_light_energy, 0.0, delta * 3.4)
		combat_flash_light.energy = _flash_light_energy


func _trigger_combat_light(world_pos: Vector2, tint: Color, peak_energy: float) -> void:
	if combat_flash_light == null:
		return
	combat_flash_light.global_position = world_pos + Vector2(0.0, -70.0)
	combat_flash_light.color = tint
	_flash_light_energy = maxf(_flash_light_energy, peak_energy)
	combat_flash_light.energy = _flash_light_energy


func _on_special_light_pulse(char_id: String, _line_id: String) -> void:
	if player == null or not is_instance_valid(player):
		return
	var res: CharacterStatsResource = ProgressionManager.get_character_resource(char_id)
	var tint: Color = res.primary_color if res != null else Color(1.0, 0.86, 0.32, 1.0)
	_trigger_combat_light(player.global_position, tint.lightened(0.25), 1.35)


func _on_level_up_light_pulse(_char_id: String, _new_level: int, _unlocked_moves: Array) -> void:
	if player != null and is_instance_valid(player):
		_trigger_combat_light(player.global_position, Color(1.0, 0.92, 0.42, 1.0), 1.65)


func _on_shake_light_pulse(intensity: float, _duration: float) -> void:
	if intensity >= 9.0 and player != null and is_instance_valid(player):
		_trigger_combat_light(player.global_position + Vector2(80.0, 0.0), Color(1.0, 0.68, 0.34, 1.0), 1.05)


func _update_camera(delta: float) -> void:
	var min_cam_x: float = VIEWPORT_HALF_W
	var max_cam_x: float = STAGE_WIDTH - VIEWPORT_HALF_W
	if _zone_locked:
		min_cam_x = clampf(_zone_min_x + VIEWPORT_HALF_W - 80.0, VIEWPORT_HALF_W, STAGE_WIDTH - VIEWPORT_HALF_W)
		max_cam_x = clampf(_zone_max_x - VIEWPORT_HALF_W + 80.0, min_cam_x, STAGE_WIDTH - VIEWPORT_HALF_W)
	var target_x: float = clampf(player.global_position.x + 140.0, min_cam_x, max_cam_x)
	stage_camera.global_position.x = lerpf(stage_camera.global_position.x, target_x, clampf(delta * 6.5, 0.0, 1.0))


func _check_zone_progression() -> void:
	if not _zone_locked:
		var next_idx: int = _current_zone_index + 1
		if next_idx < _zones.size():
			var next_zone: Dictionary = _zones[next_idx]
			if player.global_position.x >= float(next_zone["trigger_x"]):
				_start_zone(next_idx)
		return

	var remaining: Array[EnemyFighter] = []
	for enemy: EnemyFighter in _active_wave_enemies:
		if is_instance_valid(enemy) and not enemy.is_dead:
			remaining.append(enemy)
	_active_wave_enemies = remaining

	if _active_wave_enemies.is_empty():
		_complete_active_zone()


func _start_zone(zone_idx: int) -> void:
	_current_zone_index = zone_idx
	_zone_locked = true
	var zone: Dictionary = _zones[zone_idx]
	_zone_min_x = float(zone["lock_min_x"])
	_zone_max_x = float(zone["lock_max_x"])
	player.stage_min_x = _zone_min_x
	player.stage_max_x = _zone_max_x
	CombatEventBus.go_arrow_toggled.emit(false)

	var props: Array = zone["props"] as Array
	for p_var: Variant in props:
		var p_def: Dictionary = p_var as Dictionary
		var prop_scene: PackedScene = p_def["scene"] as PackedScene
		var prop: BreakableProp = prop_scene.instantiate() as BreakableProp
		prop.drop_type = String(p_def["drop"])
		prop.global_position = Vector2(float(p_def["x"]), float(p_def["y"]))
		y_sort_entities.add_child(prop)

	var spawns: Array = zone["spawns"] as Array
	for s_var: Variant in spawns:
		var s_def: Dictionary = s_var as Dictionary
		var e_scene: PackedScene = s_def["scene"] as PackedScene
		var enemy: EnemyFighter = e_scene.instantiate() as EnemyFighter
		enemy.token_manager = token_manager
		enemy.target_player = player
		enemy.global_position = Vector2(float(s_def["x"]), float(s_def["y"]))
		enemy.lane_min_y = LANE_MIN_Y
		enemy.lane_max_y = LANE_MAX_Y
		enemy.stage_min_x = _zone_min_x
		enemy.stage_max_x = _zone_max_x
		y_sort_entities.add_child(enemy)
		_active_wave_enemies.append(enemy)

	if zone_idx == 1:
		var bamboo_hazard: HazardFallingBamboo = HAZARD_BAMBOO_SCENE.instantiate() as HazardFallingBamboo
		bamboo_hazard.global_position = Vector2(2040.0, 815.0)
		y_sort_entities.add_child(bamboo_hazard)
	elif zone_idx == 2:
		var log_hazard: HazardRollingLog = HAZARD_LOG_SCENE.instantiate() as HazardRollingLog
		log_hazard.min_x = 2780.0
		log_hazard.max_x = 3880.0
		log_hazard.global_position = Vector2(3860.0, 805.0)
		y_sort_entities.add_child(log_hazard)

	if bool(zone["is_boss"]):
		_clear_stage_hazards_and_projectiles()
		AudioManager.play_bgm("boss_troll")
		var boss: ForestTrollBoss = TROLL_SCENE.instantiate() as ForestTrollBoss
		boss.token_manager = token_manager
		boss.target_player = player
		boss.global_position = Vector2(4960.0, 770.0)
		boss.lane_min_y = LANE_MIN_Y
		boss.lane_max_y = LANE_MAX_Y
		boss.stage_min_x = _zone_min_x
		boss.stage_max_x = _zone_max_x
		y_sort_entities.add_child(boss)
		_active_wave_enemies.append(boss)
		boss.start_boss_intro()


func _complete_active_zone() -> void:
	_zone_locked = false
	waves_cleared += 1
	player.stage_min_x = 80.0
	player.stage_max_x = STAGE_WIDTH - 80.0
	var zone: Dictionary = _zones[_current_zone_index]

	if bool(zone["is_boss"]):
		_finish_stage()
		return

	CombatEventBus.wave_banner_requested.emit("ui_wave_clear_01")
	CombatEventBus.go_arrow_toggled.emit(true)
	player.celebrate_wave_clear()


func build_stage_summary(clear_bonus_xp: int = 35) -> Dictionary:
	var health_bonus: int = player.current_hp * 15
	var wave_bonus: int = waves_cleared * 500
	var total_score: int = stage_score + health_bonus + wave_bonus
	var end_level: int = ProgressionManager.get_level(player.character_id)
	var total_levels_gained: int = maxi(0, end_level - _stage_start_level)
	var total_xp_earned: int = maxi(stage_xp_earned + clear_bonus_xp, ProgressionManager.get_xp(player.character_id) - _stage_start_xp)
	return {
		"character_id": player.character_id,
		"clear_time_sec": elapsed_time,
		"max_combo": player.max_combo_reached,
		"health_bonus": health_bonus,
		"wave_bonus": wave_bonus,
		"total_score": total_score,
		"xp_earned": total_xp_earned,
		"levels_gained": total_levels_gained,
		"new_level": end_level,
		"unlocked_second_special": _stage_start_level < ProgressionManager.level_curve.second_special_unlock_level and end_level >= ProgressionManager.level_curve.second_special_unlock_level,
	}


func _clear_stage_hazards_and_projectiles() -> void:
	for haz: Node in get_tree().get_nodes_in_group("stage_hazards"):
		if is_instance_valid(haz):
			haz.queue_free()
	for child: Node in y_sort_entities.get_children():
		if child is ForestStoneProjectile and is_instance_valid(child):
			child.queue_free()


func _finish_stage() -> void:
	_stage_finished = true
	CombatEventBus.boss_hud_updated.emit(false, "", 0, 1)
	AudioManager.play_bgm("title_shop")
	_clear_stage_hazards_and_projectiles()
	if player != null and is_instance_valid(player):
		player.invuln_timer = 10.0
		for child: Node in y_sort_entities.get_children():
			if child is WeaponPickup and is_instance_valid(child):
				(child as WeaponPickup).collect_for(player)
			elif child is GoldCoinPickup and is_instance_valid(child):
				(child as GoldCoinPickup).collect_for(player)
	var clear_bonus_xp: int = 35
	player.award_live_xp(clear_bonus_xp)
	_pending_summary = build_stage_summary(clear_bonus_xp)
	CombatEventBus.stage_cleared.emit(_pending_summary)
	_clear_transition_timer = 2.2


func _on_enemy_defeated(xp_reward: int, score_reward: int) -> void:
	stage_xp_earned += xp_reward
	stage_score += score_reward
	if player != null and is_instance_valid(player):
		player.award_live_xp(xp_reward)
