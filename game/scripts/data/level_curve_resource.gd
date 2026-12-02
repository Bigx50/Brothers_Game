class_name LevelCurveResource
extends Resource
## Data-driven XP thresholds and milestone unlocks for Lv 1-20 progression.

@export var max_level: int = 20
@export var second_special_unlock_level: int = 5
@export var stat_points_per_level: int = 2
@export var xp_thresholds: PackedInt32Array = PackedInt32Array([
	0, 120, 280, 480, 740,
	1060, 1450, 1920, 2480, 3140,
	3910, 4800, 5820, 6980, 8300,
	9790, 11460, 13320, 15390, 17700
])


func get_xp_for_level(level: int) -> int:
	var clamped: int = clampi(level, 1, max_level)
	var idx: int = clamped - 1
	if idx < xp_thresholds.size():
		return xp_thresholds[idx]
	return xp_thresholds[xp_thresholds.size() - 1]


func get_next_level_xp(level: int) -> int:
	if level >= max_level:
		return get_xp_for_level(max_level)
	return get_xp_for_level(level + 1)


func compute_level_for_xp(total_xp: int) -> int:
	var resolved_level: int = 1
	for i: int in range(xp_thresholds.size()):
		if total_xp >= xp_thresholds[i]:
			resolved_level = i + 1
		else:
			break
	return mini(resolved_level, max_level)
