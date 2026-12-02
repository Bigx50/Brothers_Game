class_name CharacterStatsResource
extends Resource
## Base stats, visual identity, callout IDs, and move definitions for a playable brother.

@export var character_id: String = "long"
@export var name_line_id: String = "ui_brother_long_01"
@export var role_line_id: String = "ui_role_long_01"
@export var primary_color: Color = Color(0.95, 0.72, 0.06, 1.0)
@export var accent_color: Color = Color(0.12, 0.12, 0.14, 1.0)
@export var secondary_color: Color = Color(0.16, 0.24, 0.42, 1.0)
@export var body_scale: Vector2 = Vector2(1.0, 1.0)

@export var base_max_hp: int = 120
@export var base_move_speed: float = 340.0
@export var base_jump_velocity: float = 640.0
@export var base_str: int = 6
@export var base_def: int = 5
@export var base_spi: int = 5
@export var base_agi: int = 8
@export var reach_multiplier: float = 1.0
@export var grab_damage_bonus: float = 1.0
@export var grab_range_bonus: float = 0.0

@export var combo_attacks: Array[AttackData] = []
@export var air_attack: AttackData
@export var special_1: AttackData
@export var special_2: AttackData
@export var grab_throw_attack: AttackData

@export var join_callout_id: String = ""
@export var hurt_callout_id: String = ""
@export var food_callout_id: String = ""
@export var combo_taunt_id: String = ""
@export var wave_taunt_id: String = ""
@export var pipe_taunt_id: String = ""
@export var special_1_name_id: String = ""
@export var special_2_name_id: String = ""


func get_portrait_path(mood: String) -> String:
	return "res://assets/portraits/%s_%s.png" % [character_id, mood]
