extends Node
## Persists Lv 1-20 XP progression, STR/DEF/SPI/AGI stat allocations, and Lv 5 special unlocks.

signal progression_changed(character_id: String)
signal leveled_up(character_id: String, new_level: int, unlocked_second_special: bool)

const CHARACTER_ORDER: Array[String] = ["long", "pachai", "anong", "phouma"]
const CHARACTER_PATHS: Dictionary = {
	"long": "res://data/characters/long.tres",
	"pachai": "res://data/characters/pachai.tres",
	"anong": "res://data/characters/anong.tres",
	"phouma": "res://data/characters/phouma.tres",
}
const LEVEL_CURVE_PATH: String = "res://data/progression/xp_curve.tres"
const VALID_STATS: Array[String] = ["str", "def", "spi", "agi"]

var save_path: String = "user://brothers_save.json"
var level_curve: LevelCurveResource
var character_resources: Dictionary = {}
var _records: Dictionary = {}


func _ready() -> void:
	level_curve = load(LEVEL_CURVE_PATH) as LevelCurveResource
	for char_id: String in CHARACTER_ORDER:
		var path: String = String(CHARACTER_PATHS[char_id])
		character_resources[char_id] = load(path) as CharacterStatsResource
	_init_default_records()
	load_progress()


func _init_default_records() -> void:
	_records.clear()
	for char_id: String in CHARACTER_ORDER:
		_records[char_id] = _make_default_record()


func _make_default_record() -> Dictionary:
	return {
		"level": 1,
		"xp": 0,
		"unspent_points": 0,
		"bonus_str": 0,
		"bonus_def": 0,
		"bonus_spi": 0,
		"bonus_agi": 0,
	}


func get_character_resource(character_id: String) -> CharacterStatsResource:
	if character_resources.has(character_id):
		return character_resources[character_id] as CharacterStatsResource
	return character_resources["long"] as CharacterStatsResource


func get_record(character_id: String) -> Dictionary:
	if not _records.has(character_id):
		_records[character_id] = _make_default_record()
	return (_records[character_id] as Dictionary).duplicate(true)


func get_level(character_id: String) -> int:
	return int(get_record(character_id)["level"])


func get_xp(character_id: String) -> int:
	return int(get_record(character_id)["xp"])


func get_unspent_points(character_id: String) -> int:
	return int(get_record(character_id)["unspent_points"])


func is_second_special_unlocked(character_id: String) -> bool:
	return get_level(character_id) >= level_curve.second_special_unlock_level


func get_effective_stats(character_id: String) -> Dictionary:
	var res: CharacterStatsResource = get_character_resource(character_id)
	var rec: Dictionary = get_record(character_id)
	var lvl: int = int(rec["level"])
	var total_str: int = res.base_str + int(rec["bonus_str"])
	var total_def: int = res.base_def + int(rec["bonus_def"])
	var total_spi: int = res.base_spi + int(rec["bonus_spi"])
	var total_agi: int = res.base_agi + int(rec["bonus_agi"])
	return {
		"level": lvl,
		"xp": int(rec["xp"]),
		"next_level_xp": level_curve.get_next_level_xp(lvl),
		"unspent_points": int(rec["unspent_points"]),
		"str": total_str,
		"def": total_def,
		"spi": total_spi,
		"agi": total_agi,
		"max_hp": res.base_max_hp + (lvl - 1) * 8 + total_def * 4,
		"move_speed": res.base_move_speed + float(total_agi) * 6.0,
		"damage_multiplier": 1.0 + float(total_str - 5) * 0.06,
		"defense_mitigation": clampf(float(total_def - 4) * 0.025, 0.0, 0.45),
		"special_multiplier": 1.0 + float(total_spi - 5) * 0.08,
		"meter_gain_multiplier": 1.0 + float(total_spi - 5) * 0.06,
		"second_special_unlocked": lvl >= level_curve.second_special_unlock_level,
	}


func add_xp(character_id: String, amount: int) -> Dictionary:
	if amount <= 0:
		return {"levels_gained": 0, "new_level": get_level(character_id), "unlocked_second_special": false}
	if not _records.has(character_id):
		_records[character_id] = _make_default_record()
	var rec: Dictionary = _records[character_id] as Dictionary
	var old_level: int = int(rec["level"])
	var max_xp: int = level_curve.get_xp_for_level(level_curve.max_level)
	var new_xp: int = mini(int(rec["xp"]) + amount, max_xp)
	var new_level: int = level_curve.compute_level_for_xp(new_xp)
	var levels_gained: int = maxi(0, new_level - old_level)
	rec["xp"] = new_xp
	rec["level"] = new_level
	if levels_gained > 0:
		rec["unspent_points"] = int(rec["unspent_points"]) + levels_gained * level_curve.stat_points_per_level
	var unlocked_spec2: bool = (
		old_level < level_curve.second_special_unlock_level
		and new_level >= level_curve.second_special_unlock_level
	)
	save_progress()
	progression_changed.emit(character_id)
	if levels_gained > 0:
		leveled_up.emit(character_id, new_level, unlocked_spec2)
	return {
		"levels_gained": levels_gained,
		"new_level": new_level,
		"unlocked_second_special": unlocked_spec2,
	}


func allocate_stat(character_id: String, stat_key: String) -> bool:
	var key: String = stat_key.to_lower()
	if not VALID_STATS.has(key):
		return false
	if not _records.has(character_id):
		return false
	var rec: Dictionary = _records[character_id] as Dictionary
	var points: int = int(rec["unspent_points"])
	if points <= 0:
		return false
	var field: String = "bonus_" + key
	rec[field] = int(rec[field]) + 1
	rec["unspent_points"] = points - 1
	save_progress()
	progression_changed.emit(character_id)
	return true


func save_progress() -> bool:
	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return false
	var payload: Dictionary = {"version": 1, "characters": _records}
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func load_progress() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return false
	var raw_text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		return false
	var data: Dictionary = parsed as Dictionary
	if not data.has("characters") or not (data["characters"] is Dictionary):
		return false
	var chars: Dictionary = data["characters"] as Dictionary
	for char_id: String in CHARACTER_ORDER:
		if chars.has(char_id) and chars[char_id] is Dictionary:
			var src: Dictionary = chars[char_id] as Dictionary
			var base_rec: Dictionary = _make_default_record()
			for field: String in base_rec.keys():
				if src.has(field):
					base_rec[field] = int(src[field])
			base_rec["level"] = clampi(int(base_rec["level"]), 1, level_curve.max_level)
			_records[char_id] = base_rec
	return true


func reset_progress(delete_file: bool = false) -> void:
	_init_default_records()
	if delete_file and FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	else:
		save_progress()
	for char_id: String in CHARACTER_ORDER:
		progression_changed.emit(char_id)
