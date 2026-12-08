class_name WeaponPickup
extends Node2D
## Glowing permanent weapon drop unlocking & equipping a Castle Crashers–style weapon into the brother's Armory.

@export var weapon_id: String = "bamboo_bo"

var _collected: bool = false
var _bob_t: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D


func setup(next_weapon_id: String) -> void:
	weapon_id = next_weapon_id
	var wpn: WeaponDataResource = ProgressionManager.get_weapon_resource(weapon_id)
	if sprite != null and wpn != null and ResourceLoader.exists(wpn.sprite_path):
		sprite.texture = load(wpn.sprite_path) as Texture2D


func _ready() -> void:
	global_position.y = clampf(global_position.y, 620.0, 955.0)
	setup(weapon_id)


func _physics_process(delta: float) -> void:
	if _collected:
		return
	_bob_t += delta
	if sprite != null:
		sprite.position.y = -38.0 + sin(_bob_t * 4.0) * 6.0
		sprite.rotation = sin(_bob_t * 2.5) * 0.08
	if get_tree() == null:
		return
	for node: Node in get_tree().get_nodes_in_group("players"):
		if not (node is PlayerFighter):
			continue
		var p: PlayerFighter = node as PlayerFighter
		if not p.is_dead and p.z_height <= 36.0 and global_position.distance_to(p.global_position) <= 68.0 and absf(global_position.y - p.global_position.y) <= 44.0:
			collect_for(p)
			return


func collect_for(player: PlayerFighter) -> void:
	if _collected or player == null:
		return
	_collected = true
	var wpn: WeaponDataResource = ProgressionManager.get_weapon_resource(weapon_id)
	var newly_unlocked: bool = ProgressionManager.unlock_weapon(player.character_id, weapon_id, true)
	player.refresh_progression_stats()
	if newly_unlocked:
		AudioManager.play_sfx("level_up", 0.05)
		var label: String = GameManager.format_line("ui_weapon_found_01", {"name": tr(wpn.name_line_id)})
		CombatEventBus.banner_text_requested.emit(label, Color(1.0, 0.88, 0.25, 1.0))
	else:
		AudioManager.play_sfx("pickup", 0.05)
	queue_free()
