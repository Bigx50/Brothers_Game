class_name AttackData
extends Resource
## Data container for a single melee, special, grab, or enemy attack.

@export var attack_id: String = ""
@export var damage: int = 12
@export var knockback: Vector2 = Vector2(180.0, 0.0)
@export var launch_z_velocity: float = 0.0
@export var hitstun_sec: float = 0.24
@export var hitstop_sec: float = 0.05
@export var lane_tolerance: float = 28.0
@export var z_min: float = 0.0
@export var z_max: float = 110.0
@export var hitbox_size: Vector2 = Vector2(90.0, 56.0)
@export var hitbox_offset: Vector2 = Vector2(64.0, -96.0)
@export var windup_sec: float = 0.07
@export var active_sec: float = 0.12
@export var recovery_sec: float = 0.14
@export var lunge_speed: float = 80.0
@export var causes_knockdown: bool = false
@export var is_special: bool = false
@export var meter_gain: float = 10.0
@export var meter_cost: float = 0.0
@export var callout_id: String = ""
