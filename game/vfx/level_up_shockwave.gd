class_name LevelUpShockwaveVfx
extends Node2D
## Castle Crashers–style golden mid-combat LEVEL UP! shockwave knocking back nearby enemies.

var _elapsed: float = 0.0
var _duration: float = 0.55
var _max_radius: float = 270.0


func setup(origin_fighter: FighterBase, radius_px: float = 270.0) -> void:
	_max_radius = radius_px
	AudioManager.play_sfx("level_up", 0.02)
	CombatEventBus.screen_shake_requested.emit(9.0, 0.24)
	_knockback_nearby_enemies(origin_fighter)
	var pts: GPUParticles2D = get_node_or_null("BurstParticles") as GPUParticles2D
	if pts != null:
		pts.emitting = true


func _knockback_nearby_enemies(origin_fighter: FighterBase) -> void:
	if origin_fighter == null or get_tree() == null:
		return
	var atk: AttackData = AttackData.new()
	atk.attack_id = "level_up_shockwave"
	atk.damage = 6
	atk.knockback = Vector2(390.0, 0.0)
	atk.launch_z_velocity = 310.0
	atk.hitstun_sec = 0.36
	atk.hitstop_sec = 0.04
	atk.causes_knockdown = true
	atk.is_special = false

	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if not (node is FighterBase):
			continue
		var enemy: FighterBase = node as FighterBase
		if enemy.is_dead:
			continue
		var d_vec: Vector2 = enemy.global_position - global_position
		var ellip_dist: float = Vector2(d_vec.x, d_vec.y / 0.42).length()
		if ellip_dist <= _max_radius and enemy.z_height <= 140.0:
			enemy.receive_hit(origin_fighter, atk)


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()
	if _elapsed >= _duration:
		queue_free()


func _draw() -> void:
	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
	var r: float = lerpf(28.0, _max_radius, ease_t)
	var alpha: float = clampf(1.0 - t, 0.0, 1.0)
	var col_outer: Color = Color(1.0, 0.86, 0.24, alpha * 0.92)
	var col_inner: Color = Color(1.0, 0.98, 0.82, alpha * 0.65)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.42))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(0.118, 0.098, 0.094, alpha * 0.85), 14.0 * (1.0 - t * 0.45))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, col_outer, 9.0 * (1.0 - t * 0.45))
	draw_circle(Vector2.ZERO, r * 0.88, Color(1.0, 0.90, 0.38, alpha * 0.22))
	draw_arc(Vector2.ZERO, r * 0.65, 0.0, TAU, 36, col_inner, 4.0)
