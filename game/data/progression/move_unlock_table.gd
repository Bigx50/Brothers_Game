class_name MoveUnlockTable
extends RefCounted
## Castle Crashers–style level-gated combat move & combo extension unlock registry.

const LV_AERIAL_COMBO: int = 2
const LV_RISING_LAUNCHER: int = 4
const LV_SECOND_SPECIAL: int = 5
const LV_ELEMENTAL_FINISHER: int = 8

const UNLOCK_ENTRIES: Array[Dictionary] = [
	{"level": LV_AERIAL_COMBO, "id": "aerial_combo", "name_line_id": "ui_move_aerial_01"},
	{"level": LV_RISING_LAUNCHER, "id": "rising_launcher", "name_line_id": "ui_move_launcher_01"},
	{"level": LV_SECOND_SPECIAL, "id": "second_special", "name_line_id": "ui_move_spec2_01"},
	{"level": LV_ELEMENTAL_FINISHER, "id": "elemental_finisher", "name_line_id": "ui_move_elem_01"},
]


static func has_aerial_combo(level: int) -> bool:
	return level >= LV_AERIAL_COMBO


static func has_rising_launcher(level: int) -> bool:
	return level >= LV_RISING_LAUNCHER


static func has_second_special(level: int) -> bool:
	return level >= LV_SECOND_SPECIAL


static func has_elemental_finisher(level: int) -> bool:
	return level >= LV_ELEMENTAL_FINISHER


static func get_newly_unlocked_moves(old_level: int, new_level: int) -> Array[Dictionary]:
	var unlocked: Array[Dictionary] = []
	for entry: Dictionary in UNLOCK_ENTRIES:
		var req: int = int(entry["level"])
		if old_level < req and new_level >= req:
			unlocked.append(entry)
	return unlocked
