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
	await _test_overhaul_combat_juice_and_hazards()
	await _test_castle_crashers_rpg_and_shop()
	await _test_attack_token_manager()
	await _test_boss_and_pickups()
	await _test_all_scenes_load()
	await _test_audit_p0_p1_p2_regressions()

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
	for sfx: String in ["whoosh_light", "whoosh_heavy", "hit_light", "hit_heavy", "special_burst", "jump", "land", "pickup", "prop_break", "boss_roar", "boss_slam", "troll_dizzy", "level_up", "coin_pickup", "shop_buy"]:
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
	_assert_true(player.shadow_node.position.is_equal_approx(Vector2.ZERO), "GroundShadow remains anchored at local (0, 0)")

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
	print("-> Testing full scene instantiation (Title, Select, Village Shop, Stat Panel, Stage 1, Results)...")
	var scene_paths: Array[String] = [
		"res://scenes/ui/title_screen.tscn",
		"res://scenes/ui/brother_select.tscn",
		"res://scenes/ui/village_shop.tscn",
		"res://scenes/ui/stat_allocation_panel.tscn",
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


func _test_overhaul_combat_juice_and_hazards() -> void:
	print("-> Testing AnimationTree hitstop freeze, dynamic shadow scaling, FloatingDamageNumber & Stage 1 Hazards...")
	var host: Node2D = Node2D.new()
	host.y_sort_enabled = true
	get_tree().root.add_child(host)

	var player_scene: PackedScene = load("res://characters/brother_base.tscn") as PackedScene
	var stalker_scene: PackedScene = load("res://enemies/bamboo_stalker.tscn") as PackedScene
	var log_scene: PackedScene = load("res://art/props/stage_01/hazard_rolling_log.tscn") as PackedScene
	var bamboo_scene: PackedScene = load("res://art/props/stage_01/hazard_falling_bamboo.tscn") as PackedScene

	var player: PlayerFighter = player_scene.instantiate() as PlayerFighter
	player.character_id = "pachai"
	player.global_position = Vector2(500.0, 780.0)
	host.add_child(player)

	var enemy: EnemyFighter = stalker_scene.instantiate() as EnemyFighter
	enemy.global_position = Vector2(560.0, 780.0)
	host.add_child(enemy)
	await get_tree().physics_frame

	# 1. Dynamic drop shadow scales down, fades alpha, and stays at y == 0 when jumping
	var ground_shadow_scale: float = player.shadow_node.scale.x
	var ground_shadow_alpha: float = player.shadow_node.modulate.a
	player.z_height = 140.0
	player.call("_sync_depth_visuals")
	_assert_true(player.shadow_node.scale.x < ground_shadow_scale, "Dynamic shadow scales down at z_height=140")
	_assert_true(player.shadow_node.modulate.a < ground_shadow_alpha, "Dynamic shadow fades alpha at z_height=140")
	_assert_true(is_equal_approx(player.shadow_node.position.y, 0.0), "Dynamic shadow stays grounded at local y == 0")
	player.z_height = 0.0
	player.call("_sync_depth_visuals")

	# 2. Hitstop pauses AnimationTree, spawns FloatingDamageNumber, and resumes cleanly after hitstop expires
	var test_atk: AttackData = player.stats_resource.combo_attacks[0]
	var dmg_before: int = 0
	for c: Node in host.get_children():
		if c is FloatingDamageNumber:
			dmg_before += 1
	enemy.receive_hit(player, test_atk)
	await get_tree().physics_frame
	var dmg_after: int = 0
	for c: Node in host.get_children():
		if c is FloatingDamageNumber:
			dmg_after += 1
	_assert_true(dmg_after > dmg_before, "receive_hit spawns FloatingDamageNumber")
	_assert_true(enemy.anim_tree != null and not enemy.anim_tree.active, "Hitstop pauses AnimationTree (active == false)")

	# Step past hitstop_timer and confirm AnimationTree resumes
	for _i: int in range(10):
		await get_tree().physics_frame
	_assert_true(enemy.hitstop_timer <= 0.0 and enemy.anim_tree.active, "AnimationTree resumes cleanly after hitstop")

	# 3. Heal spawns FloatingDamageNumber
	player.current_hp = 50
	var heal_nums_before: int = 0
	for c: Node in host.get_children():
		if c is FloatingDamageNumber:
			heal_nums_before += 1
	player.heal(25)
	var heal_nums_after: int = 0
	for c: Node in host.get_children():
		if c is FloatingDamageNumber:
			heal_nums_after += 1
	_assert_true(heal_nums_after > heal_nums_before, "heal() spawns emerald FloatingDamageNumber")

	# 4. HazardRollingLog hits grounded fighter in 28px Y-lane and misses when jumped over (z_height >= 60)
	var log_haz: HazardRollingLog = log_scene.instantiate() as HazardRollingLog
	log_haz.global_position = Vector2(500.0, 780.0)
	host.add_child(log_haz)
	player.invuln_timer = 0.0
	player.z_height = 0.0
	_assert_true(log_haz.can_hit_fighter(player), "HazardRollingLog hits grounded player within 28px Y-lane")
	player.z_height = 64.0
	_assert_true(not log_haz.can_hit_fighter(player), "HazardRollingLog misses player jumping at z_height >= 60")
	player.z_height = 0.0
	player.global_position.y = 825.0
	_assert_true(not log_haz.can_hit_fighter(player), "HazardRollingLog rejects player outside 28px Y-lane")

	# 5. HazardFallingBamboo instantiates cleanly
	var bamboo_haz: HazardFallingBamboo = bamboo_scene.instantiate() as HazardFallingBamboo
	bamboo_haz.global_position = Vector2(700.0, 780.0)
	host.add_child(bamboo_haz)
	await get_tree().physics_frame
	_assert_true(bamboo_haz.is_in_group("stage_hazards"), "HazardFallingBamboo registers in stage_hazards group")

	host.queue_free()
	await get_tree().process_frame


func _test_castle_crashers_rpg_and_shop() -> void:
	print("-> Testing Castle Crashers Live XP, Level-Up Shockwave, Move Unlocks, Per-Brother Inventory v2 & Shop...")
	var orig_path: String = ProgressionManager.save_path
	ProgressionManager.save_path = "user://test_brothers_rpg_v2.json"
	ProgressionManager.reset_progress(true)

	var host: Node2D = Node2D.new()
	host.y_sort_enabled = true
	get_tree().root.add_child(host)

	var player_scene: PackedScene = load("res://characters/brother_base.tscn") as PackedScene
	var stalker_scene: PackedScene = load("res://enemies/bamboo_stalker.tscn") as PackedScene

	var player: PlayerFighter = player_scene.instantiate() as PlayerFighter
	player.character_id = "long"
	player.global_position = Vector2(400.0, 780.0)
	host.add_child(player)

	var enemy: EnemyFighter = stalker_scene.instantiate() as EnemyFighter
	enemy.global_position = Vector2(520.0, 780.0)
	host.add_child(enemy)
	await get_tree().physics_frame
	await get_tree().physics_frame

	# 1. Lv 1 move unlock gates
	var jump_state: PlayerJumpState = player.state_machine.get_node("Jump") as PlayerJumpState
	_assert_true(jump_state.get_max_air_hits(player) == 1, "Lv 1 allows 1 air hit before Lv 2 Aerial Combo unlock")
	_assert_true(not player.try_start_launcher(), "Lv 1 blocks Lv 4 Rising Launcher")
	_assert_true(not MoveUnlockTable.has_elemental_finisher(1), "Lv 1 blocks Lv 8 Elemental Finisher")

	# 2. Live per-hit XP tick + mid-fight Level-Up Shockwave (full HP refill + knocks back nearby enemy)
	var xp_before: int = ProgressionManager.get_xp("long")
	player.on_attack_connected(enemy, player.stats_resource.combo_attacks[0])
	_assert_true(ProgressionManager.get_xp("long") > xp_before, "Connected strike immediately awards live Castle Crashers XP")

	player.current_hp = 35
	var enemy_hp_before: int = enemy.current_hp
	var lv_res: Dictionary = player.award_live_xp(140)
	await get_tree().physics_frame
	_assert_true(int(lv_res["levels_gained"]) >= 1, "Live XP crossing threshold triggers mid-fight level up")
	_assert_true(player.current_hp == player.max_hp, "Mid-fight Level Up refills player HP to full")
	_assert_true(enemy.current_hp < enemy_hp_before, "Level-Up Shockwave hits & knocks back nearby enemy")
	_assert_true(jump_state.get_max_air_hits(player) == 3, "Lv 2 unlocks Aerial 3-Hit Juggle Combo")

	# 3. Lv 4 Launcher & Lv 8 Elemental Finisher unlock cleanly
	ProgressionManager.add_xp("long", 1500)
	_assert_true(MoveUnlockTable.has_rising_launcher(ProgressionManager.get_level("long")), "Lv 4+ unlocks Rising Heavy Launcher")
	_assert_true(player.try_start_launcher(), "PlayerFighter can execute Rising Launcher at Lv 4+")
	_assert_true(MoveUnlockTable.has_elemental_finisher(8), "Lv 8 unlocks Elemental Combo Finisher")

	# 4. Per-brother Gold, Weapons, Elemental Wisps, Shop & Save v2 isolation
	var base_str: int = int(ProgressionManager.get_effective_stats("long")["str"])
	var base_def: int = int(ProgressionManager.get_effective_stats("long")["def"])
	ProgressionManager.add_gold("long", 600)
	_assert_true(ProgressionManager.get_gold("long") == 600, "Long earned 600G")
	_assert_true(ProgressionManager.get_gold("pachai") == 0, "Per-brother gold does NOT leak into PaChai")
	_assert_true(ProgressionManager.buy_weapon("long", "iron_mace"), "Buying iron_mace deducts gold and unlocks weapon")
	_assert_true(ProgressionManager.buy_wisp("long", "crimson_stone"), "Buying crimson_stone deducts gold and equips wisp")
	_assert_true(not ProgressionManager.has_weapon("pachai", "iron_mace"), "Per-brother weapons stay isolated to Long")

	var geared_eff: Dictionary = ProgressionManager.get_effective_stats("long")
	_assert_true(int(geared_eff["str"]) >= base_str + 2, "Equipping iron_mace boosts effective STR")
	_assert_true(int(geared_eff["def"]) >= base_def + 4, "Equipping iron_mace + crimson_stone boosts effective DEF")

	# 5. Carried Egg Roll Pouch [Q] heal + shop purchase
	_assert_true(ProgressionManager.buy_egg_roll_potion("long"), "Buying Crispy Egg Roll adds to carried pouch")
	var pouch_before: int = ProgressionManager.get_egg_roll_potions("long")
	player.current_hp = 40
	_assert_true(player.try_consume_egg_roll_potion(), "Consuming carried Egg Roll [Q] succeeds when injured")
	_assert_true(player.current_hp > 40, "Consuming carried Egg Roll heals HP")
	_assert_true(ProgressionManager.get_egg_roll_potions("long") == pouch_before - 1, "Consuming Egg Roll decrements pouch count")

	# 6. Save Schema v2 reload & v1 -> v2 migration
	ProgressionManager.save_progress()
	ProgressionManager._init_default_records()
	_assert_true(ProgressionManager.load_progress(), "Reload Schema v2 save succeeds")
	_assert_true(ProgressionManager.has_weapon("long", "iron_mace"), "Reloaded v2 save preserves Long's unlocked iron_mace")
	_assert_true(ProgressionManager.get_equipped_wisp("long").wisp_id == "crimson_stone", "Reloaded v2 save preserves Long's equipped crimson_stone wisp")

	# Simulate legacy Schema v1 save file migration
	var v1_file: FileAccess = FileAccess.open(ProgressionManager.save_path, FileAccess.WRITE)
	v1_file.store_string('{"version":1,"characters":{"long":{"level":3,"xp":280,"unspent_points":4,"bonus_str":2,"bonus_def":0,"bonus_spi":0,"bonus_agi":0}}}')
	v1_file.close()
	ProgressionManager._init_default_records()
	_assert_true(ProgressionManager.load_progress(), "Legacy v1 save migrates cleanly into Schema v2")
	_assert_true(ProgressionManager.get_level("long") == 3 and ProgressionManager.has_weapon("long", "bare_fists"), "Migrated v1 record retains Lv 3 & starter bare_fists")

	# 7. Orbiting ElementalWispFollower spawned cleanly
	await get_tree().process_frame
	_assert_true(is_instance_valid(player.wisp_follower), "PlayerFighter spawns orbiting ElementalWispFollower")

	# 8. P0 Regression: Hitbox shape stays enabled during air_attack & launcher even while AnimationTree ticks
	var hb_shape: CollisionShape2D = player.hitbox.get_node("CollisionShape2D") as CollisionShape2D
	player.play_anim("air_attack", true)
	player.hitbox.activate(player.stats_resource.air_attack, 1, 1.0)
	await get_tree().physics_frame
	_assert_true(player.hitbox.active and not hb_shape.disabled, "P0 Regression: Air Attack hitbox shape stays enabled on frame 0")
	player.hitbox.deactivate()

	player.play_anim("attack_3", true)
	await get_tree().physics_frame
	player.hitbox.activate(player.launcher_attack, 1, 1.0)
	await get_tree().physics_frame
	_assert_true(player.hitbox.active and not hb_shape.disabled, "P0 Regression: Lv 4 Launcher hitbox shape stays enabled during active window")
	# Same-frame deactivate -> immediate activate must not be clobbered by deferred disable
	player.hitbox.deactivate()
	player.hitbox.activate(player.stats_resource.combo_attacks[0], 1, 1.0)
	await get_tree().physics_frame
	_assert_true(player.hitbox.active and not hb_shape.disabled and player.hitbox.monitoring, "P0 Regression: Same-frame deactivate->activate keeps Hitbox enabled")
	player.hitbox.deactivate()
	await get_tree().physics_frame
	_assert_true(not player.hitbox.active and hb_shape.disabled and not player.hitbox.monitoring, "P0 Regression: Hitbox.deactivate() disables shape and monitoring cleanly")

	# 9. P0 Regression: PlayerGrabState locks victim in hurt while held, plays grab_throw release, and clears lock on throw or interruption
	var grab_enemy: EnemyFighter = stalker_scene.instantiate() as EnemyFighter
	grab_enemy.global_position = player.global_position + Vector2(52.0, 0.0)
	host.add_child(grab_enemy)
	await get_tree().physics_frame
	_assert_true(player.try_start_grab(), "Player enters grab state on adjacent enemy")
	_assert_true(grab_enemy.grabbed_by == player and grab_enemy.is_grabbed(), "P0 Regression: Grab sets victim.grabbed_by to grabbing player")
	# Force hitstun to 0 while still held: victim MUST stay locked in hurt and never exit to idle
	grab_enemy.hitstun_timer = 0.0
	for _i: int in range(5):
		grab_enemy.state_machine.step(0.016)
	_assert_true(grab_enemy.state_machine.current_state_name == "hurt", "P0 Regression: Grabbed enemy stays locked in hurt even after hitstun expires")
	# Even if forced into idle while still grabbed, EnemyIdleState routes back to hurt
	grab_enemy.state_machine.transition_to("idle")
	grab_enemy.state_machine.step(0.016)
	_assert_true(grab_enemy.state_machine.current_state_name == "hurt", "P0 Regression: Grabbed enemy cannot act from idle while held")
	var grab_state: PlayerGrabState = player.state_machine.get_node("Grab") as PlayerGrabState
	grab_state._hold_timer = PlayerGrabState.MAX_HOLD_SEC + 0.05
	player.state_machine.step(0.016)
	_assert_true(grab_enemy.grabbed_by == null and not grab_enemy.is_grabbed(), "P0 Regression: Executing throw clears victim.grabbed_by")
	_assert_true(player.state_machine.current_state_name == "grab" and player.cutout_rig._active_clip == "grab_throw", "P0 Regression: grab_throw plays release clip before returning to idle")
	for _i: int in range(22):
		player.state_machine.step(0.016)
	_assert_true(player.state_machine.current_state_name == "idle", "PlayerGrabState returns cleanly to idle after grab_throw finishes")

	# Interrupting the grabbing player with an incoming hit must release the victim without soft-locking it
	var interrupt_victim: EnemyFighter = stalker_scene.instantiate() as EnemyFighter
	interrupt_victim.global_position = player.global_position + Vector2(50.0, 0.0)
	host.add_child(interrupt_victim)
	await get_tree().physics_frame
	_assert_true(player.try_start_grab(), "Player grabs second enemy for interrupt release test")
	_assert_true(interrupt_victim.grabbed_by == player, "Second victim is locked by grabber")
	player.invuln_timer = 0.0
	var interrupt_hit: AttackData = AttackData.new()
	interrupt_hit.damage = 5
	interrupt_hit.hitstun_sec = 0.15
	player.receive_hit(interrupt_victim, interrupt_hit)
	_assert_true(interrupt_victim.grabbed_by == null and not interrupt_victim.is_grabbed(), "P0 Regression: Interrupting grabber clears victim.grabbed_by")
	interrupt_victim.hitstun_timer = 0.0
	interrupt_victim.state_machine.step(0.016)
	_assert_true(interrupt_victim.state_machine.current_state_name == "idle", "P0 Regression: Released victim recovers cleanly to idle (no soft-lock)")
	player.state_machine.transition_to("idle")
	interrupt_victim.queue_free()
	grab_enemy.queue_free()

	# 10. P0 Regression: Stage summary reports mid-stage level ups even when clear bonus itself does not level up
	ProgressionManager.reset_progress(true)
	var stage_scene: PackedScene = load("res://levels/stage_01_bamboo.tscn") as PackedScene
	var stage_inst: Stage01BambooHollow = stage_scene.instantiate() as Stage01BambooHollow
	get_tree().root.add_child(stage_inst)
	await get_tree().process_frame
	stage_inst.player.award_live_xp(180)
	var summary_check: Dictionary = stage_inst.build_stage_summary(0)
	_assert_true(int(summary_check["levels_gained"]) >= 1, "P0 Regression: StageResults summary captures mid-stage level ups")
	stage_inst.queue_free()
	await get_tree().process_frame

	# 11. P1 Verification: Procedural BGM tracks, global mute toggle, SoR4 UI Theme, painted UI backdrop & Stage 1 XP pacing
	_assert_true(
		AudioManager.has_bgm("title_shop") and AudioManager.has_bgm("stage_01") and AudioManager.has_bgm("boss_troll"),
		"P1: AudioManager synthesizes looping title_shop, stage_01 & boss_troll BGM tracks"
	)
	AudioManager.play_bgm("stage_01")
	_assert_true(AudioManager.get_current_bgm() == "stage_01", "P1: AudioManager tracks active BGM selection")
	var muted_state: bool = AudioManager.toggle_mute()
	_assert_true(muted_state and AudioManager.is_muted(), "P1: AudioManager.toggle_mute() mutes audio cleanly")
	AudioManager.set_muted(false)
	_assert_true(not AudioManager.is_muted(), "P1: AudioManager.set_muted(false) restores audio cleanly")

	var ui_theme: Theme = load("res://ui/sor4_comic_theme.tres") as Theme
	_assert_true(ui_theme != null, "P1: Global SoR4 Comic UI Theme loads cleanly")
	var title_bg: Texture2D = load("res://art/ui/title_highlands_bg.png") as Texture2D
	_assert_true(title_bg != null, "P1: Painted Highland UI backdrop loads cleanly")

	var stalker_xp: int = (load("res://data/enemies/bamboo_stalker.tres") as EnemyArchetypeResource).xp_reward
	var boar_xp: int = (load("res://data/enemies/boar_bruiser.tres") as EnemyArchetypeResource).xp_reward
	var imp_xp: int = (load("res://data/enemies/sling_imp.tres") as EnemyArchetypeResource).xp_reward
	var troll_xp: int = (load("res://data/enemies/forest_troll.tres") as EnemyArchetypeResource).xp_reward
	var stage1_kill_plus_clear_xp: int = (8 * stalker_xp) + (3 * boar_xp) + (3 * imp_xp) + troll_xp + 35
	_assert_true(
		stage1_kill_plus_clear_xp >= 280 and stage1_kill_plus_clear_xp <= 360,
		"P1: Stage 1 kill+clear XP (%d) paces cleanly into Lv 3-4 with combat hit XP" % stage1_kill_plus_clear_xp
	)

	ProgressionManager.reset_progress(true)
	ProgressionManager.save_path = orig_path
	host.queue_free()
	await get_tree().process_frame


func _test_audit_p0_p1_p2_regressions() -> void:
	print("-> Running P0/P1/P2 Audit Regression Tests (UI focus, 20-pip cap, CutoutRig, tokens, dizzy & projectiles)...")
	var orig_path: String = ProgressionManager.save_path
	ProgressionManager.save_path = "user://test_audit_regressions.json"
	ProgressionManager.reset_progress(true)

	# 1. KEY_TAB stripped from ui_focus_next/prev so [TAB] never gets swallowed before p1_stats
	var tab_in_focus_next: bool = false
	for ev: InputEvent in InputMap.action_get_events(&"ui_focus_next"):
		if ev is InputEventKey and (ev as InputEventKey).keycode == KEY_TAB:
			tab_in_focus_next = true
	_assert_true(not tab_in_focus_next, "Audit: KEY_TAB unbound from ui_focus_next so [TAB] always toggles stats/shop")

	# 2. CutoutRig defeat_poof shrinks linearly and restores base scale on idle
	var rig: CutoutRig = CutoutRig.new()
	get_tree().root.add_child(rig)
	rig.setup_actor("long")
	rig.set_clip("defeat_poof", 0.42, true)
	for _fi: int in range(15):
		rig.step_pose(0.016, false)
	var poof_sx: float = rig.root_pivot.scale.x
	_assert_true(poof_sx >= 0.14 and poof_sx < 0.95, "Audit: CutoutRig defeat_poof shrinks cleanly without exponential collapse (scale=%.3f)" % poof_sx)
	rig.set_clip("idle", 0.45, true)
	_assert_true(is_equal_approx(rig.root_pivot.scale.x, 1.0), "Audit: CutoutRig restores root_pivot.scale to 1.0 on idle")
	rig.queue_free()
	await get_tree().process_frame

	# 3. ProgressionManager 20-pip cap, malformed JSON resilience & under-leveled weapon validation
	ProgressionManager.add_xp("long", 17700)
	for _pi: int in range(35):
		ProgressionManager.allocate_stat("long", "agi")
	var eff_capped: Dictionary = ProgressionManager.get_effective_stats("long")
	_assert_true(int(eff_capped["base_agi"]) + int(eff_capped["bonus_agi"]) == ProgressionManager.MAX_STAT_PIPS, "Audit: allocate_stat enforces 20-pip stat cap")
	_assert_true(not ProgressionManager.can_allocate_stat("long", "agi"), "Audit: can_allocate_stat returns false once stat reaches 20 pips")

	var bad_file: FileAccess = FileAccess.open(ProgressionManager.save_path, FileAccess.WRITE)
	bad_file.store_string('{"version":2,"characters":{"long":{"level":1,"xp":null,"gold":-50,"bonus_agi":99,"unlocked_weapons":["bare_fists","troll_root_club"],"equipped_weapon_id":"troll_root_club"}}}')
	bad_file.close()
	ProgressionManager._init_default_records()
	_assert_true(ProgressionManager.load_progress(), "Audit: Malformed save JSON loads cleanly without crash")
	_assert_true(ProgressionManager.get_gold("long") == 0, "Audit: Negative gold sanitized to 0 on load")
	_assert_true(ProgressionManager.get_equipped_weapon("long").weapon_id == "bare_fists", "Audit: Under-leveled equipped weapon falls back to bare_fists")
	_assert_true(int(ProgressionManager.get_record("long")["bonus_agi"]) <= 12, "Audit: Corrupted bonus_agi clamped inside 20-pip cap on load")

	# 4. Negative gear stat (iron_mace -1 AGI) pip rendering & StatAllocationPanel focus
	ProgressionManager.reset_progress(true)
	ProgressionManager.add_xp("long", 150)
	ProgressionManager.add_gold("long", 300)
	ProgressionManager.buy_weapon("long", "iron_mace")
	var span_scene: PackedScene = load("res://scenes/ui/stat_allocation_panel.tscn") as PackedScene
	var span: StatAllocationPanel = span_scene.instantiate() as StatAllocationPanel
	get_tree().root.add_child(span)
	await get_tree().process_frame
	span.setup("long", true)
	span.grab_initial_focus()
	_assert_true(get_tree().root.gui_get_focus_owner() != null, "Audit: StatAllocationPanel grabs focus cleanly when opened")
	var agi_row: Dictionary = span._rows["agi"] as Dictionary
	var agi_pips: Array = agi_row["pips"] as Array
	var lit_count: int = 0
	var unlit_col: Color = Color(0.18, 0.20, 0.25, 1.0)
	for p_var: Variant in agi_pips:
		if not (p_var as ColorRect).color.is_equal_approx(unlit_col):
			lit_count += 1
	var eff_agi: int = int(ProgressionManager.get_effective_stats("long")["agi"])
	_assert_true(lit_count == eff_agi, "Audit: Negative gear AGI (-1) lights exact pip count matching effective AGI (%d == %d)" % [lit_count, eff_agi])
	span.queue_free()
	await get_tree().process_frame

	# 5. VillageShop grabs initial focus and preserves non-null focus after buying Egg Roll
	var shop_scene: PackedScene = load("res://scenes/ui/village_shop.tscn") as PackedScene
	GameManager.selected_character_id = "long"
	var shop: VillageShopScreen = shop_scene.instantiate() as VillageShopScreen
	get_tree().root.add_child(shop)
	await get_tree().process_frame
	var shop_focus_before: Control = get_tree().root.gui_get_focus_owner()
	_assert_true(shop_focus_before != null and shop_focus_before.is_inside_tree(), "Audit: VillageShop grabs keyboard/gamepad focus on entry")
	shop._switch_tab("food")
	await get_tree().process_frame
	_assert_true(shop._item_buttons.size() == 1 and not shop._item_buttons[0].disabled, "Audit: VillageShop food tab enables Egg Roll buy button")
	shop._item_buttons[0].grab_focus()
	shop._item_buttons[0].pressed.emit()
	await get_tree().process_frame
	_assert_true(get_tree().root.gui_get_focus_owner() != null, "Audit: VillageShop preserves keyboard/gamepad focus after purchasing item")
	shop.queue_free()
	await get_tree().process_frame

	# 6. AttackTokenManager timeout not extended by request_token & cornered SlingImp fires instead of starving
	var host: Node2D = Node2D.new()
	get_tree().root.add_child(host)
	var tok_mgr: AttackTokenManager = AttackTokenManager.new()
	tok_mgr.token_timeout_sec = 0.5
	host.add_child(tok_mgr)
	var p_scene: PackedScene = load("res://characters/brother_base.tscn") as PackedScene
	var imp_scene: PackedScene = load("res://enemies/sling_imp.tscn") as PackedScene
	var player: PlayerFighter = p_scene.instantiate() as PlayerFighter
	player.global_position = Vector2(200.0, 750.0)
	host.add_child(player)
	var imp: EnemyFighter = imp_scene.instantiate() as EnemyFighter
	imp.token_manager = tok_mgr
	imp.target_player = player
	imp.stage_min_x = 120.0
	imp.global_position = Vector2(125.0, 750.0) # pinned against left wall within 75px (< 180px)
	host.add_child(imp)
	await get_tree().physics_frame

	_assert_true(tok_mgr.request_token(imp, player), "Audit: Cornered SlingImp acquires token")
	for _ti: int in range(20):
		tok_mgr._physics_process(0.02)
		tok_mgr.request_token(imp, player)
	_assert_true(tok_mgr.has_token(imp), "Audit: Token alive before 0.5s timeout (0.40s elapsed)")
	for _ti2: int in range(10):
		tok_mgr._physics_process(0.02)
	_assert_true(not tok_mgr.has_token(imp), "Audit: Repeated request_token during first 0.40s did NOT extend 0.50s token_timeout_sec")

	tok_mgr.token_timeout_sec = 3.2
	tok_mgr.request_token(imp, player)
	imp.attack_cooldown_timer = 0.0
	imp.state_machine.transition_to("approach")
	imp.state_machine.step(0.016)
	_assert_true(imp.state_machine.current_state_name == "attack", "Audit: Cornered SlingImp attacks instead of holding token forever")

	# 7. ForestStoneProjectile clears jump (z >= 58) & still damages grounded player if shooter died in flight
	var proj_scene: PackedScene = load("res://enemies/proj_forest_stone.tscn") as PackedScene
	var proj_jump: ForestStoneProjectile = proj_scene.instantiate() as ForestStoneProjectile
	host.add_child(proj_jump)
	proj_jump.setup(imp, 1, imp.archetype.primary_attack)
	proj_jump.global_position = player.global_position
	player.invuln_timer = 0.0
	player.z_height = 64.0
	var hp_jump: int = player.current_hp
	proj_jump._physics_process(0.016)
	_assert_true(player.current_hp == hp_jump and is_instance_valid(proj_jump), "Audit: Jumping player (z=64) clears SlingImp stone projectile")
	proj_jump.queue_free()

	var proj_orphan: ForestStoneProjectile = proj_scene.instantiate() as ForestStoneProjectile
	host.add_child(proj_orphan)
	proj_orphan.setup(imp, 1, imp.archetype.primary_attack)
	proj_orphan.global_position = player.global_position
	imp.queue_free()
	await get_tree().process_frame
	player.z_height = 0.0
	player.invuln_timer = 0.0
	var hp_ground: int = player.current_hp
	proj_orphan._physics_process(0.016)
	_assert_true(player.current_hp < hp_ground, "Audit: In-flight ForestStoneProjectile still hits grounded player after shooter is freed")

	# 8. ForestTrollBoss preserves 2.0s dizzy state on light hits and uses hurt_stagger on heavy stagger
	var troll_scene: PackedScene = load("res://enemies/bosses/forest_troll_boss.tscn") as PackedScene
	var boss: ForestTrollBoss = troll_scene.instantiate() as ForestTrollBoss
	boss.target_player = player
	boss.global_position = Vector2(360.0, 750.0)
	host.add_child(boss)
	await get_tree().physics_frame
	boss.invuln_timer = 0.0
	boss.state_machine.transition_to("dizzy")
	var jab: AttackData = player.stats_resource.combo_attacks[0]
	boss.receive_hit(player, jab)
	_assert_true(boss.is_dizzy and boss.state_machine.current_state_name == "dizzy", "Audit: ForestTrollBoss preserves dizzy punish window across light hits")
	var heavy: AttackData = player.stats_resource.combo_attacks[3]
	boss.invuln_timer = 0.0
	boss.receive_hit(player, heavy)
	_assert_true(boss.state_machine.current_state_name == "hurt" and boss.cutout_rig._active_clip == "hurt_stagger", "Audit: Heavy hit on ForestTrollBoss plays hurt_stagger cleanly")

	# 9. Playtest Regression: ui_accept mirrors J & Z, TitleScreen uses _input safely, BrotherSelect footer hints click
	var has_j_accept: bool = false
	var has_z_accept: bool = false
	for ev: InputEvent in InputMap.action_get_events(&"ui_accept"):
		if ev is InputEventKey:
			var kc: int = (ev as InputEventKey).keycode
			if kc == KEY_J:
				has_j_accept = true
			elif kc == KEY_Z:
				has_z_accept = true
	_assert_true(has_j_accept and has_z_accept, "Playtest Regression: ui_accept includes both J and Z attack/confirm keys")

	var title_scene_res: PackedScene = load(GameManager.SCENE_TITLE) as PackedScene
	var title_inst: TitleScreen = title_scene_res.instantiate() as TitleScreen
	host.add_child(title_inst)
	var wheel_ev: InputEventMouseButton = InputEventMouseButton.new()
	wheel_ev.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel_ev.pressed = true
	title_inst._input(wheel_ev)
	_assert_true(title_inst.has_method("_input") and not title_inst._starting, "Playtest Regression: TitleScreen handles _input and ignores scroll wheel")
	title_inst.queue_free()

	var select_scene_res: PackedScene = load(GameManager.SCENE_SELECT) as PackedScene
	var select_inst: BrotherSelectScreen = select_scene_res.instantiate() as BrotherSelectScreen
	host.add_child(select_inst)
	_assert_true(
		select_inst.start_hint.mouse_filter == Control.MOUSE_FILTER_STOP and select_inst.back_hint.mouse_filter == Control.MOUSE_FILTER_STOP,
		"Playtest Regression: BrotherSelect footer StartHint & BackHint accept mouse clicks"
	)
	var click_ev: InputEventMouseButton = InputEventMouseButton.new()
	click_ev.button_index = MOUSE_BUTTON_LEFT
	click_ev.pressed = true
	select_inst.start_hint.gui_input.emit(click_ev)
	_assert_true(select_inst._confirming, "Playtest Regression: Left-clicking BrotherSelect StartHint confirms fight start")
	select_inst.queue_free()

	player.current_hp = player.max_hp
	player.invuln_timer = 0.0
	player.z_height = 0.0
	player.z_velocity = 0.0
	player.receive_hit(boss, boss.club_slam_attack)
	_assert_true(
		player.state_machine.current_state_name == "knockdown" and player.invuln_timer >= 1.0 and not player.is_grounded(),
		"Playtest Regression: Knockdown grants immediate air i-frames preventing enemy juggle loops"
	)
	player.invuln_timer = 0.0
	player.z_height = 0.0
	player.z_velocity = 0.0
	player.state_machine.transition_to("idle")
	var light_atk: AttackData = AttackData.new()
	light_atk.damage = 8
	light_atk.hitstun_sec = 0.2
	light_atk.causes_knockdown = false
	light_atk.launch_z_velocity = 0.0
	player.receive_hit(boss, light_atk)
	_assert_true(
		player.state_machine.current_state_name == "hurt" and player.invuln_timer >= 0.15,
		"Playtest Regression: Non-knockdown hurt grants brief multi-hit mercy i-frames"
	)
	player.invuln_timer = 0.0

	# 10. Fluid Split-Limb Overhaul & Golden-Hour Stage 1 Lighting Regressions
	var all_actors: Array[String] = ["long", "pachai", "anong", "phouma", "bamboo_stalker", "boar_bruiser", "sling_imp", "forest_troll"]
	var split_ok: bool = true
	for aid: String in all_actors:
		var test_rig: CutoutRig = CutoutRig.new()
		host.add_child(test_rig)
		if not test_rig.setup_actor(aid) or not test_rig.has_split_limb_textures():
			split_ok = false
		test_rig.queue_free()
	_assert_true(split_ok, "Overhaul: All 8 actors load all 11 split-limb textures (pelvis + front/back thigh & shin)")

	var kick_rig: CutoutRig = CutoutRig.new()
	host.add_child(kick_rig)
	kick_rig.setup_actor("long")
	kick_rig.set_clip("long_roundhouse", 0.45, true)
	kick_rig._blend_elapsed = kick_rig._blend_duration
	kick_rig._clip_elapsed = 0.24
	kick_rig._evaluate_pose()
	var long_kick_rot: float = kick_rig.front_leg_pivot.rotation
	_assert_true(long_kick_rot < -1.2, "Overhaul: Long high roundhouse articulates front_leg_pivot skyward (rot=%.2f)" % long_kick_rot)

	kick_rig.setup_actor("pachai")
	kick_rig.set_clip("pachai_rising_kick", 0.45, true)
	kick_rig._blend_elapsed = kick_rig._blend_duration
	kick_rig._clip_elapsed = 0.24
	kick_rig._evaluate_pose()
	_assert_true(kick_rig.front_leg_pivot.rotation < -1.4, "Overhaul: PaChai rising tiger kick lifts front_leg_pivot (rot=%.2f)" % kick_rig.front_leg_pivot.rotation)

	kick_rig.setup_actor("anong")
	kick_rig.set_clip("anong_snap_kick", 0.45, true)
	kick_rig._blend_elapsed = kick_rig._blend_duration
	kick_rig._clip_elapsed = 0.24
	kick_rig._evaluate_pose()
	_assert_true(kick_rig.front_leg_pivot.rotation < -1.2, "Overhaul: Anong snap kick extends front_leg_pivot (rot=%.2f)" % kick_rig.front_leg_pivot.rotation)

	kick_rig.setup_actor("phouma")
	kick_rig.set_clip("phouma_stomp_kick", 0.45, true)
	kick_rig._blend_elapsed = kick_rig._blend_duration
	kick_rig._clip_elapsed = 0.24
	kick_rig._evaluate_pose()
	_assert_true(kick_rig.front_leg_pivot.rotation < -0.8, "Overhaul: Phouma stomp kick drives front_leg_pivot (rot=%.2f)" % kick_rig.front_leg_pivot.rotation)

	var enemy_idle_ok: bool = true
	var enemy_hip_offsets: Array[float] = []
	for eid: String in ["bamboo_stalker", "boar_bruiser", "sling_imp", "forest_troll"]:
		kick_rig.setup_actor(eid)
		kick_rig._anim_time = 0.35
		kick_rig.set_clip("idle", 0.5, true)
		kick_rig._blend_elapsed = kick_rig._blend_duration
		kick_rig._evaluate_pose()
		var y0: float = kick_rig.hip_pivot.position.y
		var a0: float = kick_rig.arm_front_pivot.rotation
		kick_rig.step_pose(0.45, false)
		var moved: bool = absf(kick_rig.hip_pivot.position.y - y0) > 0.2 or absf(kick_rig.arm_front_pivot.rotation - a0) > 0.01
		if not moved:
			enemy_idle_ok = false
		enemy_hip_offsets.append(kick_rig.torso_pivot.rotation)
	_assert_true(enemy_idle_ok and absf(enemy_hip_offsets[0] - enemy_hip_offsets[3]) > 0.02, "Overhaul: All 4 enemy archetypes animate distinct standing idle stances")
	kick_rig.queue_free()

	var lit_stage: Node2D = (load("res://levels/stage_01_bamboo.tscn") as PackedScene).instantiate() as Node2D
	get_tree().root.add_child(lit_stage)
	await get_tree().process_frame
	_assert_true(
		lit_stage.get_node_or_null("AmbientShade") is CanvasModulate
		and lit_stage.get_node_or_null("StageLighting/SpiritMarkerLanternLight") is PointLight2D
		and lit_stage.get_node_or_null("StageLighting/CombatFlashLight") is PointLight2D
		and lit_stage.get_node_or_null("GroundPlane/TrailTiles/DappledCanopyShadow") != null
		and lit_stage.get_node_or_null("AtmosphereOverlay/VolumetricSunbeams") != null
		and lit_stage.get_node_or_null("MistFar") is Parallax2D
		and lit_stage.get_node_or_null("AtmosphereOverlay/CinematicVignette") != null,
		"Overhaul: Stage 1 instantiates golden-hour CanvasModulate, PointLight2D pools, dappled shadows, mist & volumetric rays"
	)
	lit_stage.queue_free()
	await get_tree().process_frame

	ProgressionManager.reset_progress(true)
	ProgressionManager.save_path = orig_path
	host.queue_free()
	await get_tree().process_frame


