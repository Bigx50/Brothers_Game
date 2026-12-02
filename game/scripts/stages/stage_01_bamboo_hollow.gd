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
var _active_wave_enemies: Array[EnemyFighter] = []
var _zones: Array[Dictionary] = []

@onready var y_sort_entities: Node2D = $YSortEntities
@onready var token_manager: AttackTokenManager = $AttackTokenManager
@onready var stage_camera: StageCamera = $StageCamera


func _ready() -> void:
	GameManager.ensure_translations_loaded()
	_setup_zones()
	_spawn_player()
	CombatEventBus.enemy_defeated.connect(_on_enemy_defeated)
	CombatEventBus.wave_banner_requested.emit("ui_stage1_name_01")
	_play_stage_intro()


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
	if _stage_finished or player == null:
		return
	elapsed_time += delta
	_update_camera(delta)
	_check_zone_progression()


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

	if bool(zone["is_boss"]):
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


func _finish_stage() -> void:
	_stage_finished = true
	CombatEventBus.boss_hud_updated.emit(false, "", 0, 1)
	var health_bonus: int = player.current_hp * 15
	var wave_bonus: int = waves_cleared * 500
	var total_score: int = stage_score + health_bonus + wave_bonus
	var xp_result: Dictionary = ProgressionManager.add_xp(player.character_id, stage_xp_earned + 120)
	var summary: Dictionary = {
		"character_id": player.character_id,
		"clear_time_sec": elapsed_time,
		"max_combo": player.max_combo_reached,
		"health_bonus": health_bonus,
		"wave_bonus": wave_bonus,
		"total_score": total_score,
		"xp_earned": stage_xp_earned + 120,
		"levels_gained": int(xp_result["levels_gained"]),
		"new_level": int(xp_result["new_level"]),
		"unlocked_second_special": bool(xp_result["unlocked_second_special"]),
	}
	CombatEventBus.stage_cleared.emit(summary)
	var timer: SceneTreeTimer = get_tree().create_timer(2.2)
	timer.timeout.connect(func() -> void: GameManager.go_to_results(summary))


func _on_enemy_defeated(xp_reward: int, score_reward: int) -> void:
	stage_xp_earned += xp_reward
	stage_score += score_reward
