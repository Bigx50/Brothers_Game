extends Node
## Phase 5 frame-pacing & visual stability benchmark on Stage 1 Bamboo Hollow.
## Spawns 4 brothers + 6 minions + active falling bamboo & rolling log hazards + hit/dust VFX and steps 120 physics frames.

const BROTHER_SCENE: PackedScene = preload("res://characters/brother_base.tscn")
const STALKER_SCENE: PackedScene = preload("res://enemies/bamboo_stalker.tscn")
const BOAR_SCENE: PackedScene = preload("res://enemies/boar_bruiser.tscn")
const IMP_SCENE: PackedScene = preload("res://enemies/sling_imp.tscn")
const HAZARD_BAMBOO_SCENE: PackedScene = preload("res://art/props/stage_01/hazard_falling_bamboo.tscn")
const HAZARD_LOG_SCENE: PackedScene = preload("res://art/props/stage_01/hazard_rolling_log.tscn")
const STAGE_SCENE: PackedScene = preload("res://levels/stage_01_bamboo.tscn")


func run_benchmark() -> int:
	process_mode = Node.PROCESS_MODE_ALWAYS
	print("=== BROTHERS Stage 1 Frame-Pacing & Stress Benchmark (120 frames) ===")
	await get_tree().process_frame
	GameManager.ensure_translations_loaded()

	var stage: Stage01BambooHollow = STAGE_SCENE.instantiate() as Stage01BambooHollow
	get_tree().root.add_child(stage)
	await get_tree().process_frame

	var ysort: Node2D = stage.get_node("YSortEntities") as Node2D
	var brothers: Array[String] = ["pachai", "anong", "phouma"]
	for i: int in range(brothers.size()):
		var b: PlayerFighter = BROTHER_SCENE.instantiate() as PlayerFighter
		b.character_id = brothers[i]
		b.global_position = Vector2(360.0 + float(i) * 90.0, 700.0 + float(i) * 55.0)
		ysort.add_child(b)

	var enemy_scenes: Array[PackedScene] = [STALKER_SCENE, BOAR_SCENE, IMP_SCENE]
	for i: int in range(6):
		var e: EnemyFighter = enemy_scenes[i % enemy_scenes.size()].instantiate() as EnemyFighter
		e.target_player = stage.player
		e.token_manager = stage.token_manager
		e.global_position = Vector2(680.0 + float(i) * 75.0, 680.0 + float(i % 3) * 85.0)
		ysort.add_child(e)

	var bamboo: HazardFallingBamboo = HAZARD_BAMBOO_SCENE.instantiate() as HazardFallingBamboo
	bamboo.global_position = Vector2(560.0, 770.0)
	ysort.add_child(bamboo)

	var log_haz: HazardRollingLog = HAZARD_LOG_SCENE.instantiate() as HazardRollingLog
	log_haz.min_x = 300.0
	log_haz.max_x = 1200.0
	log_haz.global_position = Vector2(960.0, 820.0)
	ysort.add_child(log_haz)

	await get_tree().physics_frame

	var total_usec: int = 0
	var max_usec: int = 0
	const FRAMES: int = 120
	for fi: int in range(FRAMES):
		if is_instance_valid(stage.player):
			stage.player.invuln_timer = 1.0
		var t0: int = Time.get_ticks_usec()
		if fi % 20 == 0 and is_instance_valid(stage.player):
			stage.player.spawn_hit_spark(stage.player.global_position + Vector2(40.0, -90.0), fi % 40 == 0)
			stage.player.spawn_damage_number(24, fi % 40 == 0, false)
		await get_tree().physics_frame
		var dt_usec: int = Time.get_ticks_usec() - t0
		total_usec += dt_usec
		if dt_usec > max_usec:
			max_usec = dt_usec

	var avg_ms: float = (float(total_usec) / float(FRAMES)) / 1000.0
	var max_ms: float = float(max_usec) / 1000.0
	print("Benchmark complete: 120 frames | avg=%.2f ms | peak=%.2f ms (budget < 16.60 ms)" % [avg_ms, max_ms])

	stage.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame

	if avg_ms >= 16.6:
		push_error("PERF FAIL: Average frame step %.2f ms exceeded 16.6 ms budget!" % avg_ms)
		return 1
	print("PERFORMANCE BUDGET CHECK PASSED!")
	return 0
