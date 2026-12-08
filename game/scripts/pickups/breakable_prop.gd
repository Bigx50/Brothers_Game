class_name BreakableProp
extends Node2D
## Destructible highland prop (Kawm Basket / Mountain Market Crate) with 2-frame wobble & item drop.

const OUTLINE_SHADER: Shader = preload("res://shaders/character_outline_flash.gdshader")
const EGG_ROLL_SCENE: PackedScene = preload("res://art/props/stage_01/item_egg_roll.tscn")
const METAL_PIPE_SCENE: PackedScene = preload("res://art/props/stage_01/item_metal_pipe.tscn")
const GOLD_COIN_SCENE: PackedScene = preload("res://art/props/stage_01/item_gold_coin.tscn")
const WEAPON_DROP_SCENE: PackedScene = preload("res://art/props/stage_01/item_weapon_drop.tscn")
const VFX_DUST_PUFF: PackedScene = preload("res://vfx/dust_puff.tscn")

@export_enum("egg_roll", "pipe", "none") var drop_type: String = "egg_roll"
@export var max_hits: int = 2

var _hits_taken: int = 0
var _broken: bool = false
var _wobble_timer: float = 0.0
var _flash_timer: float = 0.0
var _despawn_timer: float = 0.0
var _mat: ShaderMaterial

@onready var sprite: Sprite2D = $Sprite2D
@onready var hurt_area: Area2D = $PropHurtbox


func _ready() -> void:
	add_to_group("breakable_props")
	if sprite != null:
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = OUTLINE_SHADER
		mat.resource_local_to_scene = true
		mat.set_shader_parameter(&"outline_width", 2.0)
		sprite.material = mat
		_mat = mat
		sprite.frame = 0
	if hurt_area != null:
		hurt_area.collision_layer = 16
		hurt_area.collision_mask = 0


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _mat != null:
			_mat.set_shader_parameter(&"flash_amount", 1.0 if _flash_timer > 0.0 else 0.0)
	if _wobble_timer > 0.0 and not _broken:
		_wobble_timer = maxf(0.0, _wobble_timer - delta)
		if sprite != null:
			sprite.frame = 1 if _wobble_timer > 0.0 else 0
	if _broken:
		_despawn_timer += delta
		modulate.a = clampf(1.0 - (_despawn_timer / 0.6), 0.0, 1.0)
		if _despawn_timer >= 0.6:
			queue_free()


func receive_prop_hit(attacker: FighterBase, _attack: AttackData) -> void:
	if _broken:
		return
	_hits_taken += 1
	_flash_timer = 0.08
	if _mat != null:
		_mat.set_shader_parameter(&"flash_amount", 1.0)
	if _hits_taken >= max_hits:
		var attacker_id: String = (attacker as PlayerFighter).character_id if attacker is PlayerFighter else GameManager.selected_character_id
		var lo: float = attacker.stage_min_x + 20.0 if attacker != null else 100.0
		var hi: float = attacker.stage_max_x - 20.0 if attacker != null else 5340.0
		_break_open(attacker_id, lo, hi)
	else:
		_wobble_timer = 0.18
		if sprite != null:
			sprite.frame = 1


func _has_pending_weapon_drop(wid: String) -> bool:
	if get_parent() == null:
		return false
	for sibling: Node in get_parent().get_children():
		if sibling is WeaponPickup and (sibling as WeaponPickup).weapon_id == wid and is_instance_valid(sibling) and not sibling.is_queued_for_deletion():
			return true
	return false


func _break_open(owner_id: String = GameManager.selected_character_id, min_x_bound: float = 100.0, max_x_bound: float = 5340.0) -> void:
	_broken = true
	AudioManager.play_sfx("prop_break")
	if sprite != null:
		sprite.frame = 2
	if hurt_area != null:
		hurt_area.set_deferred(&"monitorable", false)
	if get_parent() != null:
		var puff: DustPuffVfx = VFX_DUST_PUFF.instantiate() as DustPuffVfx
		puff.global_position = global_position
		get_parent().add_child(puff)
		puff.setup(1.05)
		if drop_type == "egg_roll":
			var item: Node2D = EGG_ROLL_SCENE.instantiate() as Node2D
			item.global_position = Vector2(clampf(global_position.x, min_x_bound, max_x_bound), clampf(global_position.y, 620.0, 955.0))
			get_parent().add_child(item)
		elif drop_type == "pipe":
			var item: Node2D = METAL_PIPE_SCENE.instantiate() as Node2D
			item.global_position = Vector2(clampf(global_position.x, min_x_bound, max_x_bound), clampf(global_position.y, 620.0, 955.0))
			get_parent().add_child(item)
			if not ProgressionManager.has_weapon(owner_id, "bamboo_bo") and not _has_pending_weapon_drop("bamboo_bo"):
				var wdrop: WeaponPickup = WEAPON_DROP_SCENE.instantiate() as WeaponPickup
				wdrop.weapon_id = "bamboo_bo"
				wdrop.global_position = Vector2(clampf(global_position.x + 54.0, min_x_bound, max_x_bound), clampf(global_position.y + 14.0, 620.0, 955.0))
				get_parent().add_child(wdrop)
		for ci: int in range(2):
			var coin: GoldCoinPickup = GOLD_COIN_SCENE.instantiate() as GoldCoinPickup
			coin.global_position = Vector2(clampf(global_position.x, min_x_bound, max_x_bound), clampf(global_position.y, 620.0, 955.0))
			get_parent().add_child(coin)
			coin.setup(8, Vector2((-70.0 if ci == 0 else 70.0), randf_range(-28.0, 28.0)), min_x_bound, max_x_bound)
