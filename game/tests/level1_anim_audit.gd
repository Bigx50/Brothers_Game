extends Node
## Deterministic Level 1 Art & Animation Audit verifying Section 5 checks from level1_art_animation_plan.md.

var _passed: int = 0
var _failures: Array[String] = []


func run_audit() -> int:
	print("=== BROTHERS Level 1 Art & Animation Manifest Audit ===")
	await get_tree().process_frame
	GameManager.ensure_translations_loaded()

	await _audit_manifest_and_hitboxes()
	_audit_attack_timing_sync()
	await _audit_stage1_hierarchy_and_props()
	await _audit_boss_choreography_and_scripts()

	print("=== Level 1 Audit Summary: %d passed, %d failed ===" % [_passed, _failures.size()])
	if not _failures.is_empty():
		for msg: String in _failures:
			push_error("AUDIT FAIL: %s" % msg)
		return 1
	print("ALL LEVEL 1 ART & ANIMATION CHECKS PASSED!")
	return 0


func _assert_true(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(label)
		print("  [FAIL] %s" % label)


func _audit_manifest_and_hitboxes() -> void:
	print("-> Auditing animation_manifest.json across all 4 brothers, 3 minions, and ForestTrollBoss...")
	var manifest: Dictionary = AnimClipSpec.load_manifest()
	var actors: Dictionary = manifest.get("actors", {}) as Dictionary
	var expected_actors: Array[String] = [
		"long", "pachai", "anong", "phouma",
		"bamboo_stalker", "boar_bruiser", "sling_imp", "forest_troll"
	]
	for actor_id: String in expected_actors:
		_assert_true(actors.has(actor_id), "Manifest contains actor '%s'" % actor_id)

	var host: Node2D = Node2D.new()
	get_tree().root.add_child(host)

	var scene_map: Dictionary = {
		"long": "res://characters/brother_base.tscn",
		"pachai": "res://characters/brother_base.tscn",
		"anong": "res://characters/brother_base.tscn",
		"phouma": "res://characters/brother_base.tscn",
		"bamboo_stalker": "res://enemies/bamboo_stalker.tscn",
		"boar_bruiser": "res://enemies/boar_bruiser.tscn",
		"sling_imp": "res://enemies/sling_imp.tscn",
		"forest_troll": "res://enemies/bosses/forest_troll_boss.tscn",
	}

	for actor_id: String in expected_actors:
		var packed: PackedScene = load(String(scene_map[actor_id])) as PackedScene
		var fighter: FighterBase = packed.instantiate() as FighterBase
		if fighter is PlayerFighter:
			(fighter as PlayerFighter).character_id = actor_id
		host.add_child(fighter)
		await get_tree().process_frame

		# Section 3.1 FighterRoot Scene Tree Contract
		_assert_true(fighter.get_node_or_null("GroundShadow") != null, "%s has GroundShadow" % actor_id)
		_assert_true(fighter.get_node_or_null("VisualPivot/BodySprite") != null, "%s has VisualPivot/BodySprite" % actor_id)
		_assert_true(fighter.get_node_or_null("VisualPivot/WeaponSocket") != null, "%s has VisualPivot/WeaponSocket" % actor_id)
		_assert_true(fighter.get_node_or_null("VisualPivot/HitboxPivot/Hitbox") != null, "%s has HitboxPivot/Hitbox" % actor_id)
		_assert_true(fighter.get_node_or_null("VisualPivot/Hurtbox") != null, "%s has VisualPivot/Hurtbox" % actor_id)
		_assert_true(fighter.get_node_or_null("VisualPivot/VfxSocket") != null, "%s has VisualPivot/VfxSocket" % actor_id)
		_assert_true(fighter.get_node_or_null("AnimationPlayer") != null, "%s has AnimationPlayer" % actor_id)
		var at: AnimationTree = fighter.get_node_or_null("AnimationTree") as AnimationTree
		_assert_true(at != null and at.active and at.tree_root is AnimationNodeStateMachine, "%s has active AnimationTree with AnimationNodeStateMachine" % actor_id)
		_assert_true(fighter.get_node_or_null("ExpressionController") != null, "%s has ExpressionController" % actor_id)
		if fighter is PlayerFighter:
			_assert_true(fighter.get_node_or_null("PlayerRing") != null, "%s has PlayerRing" % actor_id)

		var body: Sprite2D = fighter.get_node("VisualPivot/BodySprite") as Sprite2D
		var mat: ShaderMaterial = body.material as ShaderMaterial
		_assert_true(mat != null and mat.resource_local_to_scene, "%s BodySprite uses per-instance ShaderMaterial" % actor_id)

		var composite: CanvasGroup = fighter.get_node_or_null("VisualPivot/CharacterComposite") as CanvasGroup
		var cmat: ShaderMaterial = composite.material as ShaderMaterial if composite != null else null
		_assert_true(composite != null and cmat != null and cmat.resource_local_to_scene, "%s VisualPivot/CharacterComposite CanvasGroup uses per-instance SoR4 cel ShaderMaterial" % actor_id)
		_assert_true(fighter.cutout_rig != null and fighter.cutout_rig.has_valid_textures(), "%s CutoutRig loaded painted SoR4 modular textures" % actor_id)

		# Verify every manifest clip exists, never keys Hitbox/CollisionShape2D:disabled (combat states own hitboxes),
		# and keeps declared hitbox_frames strictly before the final recovery frame.
		var spec: Dictionary = actors[actor_id] as Dictionary
		var clips: Dictionary = spec.get("clips", {}) as Dictionary
		var ap: AnimationPlayer = fighter.get_node("AnimationPlayer") as AnimationPlayer
		for clip_key_var: Variant in clips.keys():
			var clip_name: String = String(clip_key_var)
			var clip_spec: Dictionary = clips[clip_name] as Dictionary
			_assert_true(ap.has_animation(StringName(clip_name)), "%s AnimationPlayer has clip '%s'" % [actor_id, clip_name])
			var anim: Animation = ap.get_animation(StringName(clip_name))
			var track_idx: int = anim.find_track(AnimClipSpec.HITBOX_DISABLED_PATH, Animation.TYPE_VALUE)
			_assert_true(track_idx == -1, "%s '%s' has no baked Hitbox/CollisionShape2D:disabled track" % [actor_id, clip_name])
			var hb_frames: Array = clip_spec.get("hitbox_frames", []) as Array
			if not hb_frames.is_empty():
				var frame_count: int = int(clip_spec.get("frames", 1))
				var valid_window: bool = true
				for hf: Variant in hb_frames:
					var frame_idx: int = int(hf)
					if frame_idx < 0 or frame_idx >= frame_count - 1:
						valid_window = false
				_assert_true(valid_window, "%s '%s' manifest hitbox_frames end before final recovery frame" % [actor_id, clip_name])

		fighter.queue_free()
		await get_tree().process_frame

	host.queue_free()
	await get_tree().process_frame


func _audit_stage1_hierarchy_and_props() -> void:
	print("-> Auditing Section 3.2 Stage01BambooHollow hierarchy, Y-sort, WorldEnvironment, and destructible Kawm basket...")
	var stage_scene: PackedScene = load("res://levels/stage_01_bamboo.tscn") as PackedScene
	var stage: Node2D = stage_scene.instantiate() as Node2D
	get_tree().root.add_child(stage)
	await get_tree().process_frame

	_assert_true(stage.get_node_or_null("WorldEnvironment") is WorldEnvironment, "Stage has WorldEnvironment color grading")
	_assert_true(stage.get_node_or_null("ParallaxSky") is Parallax2D, "Stage has ParallaxSky")
	_assert_true(stage.get_node_or_null("ParallaxKarstMountains") is Parallax2D, "Stage has ParallaxKarstMountains")
	_assert_true(stage.get_node_or_null("ParallaxHmongVillage") is Parallax2D, "Stage has ParallaxHmongVillage")
	_assert_true(stage.get_node_or_null("ParallaxBambooMid") is Parallax2D, "Stage has ParallaxBambooMid")
	_assert_true(stage.get_node_or_null("GroundPlane/TrailTiles") != null, "Stage has GroundPlane/TrailTiles")
	_assert_true(stage.get_node_or_null("GroundPlane/WalkableBounds") is StaticBody2D, "Stage has GroundPlane/WalkableBounds")
	var ysort: Node2D = stage.get_node_or_null("YSortEntities") as Node2D
	_assert_true(ysort != null and ysort.y_sort_enabled, "Stage has YSortEntities with y_sort_enabled=true")
	_assert_true(stage.get_node_or_null("ForegroundBamboo") is Parallax2D, "Stage has ForegroundBamboo")
	_assert_true(stage.get_node_or_null("AtmosphereOverlay") is CanvasLayer, "Stage has AtmosphereOverlay CanvasLayer")

	# Destructible Kawm Basket spawns Egg Roll on break
	var kawm_scene: PackedScene = load("res://art/props/stage_01/prop_kawm_basket.tscn") as PackedScene
	var kawm: BreakableProp = kawm_scene.instantiate() as BreakableProp
	kawm.drop_type = "egg_roll"
	kawm.global_position = Vector2(600.0, 760.0)
	ysort.add_child(kawm)
	await get_tree().process_frame

	var before_children: int = ysort.get_child_count()
	kawm.receive_prop_hit(null, null)
	kawm.receive_prop_hit(null, null)
	await get_tree().process_frame
	_assert_true(ysort.get_child_count() > before_children, "Breaking PropKawmBasket spawns Egg Roll pickup + DustPuff")

	stage.queue_free()
	await get_tree().process_frame


func _audit_boss_choreography_and_scripts() -> void:
	print("-> Auditing ForestTrollBoss choreography, >= 0.30s telegraph lead, and script tr() hooks...")
	var captured_lines: Array[String] = []
	var on_callout: Callable = func(_spk: String, line_id: String, _mood: String, _banner: bool) -> void:
		captured_lines.append(line_id)
	CombatEventBus.callout_requested.connect(on_callout)

	var host: Node2D = Node2D.new()
	get_tree().root.add_child(host)

	var player_scene: PackedScene = load("res://characters/brother_base.tscn") as PackedScene
	var troll_scene: PackedScene = load("res://enemies/bosses/forest_troll_boss.tscn") as PackedScene
	var player: PlayerFighter = player_scene.instantiate() as PlayerFighter
	player.character_id = "long"
	player.global_position = Vector2(4600.0, 770.0)
	host.add_child(player)

	var boss: ForestTrollBoss = troll_scene.instantiate() as ForestTrollBoss
	boss.target_player = player
	boss.global_position = Vector2(4900.0, 770.0)
	host.add_child(boss)
	await get_tree().physics_frame

	# 0. ForestTrollBoss attacks bind directly to forest_troll.tres (no hardcoded shadow definitions)
	_assert_true(
		boss.archetype != null
		and boss.club_slam_attack == boss.archetype.primary_attack
		and boss.club_sweep_attack == boss.archetype.secondary_attack
		and boss.bull_charge_attack == boss.archetype.tertiary_attack,
		"ForestTrollBoss loads all 3 attacks directly from forest_troll.tres"
	)

	# 1. intro_drop triggers troll_intro_01 on landing
	boss.start_boss_intro()
	for _i: int in range(60):
		boss.step_vertical_z(1.0 / 60.0)
		boss.state_machine.step(1.0 / 60.0)
	_assert_true(captured_lines.has("troll_intro_01"), "ForestTrollBoss intro_drop fires tr('troll_intro_01')")
	_assert_true(tr("troll_intro_01") == "FOUR SNACKS. ONE TROLL.", "troll_intro_01 resolves cleanly")

	# 2. attack_club_slam spawns telegraph_ring with lead >= 0.30s
	boss.state_machine.transition_to("attack")
	_assert_true(boss.last_telegraph_lead_sec >= 0.30, "ForestTrollBoss attack_club_slam telegraph lead >= 0.30s")

	# 3. <= 50% HP triggers enrage_half_hp + troll_hurt_01 + 15% cadence boost
	boss.invuln_timer = 0.0
	var half_hit: AttackData = AttackData.new()
	half_hit.damage = int(boss.max_hp / 2) + 20
	half_hit.causes_knockdown = true
	boss.receive_hit(player, half_hit)
	_assert_true(boss.enraged, "ForestTrollBoss enrages at <= 50% HP")
	_assert_true(captured_lines.has("troll_hurt_01"), "ForestTrollBoss enrage fires tr('troll_hurt_01')")
	_assert_true(is_equal_approx(boss.get_cadence_multiplier(), 1.15), "ForestTrollBoss enrage speeds cadence by 15%")

	# 4. Defeat triggers defeat_collapse + long_troll_01
	boss.invuln_timer = 0.0
	var ko_hit: AttackData = AttackData.new()
	ko_hit.damage = 999
	ko_hit.causes_knockdown = true
	boss.receive_hit(player, ko_hit)
	_assert_true(captured_lines.has("long_troll_01"), "ForestTrollBoss defeat_collapse fires tr('long_troll_01')")
	_assert_true(tr("long_troll_01") == "Bamboo's clear. Shaman's next.", "long_troll_01 resolves cleanly")

	CombatEventBus.callout_requested.disconnect(on_callout)
	host.queue_free()
	await get_tree().process_frame


func _audit_attack_timing_sync() -> void:
	print("-> Auditing AttackData windows against 12 FPS animation_manifest.json (<= 1 frame tolerance)...")
	var manifest: Dictionary = AnimClipSpec.load_manifest()
	var fps: float = float(manifest.get("fps", 12))
	var frame_tol: float = (1.0 / maxf(1.0, fps)) + 0.005

	var brothers: Array[String] = ["long", "pachai", "anong", "phouma"]
	for cid: String in brothers:
		var stats: CharacterStatsResource = load("res://data/characters/%s.tres" % cid) as CharacterStatsResource
		_assert_true(stats != null, "Loaded CharacterStatsResource for '%s'" % cid)
		if stats == null:
			continue
		for idx: int in range(stats.combo_attacks.size()):
			_assert_attack_matches_manifest(cid, "attack_%d" % (idx + 1), stats.combo_attacks[idx], frame_tol)
		_assert_attack_matches_manifest(cid, "air_attack", stats.air_attack, frame_tol)
		_assert_attack_matches_manifest(cid, "special_1", stats.special_1, frame_tol)
		_assert_attack_matches_manifest(cid, "special_2", stats.special_2, frame_tol)
		_assert_attack_matches_manifest(cid, "grab_throw", stats.grab_throw_attack, frame_tol)

	var enemies: Array[String] = ["bamboo_stalker", "boar_bruiser", "sling_imp", "forest_troll"]
	for eid: String in enemies:
		var arch: EnemyArchetypeResource = load("res://data/enemies/%s.tres" % eid) as EnemyArchetypeResource
		_assert_true(arch != null, "Loaded EnemyArchetypeResource for '%s'" % eid)
		if arch == null:
			continue
		var attacks: Array[AttackData] = []
		if arch.primary_attack != null:
			attacks.append(arch.primary_attack)
		if arch.secondary_attack != null:
			attacks.append(arch.secondary_attack)
		if arch.tertiary_attack != null:
			attacks.append(arch.tertiary_attack)
		_assert_true(not attacks.is_empty(), "%s archetype defines at least one AttackData" % eid)
		var actor_spec: Dictionary = AnimClipSpec.get_actor_spec(eid)
		var clips: Dictionary = actor_spec.get("clips", {}) as Dictionary
		for atk: AttackData in attacks:
			_assert_true(clips.has(atk.attack_id), "%s attack_id '%s' exists in animation_manifest.json" % [eid, atk.attack_id])
			if clips.has(atk.attack_id):
				_assert_attack_matches_manifest(eid, atk.attack_id, atk, frame_tol)


func _assert_attack_matches_manifest(actor_id: String, clip_name: String, atk: AttackData, frame_tol: float) -> void:
	_assert_true(atk != null, "%s '%s' AttackData is non-null" % [actor_id, clip_name])
	if atk == null:
		return
	var expected: Dictionary = AnimClipSpec.get_clip_timing(actor_id, clip_name)
	var exp_w: float = float(expected.get("windup_sec", 0.0))
	var exp_a: float = float(expected.get("active_sec", 0.0))
	var exp_r: float = float(expected.get("recovery_sec", 0.0))
	var dw: float = absf(atk.windup_sec - exp_w)
	var da: float = absf(atk.active_sec - exp_a)
	var dr: float = absf(atk.recovery_sec - exp_r)
	_assert_true(
		dw <= frame_tol and da <= frame_tol and dr <= frame_tol,
		"%s '%s' timing (%.3f/%.3f/%.3f) matches manifest (%.3f/%.3f/%.3f) within 1 frame" % [
			actor_id, clip_name, atk.windup_sec, atk.active_sec, atk.recovery_sec, exp_w, exp_a, exp_r
		]
	)
