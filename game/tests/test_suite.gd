extends Node
## Headless automated verification suite for BROTHERS (core systems, live 2D Area2D physics, progression & scenes).

var _failures: Array[String] = []
var _passed: int = 0


func run_all() -> int:
	print("=== BROTHERS Core & Live Physics Headless Verification ===")
	await get_tree().process_frame

	_test_localization()
	_test_character_resources_and_4hit_combos()
	_test_audio_manager()
	_test_progression_and_persistence()
	await _test_25d_depth_and_live_area2d_combat()
	await _test_attack_token_manager()
	await _test_boss_and_pickups()
	await _test_all_scenes_load()

	print("=== Summary: %d passed, %d failed ===" % [_passed, _failures.size()])
	if not _failures.is_empty():
		for msg: String in _failures:
			push_error("FAIL: %s" % msg)
		return 1
	print("ALL CORE & PHYSICS TESTS PASSED!")
	return 0


func _assert_true(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
	else:
		_failures.append(label)
		print("  [FAIL] %s" % label)


func _test_localization() -> void:
	print("-> Testing single-source-of-truth localization (lines.csv -> tr)...")
	GameManager.ensure_translations_loaded()
	_assert_true(tr("ui_stage1_name_01") == "BAMBOO HOLLOW", "Stage 1 name tr()")
	_assert_true(tr("long_special_01") == "GOLDEN DRAGON RUSH!", "Long special 1 tr()")
	_assert_true(tr("pachai_special_01") == "WHIRLWIND SWEEP!", "PaChai special 1 tr()")
	_assert_true(tr("anong_special_01") == "BLAZING FIST!", "Anong special 1 tr()")
	_assert_true(tr("phouma_special_01") == "QUAKE SLAM!", "Phouma special 1 tr()")
	_assert_true(tr("troll_intro_01") == "FOUR SNACKS. ONE TROLL.", "Forest Troll intro tr()")
	_assert_true(tr("shaman_intro_01") == "Four brothers. So many souls.", "Shaman Lord intro tr()")
	_assert_true(GameManager.format_line("ui_combo_01", {"n": 12}) == "COMBO x12", "format_line combo substitution")
	_assert_true(GameManager.format_line("ui_hud_lv_01", {"n": 5}) == "LV 5", "format_line level substitution")


func _test_character_resources_and_4hit_combos() -> void:
	print("-> Testing 4 brother CharacterStatsResource (.tres) archetypes, 4-hit combos & torso hitboxes...")
	var long_res: CharacterStatsResource = ProgressionManager.get_character_resource("long")
	var pachai_res: CharacterStatsResource = ProgressionManager.get_character_resource("pachai")
	var anong_res: CharacterStatsResource = ProgressionManager.get_character_resource("anong")
	var phouma_res: CharacterStatsResource = ProgressionManager.get_character_resource("phouma")

	_assert_true(long_res.base_move_speed > pachai_res.base_move_speed, "Long faster than PaChai")
	_assert_true(anong_res.reach_multiplier > long_res.reach_multiplier, "Anong longest reach")
	_assert_true(phouma_res.base_max_hp > pachai_res.base_max_hp, "Phouma highest HP")
	_assert_true(phouma_res.grab_damage_bonus > 1.3, "Phouma heavy grappler bonus")

	for res: CharacterStatsResource in [long_res, pachai_res, anong_res, phouma_res]:
		_assert_true(res.combo_attacks.size() == 4, "%s has full 4-hit combo chain" % res.character_id)
		for atk: AttackData in res.combo_attacks:
			_assert_true(atk.hitbox_offset.y <= -60.0, "%s '%s' hitbox centered on torso" % [res.character_id, atk.attack_id])


func _test_audio_manager() -> void:
	print("-> Testing zero-dependency procedural AudioManager SFX library...")
	for sfx: String in ["whoosh_light", "whoosh_heavy", "hit_light", "hit_heavy", "special_burst", "jump", "land", "pickup", "prop_break", "boss_roar", "boss_slam", "troll_dizzy"]:
		_assert_true(AudioManager.has_sfx(sfx), "AudioManager synthesized '%s'" % sfx)


func _test_progression_and_persistence() -> void:
	print("-> Testing ProgressionManager Lv 1-20 curve, Lv 5 unlock, stat points & persistence...")
	var orig_path: String = ProgressionManager.save_path
	ProgressionManager.save_path = "user://test_brothers_save.json"
	ProgressionManager.reset_progress(true)

	_assert_true(ProgressionManager.get_level("long") == 1, "Starts at Lv 1")
	_assert_true(not ProgressionManager.is_second_special_unlocked("long"), "Lv 1 second special locked")

	var res_lv5: Dictionary = ProgressionManager.add_xp("long", 740)
	_assert_true(int(res_lv5["new_level"]) == 5, "740 XP reaches Lv 5")
	_assert_true(bool(res_lv5["unlocked_second_special"]), "Lv 5 unlocks second special")
	_assert_true(ProgressionManager.is_second_special_unlocked("long"), "Second special flag true at Lv 5")
	_assert_true(ProgressionManager.get_unspent_points("long") == 8, "4 level ups grant 8 stat points")

	var before_eff: Dictionary = ProgressionManager.get_effective_stats("long")
	_assert_true(ProgressionManager.allocate_stat("long", "str"), "Allocate STR succeeds")
	_assert_true(ProgressionManager.allocate_stat("long", "def"), "Allocate DEF succeeds")
	_assert_true(ProgressionManager.allocate_stat("long", "spi"), "Allocate SPI succeeds")
	_assert_true(ProgressionManager.allocate_stat("long", "agi"), "Allocate AGI succeeds")
	var after_eff: Dictionary = ProgressionManager.get_effective_stats("long")
	_assert_true(int(after_eff["str"]) == int(before_eff["str"]) + 1, "STR incremented")
	_assert_true(int(after_eff["max_hp"]) > int(before_eff["max_hp"]), "DEF increased max_hp")
	_assert_true(float(after_eff["move_speed"]) > float(before_eff["move_speed"]), "AGI increased move_speed")

	ProgressionManager.save_progress()
	ProgressionManager._init_default_records()
	_assert_true(ProgressionManager.get_level("long") == 1, "In-memory reset verified before reload")
	_assert_true(ProgressionManager.load_progress(), "Reload save JSON succeeds")
	_assert_true(ProgressionManager.get_level("long") == 5, "Reloaded Lv 5 persisted")
	_assert_true(ProgressionManager.get_unspent_points("long") == 4, "Reloaded unspent points persisted")

	ProgressionManager.add_xp("long", 999999)
	_assert_true(ProgressionManager.get_level("long") == 20, "XP capped cleanly at Lv 20")

	ProgressionManager.reset_progress(true)
	ProgressionManager.save_path = orig_path


func _test_25d_depth_and_live_area2d_combat() -> void:
	print("-> Testing 2.5D z_height jump arc & LIVE 2D Area2D Hitbox/Hurtbox physics overlap...")
	var host: Node2D = Node2D.new()
	host.y_sort_enabled = true
	get_tree().root.add_child(host)

	var player_scene: PackedScene = load("res://characters/brother_base.tscn") as PackedScene
	var stalker_scene: PackedScene = load("res://enemies/bamboo_stalker.tscn") as PackedScene

	var player: PlayerFighter = player_scene.instantiate() as PlayerFighter
	player.character_id = "long"
	player.global_position = Vector2(300.0, 750.0)
	host.add_child(player)

	var enemy: EnemyFighter = stalker_scene.instantiate() as EnemyFighter
	enemy.global_position = Vector2(360.0, 760.0)
	host.add_child(enemy)
	await get_tree().physics_frame
	await get_tree().physics_frame

	# 2.5D jump arc
	player.start_jump(640.0)
	for _i: int in range(8):
		player.step_vertical_z(1.0 / 60.0)
	player.call("_sync_depth_visuals")
	_assert_true(player.z_height > 40.0, "Jump increases z_height")
	_assert_true(is_equal_approx(player.visual_pivot.position.y, -player.z_height), "VisualPivot offset by -z_height")
	_assert_true(is_equal_approx(player.shadow_node.position.y, 0.0), "GroundShadow remains anchored at y = 0")

	for _i: int in range(90):
		player.step_vertical_z(1.0 / 60.0)
	_assert_true(is_equal_approx(player.z_height, 0.0), "Fighter lands cleanly at z_height == 0")

	# LIVE Godot 2D physics Area2D overlap check (verifies hitbox_offset.y = -96 overlaps enemy Hurtbox!)
	var test_atk: AttackData = player.stats_resource.combo_attacks[0]
	var hp_before: int = enemy.current_hp
	player.hitbox.activate(test_atk, 1, 1.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	_assert_true(enemy.current_hp < hp_before, "LIVE 2D Area2D physics hit connects cleanly at torso height")
	player.hitbox.deactivate()

	# Invalid Y-lane (45px > 28px) rejected
	enemy.invuln_timer = 0.0
	enemy.global_position.y = player.global_position.y + 45.0
	hp_before = enemy.current_hp
	player.hitbox.activate(test_atk, 1, 1.0)
	_assert_true(not player.hitbox.try_hit_hurtbox(enemy.hurtbox), "Hit rejected when |Δy| > lane_tolerance (28px)")
	_assert_true(enemy.current_hp == hp_before, "No damage dealt outside Y-lane tolerance")
	player.hitbox.deactivate()

	# Non-overlapping Z-height rejected
	enemy.global_position.y = player.global_position.y
	enemy.z_height = 175.0
	hp_before = enemy.current_hp
	player.hitbox.activate(test_atk, 1, 1.0)
	_assert_true(not player.hitbox.try_hit_hurtbox(enemy.hurtbox), "Hit rejected when z_height ranges do not overlap")
	_assert_true(enemy.current_hp == hp_before, "No damage dealt on Z-height miss")
	player.hitbox.deactivate()

	host.queue_free()
	await get_tree().process_frame


func _test_attack_token_manager() -> void:
	print("-> Testing Enemy AI AttackTokenManager (max 2 simultaneous regular attackers)...")
	var host: Node2D = Node2D.new()
	get_tree().root.add_child(host)

	var token_mgr: AttackTokenManager = AttackTokenManager.new()
	token_mgr.max_tokens_per_player = 2
	host.add_child(token_mgr)

	var player_scene: PackedScene = load("res://characters/brother_base.tscn") as PackedScene
	var stalker_scene: PackedScene = load("res://enemies/bamboo_stalker.tscn") as PackedScene

	var player: PlayerFighter = player_scene.instantiate() as PlayerFighter
	host.add_child(player)

	var enemies: Array[EnemyFighter] = []
	for i: int in range(5):
		var e: EnemyFighter = stalker_scene.instantiate() as EnemyFighter
		e.token_manager = token_mgr
		e.target_player = player
		e.global_position = Vector2(500.0 + float(i) * 40.0, 750.0)
		host.add_child(e)
		enemies.append(e)
	await get_tree().physics_frame

	var granted_count: int = 0
	for e: EnemyFighter in enemies:
		if token_mgr.request_token(e, player):
			granted_count += 1
	_assert_true(granted_count == 2, "At most 2 of 5 regular enemies receive attack tokens")
	_assert_true(token_mgr.get_active_attacker_count(player) == 2, "Active attacker count equals 2")

	token_mgr.release_token(enemies[0])
	_assert_true(token_mgr.get_active_attacker_count(player) == 1, "Releasing token decrements count to 1")
	_assert_true(token_mgr.request_token(enemies[3], player), "Waiting enemy acquires freed token")
	_assert_true(token_mgr.get_active_attacker_count(player) == 2, "Count returns to cap 2")

	host.queue_free()
	await get_tree().process_frame


func _test_boss_and_pickups() -> void:
	print("-> Testing Forest Troll Boss rage threshold & Egg Roll / Pipe pickups...")
	var host: Node2D = Node2D.new()
	get_tree().root.add_child(host)

	var player_scene: PackedScene = load("res://characters/brother_base.tscn") as PackedScene
	var troll_scene: PackedScene = load("res://enemies/bosses/forest_troll_boss.tscn") as PackedScene

	var player: PlayerFighter = player_scene.instantiate() as PlayerFighter
	player.character_id = "anong"
	host.add_child(player)

	var troll: ForestTrollBoss = troll_scene.instantiate() as ForestTrollBoss
	troll.target_player = player
	host.add_child(troll)
	await get_tree().physics_frame

	_assert_true(not troll.is_grabbable(), "Forest Troll boss resists basic grabs when not dizzy")
	_assert_true(not troll.enraged, "Forest Troll starts calm above 50% HP")
	var big_hit: AttackData = AttackData.new()
	big_hit.damage = int(troll.max_hp / 2) + 25
	big_hit.causes_knockdown = true
	troll.receive_hit(player, big_hit)
	_assert_true(troll.enraged, "Forest Troll enters enraged phase below 50% HP")

	player.current_hp = 50
	player.eat_egg_roll(40)
	_assert_true(player.current_hp == 90, "Egg Roll restores HP cleanly")

	var base_reach: float = player.get_active_reach_multiplier()
	player.pickup_pipe(6)
	_assert_true(player.pipe_uses == 6, "Pipe grants 6 swings")
	_assert_true(player.get_active_reach_multiplier() > base_reach, "Pipe boosts attack reach")

	host.queue_free()
	await get_tree().process_frame


func _test_all_scenes_load() -> void:
	print("-> Testing full scene instantiation (Title, Select, Stage 1, Results)...")
	var scene_paths: Array[String] = [
		"res://scenes/ui/title_screen.tscn",
		"res://scenes/ui/brother_select.tscn",
		"res://levels/stage_01_bamboo.tscn",
		"res://scenes/ui/stage_results.tscn",
	]
	for path: String in scene_paths:
		var packed: PackedScene = load(path) as PackedScene
		_assert_true(packed != null, "Load scene %s" % path)
		if packed != null:
			var inst: Node = packed.instantiate()
			get_tree().root.add_child(inst)
			await get_tree().process_frame
			if path.ends_with("stage_01_bamboo.tscn"):
				var pf: Node2D = inst.get_node("YSortEntities") as Node2D
				_assert_true(pf != null and pf.y_sort_enabled, "Stage 1 YSortEntities has y_sort_enabled = true")
			inst.queue_free()
			await get_tree().process_frame
