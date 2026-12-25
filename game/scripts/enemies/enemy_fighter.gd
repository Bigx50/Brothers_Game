class_name EnemyFighter
extends FighterBase
## Stage enemy controller driven by EnemyArchetypeResource, AnimationPlayer, and AttackTokenManager.

const PROJ_STONE_SCENE: PackedScene = preload("res://enemies/proj_forest_stone.tscn")
const GOLD_COIN_SCENE: PackedScene = preload("res://art/props/stage_01/item_gold_coin.tscn")
const WEAPON_DROP_SCENE: PackedScene = preload("res://art/props/stage_01/item_weapon_drop.tscn")

@export var archetype: EnemyArchetypeResource

var token_manager: AttackTokenManager
var target_player: PlayerFighter
var attack_cooldown_timer: float = 0.0
var _reward_emitted: bool = false
var _alt_attack_toggle: bool = false


func _ready() -> void:
	team = "enemy"
	super._ready()
	add_to_group("enemies")
	if archetype != null:
		apply_archetype(archetype)
	if state_machine != null:
		state_machine.setup(self)


func _exit_tree() -> void:
	release_attack_token()


func apply_archetype(next_arch: EnemyArchetypeResource) -> void:
	archetype = next_arch
	max_hp = archetype.max_hp
	current_hp = max_hp
	move_speed = archetype.move_speed
	var mapped_id: String = archetype.archetype_id
	if mapped_id == "bamboo_bandit" or mapped_id == "shadow_stalker":
		mapped_id = "bamboo_stalker"
	load_actor_visuals(mapped_id)


func _physics_process(delta: float) -> void:
	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer = maxf(0.0, attack_cooldown_timer - delta)
	if target_player == null or not is_instance_valid(target_player):
		target_player = _find_nearest_player()
	super._physics_process(delta)


func is_grabbable() -> bool:
	return archetype == null or not archetype.is_boss


func is_ranged_minion() -> bool:
	return actor_id == "sling_imp"


func get_walk_clip_name() -> String:
	if actor_id == "sling_imp":
		return "hop_move"
	if actor_id == "forest_troll":
		return "walk_stomp"
	return "walk"


func fire_sling_projectile(attack: AttackData) -> void:
	if get_parent() == null:
		return
	var proj: ForestStoneProjectile = PROJ_STONE_SCENE.instantiate() as ForestStoneProjectile
	get_parent().add_child(proj)
	proj.setup(self, facing, attack)


func request_attack_token() -> bool:
	if archetype != null and archetype.is_boss:
		return true
	if token_manager == null or target_player == null:
		return true
	return token_manager.request_token(self, target_player)


func release_attack_token() -> void:
	if token_manager != null:
		token_manager.release_token(self)


func choose_next_attack() -> AttackData:
	if archetype == null:
		return null
	if archetype.secondary_attack != null:
		_alt_attack_toggle = not _alt_attack_toggle
		return archetype.secondary_attack if _alt_attack_toggle else archetype.primary_attack
	return archetype.primary_attack


func face_target() -> void:
	if target_player == null:
		return
	facing = 1 if target_player.global_position.x >= global_position.x else -1


func _on_hit_received(_attacker: FighterBase, attack: AttackData, _final_damage: int) -> void:
	hitbox.deactivate()
	set_telegraph(0.0)
	release_attack_token()

	if current_hp <= 0:
		is_dead = true
		release_grab()
		if not _reward_emitted and archetype != null:
			_reward_emitted = true
			CombatEventBus.enemy_defeated.emit(archetype.xp_reward, archetype.score_reward)
			_spawn_enemy_loot()
		state_machine.transition_to("knockdown", {"fatal": true})
		defeated.emit(self)
		return

	if attack.causes_knockdown or not is_grounded():
		release_grab()
		state_machine.transition_to("knockdown", {"fatal": false})
	else:
		hitstun_timer = attack.hitstun_sec
		state_machine.transition_to("hurt")


func _spawn_enemy_loot() -> void:
	if get_parent() == null:
		return
	var coin_count: int = 2 if actor_id == "boar_bruiser" else 1
	var coin_val: int = 14 if actor_id == "boar_bruiser" else 10
	for i: int in range(coin_count):
		var coin: GoldCoinPickup = GOLD_COIN_SCENE.instantiate() as GoldCoinPickup
		coin.global_position = Vector2(clampf(global_position.x, stage_min_x + 20.0, stage_max_x - 20.0), clampf(global_position.y, lane_min_y, lane_max_y))
		get_parent().add_child(coin)
		coin.setup(coin_val, Vector2(randf_range(-95.0, 95.0), randf_range(-34.0, 34.0)), stage_min_x + 20.0, stage_max_x - 20.0)
	var owner_id: String = target_player.character_id if (target_player != null and is_instance_valid(target_player)) else GameManager.selected_character_id
	if actor_id == "boar_bruiser" and not ProgressionManager.has_weapon(owner_id, "iron_mace") and not _has_pending_weapon_drop("iron_mace"):
		var wdrop: WeaponPickup = WEAPON_DROP_SCENE.instantiate() as WeaponPickup
		wdrop.weapon_id = "iron_mace"
		wdrop.global_position = Vector2(
			clampf(global_position.x + 36.0, stage_min_x + 24.0, stage_max_x - 24.0),
			clampf(global_position.y + 8.0, lane_min_y, lane_max_y)
		)
		get_parent().add_child(wdrop)


func _has_pending_weapon_drop(wid: String) -> bool:
	if get_parent() == null:
		return false
	for sibling: Node in get_parent().get_children():
		if sibling is WeaponPickup and (sibling as WeaponPickup).weapon_id == wid and is_instance_valid(sibling) and not sibling.is_queued_for_deletion():
			return true
	return false


func _find_nearest_player() -> PlayerFighter:
	var best: PlayerFighter = null
	var best_d: float = INF
	for node: Node in get_tree().get_nodes_in_group("players"):
		if node is PlayerFighter:
			var candidate: PlayerFighter = node as PlayerFighter
			if candidate.is_dead:
				continue
			var d: float = global_position.distance_squared_to(candidate.global_position)
			if d < best_d:
				best_d = d
				best = candidate
	return best
