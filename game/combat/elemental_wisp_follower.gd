class_name ElementalWispFollower
extends Node2D
## Orbiting Castle Crashers–style Elemental Martial Wisp hovering beside the player brother with 2.5D Y-sort.

var owner_player: PlayerFighter
var wisp_resource: ElementalWispResource
var _time: float = 0.0

@onready var wisp_sprite: Sprite2D = $WispSprite
@onready var trail_particles: GPUParticles2D = $TrailParticles


func _ready() -> void:
	if wisp_resource != null:
		apply_wisp(wisp_resource)


func setup(player: PlayerFighter, wisp_res: ElementalWispResource) -> void:
	owner_player = player
	apply_wisp(wisp_res)
	if owner_player != null and is_instance_valid(owner_player):
		global_position = owner_player.global_position + Vector2(-80.0 * float(owner_player.facing), 2.0)
		var hover_y: float = -153.0 - owner_player.z_height * 0.6
		if wisp_sprite != null:
			wisp_sprite.position.y = hover_y
		if trail_particles != null:
			trail_particles.position.y = hover_y


func apply_wisp(wisp_res: ElementalWispResource) -> void:
	wisp_resource = wisp_res
	if wisp_res == null:
		return
	if wisp_sprite != null and ResourceLoader.exists(wisp_res.sprite_path):
		wisp_sprite.texture = load(wisp_res.sprite_path) as Texture2D
	if trail_particles != null:
		trail_particles.modulate = wisp_res.aura_color


func _process(delta: float) -> void:
	if owner_player == null or not is_instance_valid(owner_player):
		queue_free()
		return
	_time += delta
	var bob_y: float = sin(_time * 4.4) * 12.0
	var drift_x: float = cos(_time * 2.3) * 8.0
	# Keep root anchored near the floor Y-plane for accurate Y-sorting while hovering child sprites vertically
	var ground_target: Vector2 = owner_player.global_position + Vector2(-80.0 * float(owner_player.facing) + drift_x, 2.0)
	global_position = global_position.lerp(ground_target, clampf(delta * 6.5, 0.0, 1.0))
	var hover_y: float = -153.0 - owner_player.z_height * 0.6 + bob_y
	if wisp_sprite != null:
		wisp_sprite.position.y = hover_y
		wisp_sprite.flip_h = owner_player.facing < 0
		wisp_sprite.rotation = sin(_time * 3.2) * 0.08
	if trail_particles != null:
		trail_particles.position.y = hover_y
