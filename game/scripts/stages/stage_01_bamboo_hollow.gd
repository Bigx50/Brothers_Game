class_name Stage01BambooHollow
extends Node2D
## Stage 1: Bamboo Hollow controller managing 3 combat zones, 2-token AI, pickups, and Forest Troll boss.

const PLAYER_SCENE: PackedScene = preload("res://scenes/entities/player_fighter.tscn")
const ENEMY_SCENE: PackedScene = preload("res://scenes/entities/enemy_fighter.tscn")
const TROLL_SCENE: PackedScene = preload("res://scenes/entities/forest_troll_boss.tscn")
const PICKUP_SCENE: PackedScene = preload("res://scenes/entities/pickup_item.tscn")
const ARCH_BANDIT: EnemyArchetypeResource = preload("res://data/enemies/bamboo_bandit.tres")
const ARCH_STALKER: EnemyArchetypeResource = preload("res://data/enemies/shadow_stalker.tres")

const STAGE_WIDTH: float = 4200.0
const VIEWPORT_HALF_W: float = 960.0
const LANE_MIN_Y: float = 610.0
const LANE_MAX_Y: float = 945.0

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

@onready var playfield: Node2D = $Playfield
@onready var token_manager: AttackTokenManager = $AttackTokenManager
@onready var stage_camera: Camera2D = $StageCamera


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
			"trigger_x": 380.0,
			"lock_min_x": 80.0,
			"lock_max_x": 1680.0,
			"is_boss": false,
			"spawns": [
				{"arch": ARCH_BANDIT, "x": 1320.0, "y": 710.0},
				{"arch": ARCH_BANDIT, "x": 1460.0, "y": 820.0},
				{"arch": ARCH_BANDIT, "x": 1560.0, "y": 660.0},
			],
			"pickups": [
				{"type": "pipe", "x": 920.0, "y": 770.0},
			],
		},
		{
			"trigger_x": 1750.0,
			"lock_min_x": 1350.0,
			"lock_max_x": 2980.0,
			"is_boss": false,
			"spawns": [
				{"arch": ARCH_BANDIT, "x": 2650.0, "y": 680.0},
				{"arch": ARCH_STALKER, "x": 2820.0, "y": 760.0},
				{"arch": ARCH_BANDIT, "x": 1420.0, "y": 840.0},
				{"arch": ARCH_STALKER, "x": 2740.0, "y": 890.0},
				{"arch": ARCH_BANDIT, "x": 2860.0, "y": 650.0},
			],
			"pickups": [
				{"type": "egg_roll", "x": 2180.0, "y": 720.0},
			],
		},
		{
			"trigger_x": 3020.0,
			"lock_min_x": 2580.0,
			"lock_max_x": 4120.0,
			"is_boss": true,
			"spawns": [
				{"arch": ARCH_BANDIT, "x": 2680.0, "y": 690.0},
				{"arch": ARCH_STALKER, "x": 3920.0, "y": 860.0},
			],
			"pickups": [
				{"type": "egg_roll", "x": 3340.0, "y": 890.0},
			],
		},
	]


func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate() as PlayerFighter
	player.character_id = GameManager.selected_character_id
	player.global_position = Vector2(280.0, 770.0)
	player.lane_min_y = LANE_MIN_Y
	player.lane_max_y = LANE_MAX_Y
	player.stage_min_x = 80.0
	player.stage_max_x = STAGE_WIDTH - 80.0
	playfield.add_child(player)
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

	# Check whether all enemies in the active locked zone are defeated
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

	var pickups: Array = zone["pickups"] as Array
	for p_variant: Variant in pickups:
		var p_def: Dictionary = p_variant as Dictionary
		var item: PickupItem = PICKUP_SCENE.instantiate() as PickupItem
		item.pickup_type = String(p_def["type"])
		item.global_position = Vector2(float(p_def["x"]), float(p_def["y"]))
		playfield.add_child(item)

	var spawns: Array = zone["spawns"] as Array
	for s_variant: Variant in spawns:
		var s_def: Dictionary = s_variant as Dictionary
		var enemy: EnemyFighter = ENEMY_SCENE.instantiate() as EnemyFighter
		enemy.archetype = s_def["arch"] as EnemyArchetypeResource
		enemy.token_manager = token_manager
		enemy.target_player = player
		enemy.global_position = Vector2(float(s_def["x"]), float(s_def["y"]))
		enemy.lane_min_y = LANE_MIN_Y
		enemy.lane_max_y = LANE_MAX_Y
		enemy.stage_min_x = _zone_min_x
		enemy.stage_max_x = _zone_max_x
		playfield.add_child(enemy)
		_active_wave_enemies.append(enemy)

	if bool(zone["is_boss"]):
		var boss: ForestTrollBoss = TROLL_SCENE.instantiate() as ForestTrollBoss
		boss.token_manager = token_manager
		boss.target_player = player
		boss.global_position = Vector2(3820.0, 770.0)
		boss.lane_min_y = LANE_MIN_Y
		boss.lane_max_y = LANE_MAX_Y
		boss.stage_min_x = _zone_min_x
		boss.stage_max_x = _zone_max_x
		playfield.add_child(boss)
		_active_wave_enemies.append(boss)
		boss.play_intro_callout()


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
	CombatEventBus.callout_requested.emit("long", "long_troll_01", "laugh", true)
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
	var timer: SceneTreeTimer = get_tree().create_timer(2.0)
	timer.timeout.connect(func() -> void: GameManager.go_to_results(summary))


func _on_enemy_defeated(xp_reward: int, score_reward: int) -> void:
	stage_xp_earned += xp_reward
	stage_score += score_reward
