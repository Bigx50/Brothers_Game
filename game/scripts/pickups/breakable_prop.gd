class_name BreakableProp
extends Node2D
## Destructible highland prop (Kawm Basket / Mountain Market Crate) with 2-frame wobble & item drop.

const OUTLINE_SHADER: Shader = preload("res://shaders/character_outline_flash.gdshader")
const EGG_ROLL_SCENE: PackedScene = preload("res://art/props/stage_01/item_egg_roll.tscn")
const METAL_PIPE_SCENE: PackedScene = preload("res://art/props/stage_01/item_metal_pipe.tscn")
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


func receive_prop_hit(_attacker: FighterBase, _attack: AttackData) -> void:
	if _broken:
		return
	_hits_taken += 1
	_flash_timer = 0.08
	if _mat != null:
		_mat.set_shader_parameter(&"flash_amount", 1.0)
	if _hits_taken >= max_hits:
		_break_open()
	else:
		_wobble_timer = 0.18
		if sprite != null:
			sprite.frame = 1


func _break_open() -> void:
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
			item.global_position = global_position
			get_parent().add_child(item)
		elif drop_type == "pipe":
			var item: Node2D = METAL_PIPE_SCENE.instantiate() as Node2D
			item.global_position = global_position
			get_parent().add_child(item)
