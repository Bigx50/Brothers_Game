class_name EnemyArchetypeResource
extends Resource
## Data-driven enemy / boss configuration for Stage 1 and beyond.

@export var archetype_id: String = "bamboo_bandit"
@export var display_name_id: String = ""
@export var is_boss: bool = false
@export var primary_color: Color = Color(0.45, 0.28, 0.52, 1.0)
@export var accent_color: Color = Color(0.16, 0.14, 0.18, 1.0)
@export var body_scale: Vector2 = Vector2(1.0, 1.0)
@export var max_hp: int = 70
@export var move_speed: float = 205.0
@export var attack_range: float = 95.0
@export var flank_distance: float = 175.0
@export var attack_cooldown_sec: float = 1.15
@export var xp_reward: int = 45
@export var score_reward: int = 250
@export var primary_attack: AttackData
@export var secondary_attack: AttackData
@export var tertiary_attack: AttackData
