class_name WeaponDataResource
extends Resource
## Data-driven permanent weapon definition for Castle Crashers–style per-brother Armory.

@export var weapon_id: String = "bare_fists"
@export var name_line_id: String = "ui_wpn_fists_01"
@export var desc_line_id: String = "ui_wpn_fists_desc_01"
@export var required_level: int = 1
@export var shop_cost: int = 0
@export var sprite_path: String = "res://art/weapons/bare_fists.png"
@export var show_in_hand: bool = false
@export var bonus_str: int = 0
@export var bonus_def: int = 0
@export var bonus_spi: int = 0
@export var bonus_agi: int = 0
@export var reach_bonus: float = 0.0
@export var knockback_bonus: float = 0.0
@export var meter_gain_bonus: float = 0.0
@export var element_proc: String = ""
