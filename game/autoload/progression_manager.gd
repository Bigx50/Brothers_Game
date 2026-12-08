extends Node
## Persists Lv 1-20 XP progression, STR/DEF/SPI/AGI stat allocations, move unlocks,
## and per-brother Castle Crashers inventory (gold, permanent weapons, Elemental Martial Wisps, egg roll pouch).

signal progression_changed(character_id: String)
signal leveled_up(character_id: String, new_level: int, unlocked_second_special: bool)

const CHARACTER_ORDER: Array[String] = ["long", "pachai", "anong", "phouma"]
const CHARACTER_PATHS: Dictionary = {
	"long": "res://data/characters/long.tres",
	"pachai": "res://data/characters/pachai.tres",
	"anong": "res://data/characters/anong.tres",
	"phouma": "res://data/characters/phouma.tres",
}
const WEAPON_ORDER: Array[String] = [
	"bare_fists", "bamboo_bo", "silver_blade", "iron_mace", "jade_tonfa", "troll_root_club"
]
const WEAPON_PATHS: Dictionary = {
	"bare_fists": "res://data/weapons/bare_fists.tres",
	"bamboo_bo": "res://data/weapons/bamboo_bo.tres",
	"silver_blade": "res://data/weapons/silver_blade.tres",
	"iron_mace": "res://data/weapons/iron_mace.tres",
	"jade_tonfa": "res://data/weapons/jade_tonfa.tres",
	"troll_root_club": "res://data/weapons/troll_root_club.tres",
}
const WISP_ORDER: Array[String] = ["gold_dragon", "emerald_gale", "azure_blaze", "crimson_stone"]
const WISP_PATHS: Dictionary = {
	"gold_dragon": "res://data/wisps/gold_dragon.tres",
	"emerald_gale": "res://data/wisps/emerald_gale.tres",
	"azure_blaze": "res://data/wisps/azure_blaze.tres",
	"crimson_stone": "res://data/wisps/crimson_stone.tres",
}
const STARTER_WISP_BY_BROTHER: Dictionary = {
	"long": "gold_dragon",
	"pachai": "emerald_gale",
	"anong": "azure_blaze",
	"phouma": "crimson_stone",
}
const LEVEL_CURVE_PATH: String = "res://data/progression/xp_curve.tres"
const VALID_STATS: Array[String] = ["str", "def", "spi", "agi"]
const MAX_EGG_ROLL_POUCH: int = 5
const EGG_ROLL_SHOP_COST: int = 45
const MAX_STAT_PIPS: int = 20
const SAVE_SCHEMA_VERSION: int = 2

var save_path: String = "user://brothers_save.json"
var level_curve: LevelCurveResource
var character_resources: Dictionary = {}
var weapon_resources: Dictionary = {}
var wisp_resources: Dictionary = {}
var _records: Dictionary = {}


func _ready() -> void:
	level_curve = load(LEVEL_CURVE_PATH) as LevelCurveResource
	for char_id: String in CHARACTER_ORDER:
		character_resources[char_id] = load(String(CHARACTER_PATHS[char_id])) as CharacterStatsResource
	for wid: String in WEAPON_ORDER:
		weapon_resources[wid] = load(String(WEAPON_PATHS[wid])) as WeaponDataResource
	for wisp_id: String in WISP_ORDER:
		wisp_resources[wisp_id] = load(String(WISP_PATHS[wisp_id])) as ElementalWispResource
	_init_default_records()
	load_progress()


func _init_default_records() -> void:
	_records.clear()
	for char_id: String in CHARACTER_ORDER:
		_records[char_id] = _make_default_record(char_id)


func _make_default_record(char_id: String = "long") -> Dictionary:
	var starter_wisp: String = String(STARTER_WISP_BY_BROTHER.get(char_id, "gold_dragon"))
	return {
		"level": 1,
		"xp": 0,
		"unspent_points": 0,
		"bonus_str": 0,
		"bonus_def": 0,
		"bonus_spi": 0,
		"bonus_agi": 0,
		"gold": 0,
		"egg_roll_potions": 1,
		"unlocked_weapons": ["bare_fists"],
		"equipped_weapon_id": "bare_fists",
		"unlocked_wisps": [starter_wisp],
		"equipped_wisp_id": starter_wisp,
	}


func get_character_resource(character_id: String) -> CharacterStatsResource:
	if character_resources.has(character_id):
		return character_resources[character_id] as CharacterStatsResource
	return character_resources["long"] as CharacterStatsResource


func get_weapon_resource(weapon_id: String) -> WeaponDataResource:
	if weapon_resources.has(weapon_id):
		return weapon_resources[weapon_id] as WeaponDataResource
	return weapon_resources["bare_fists"] as WeaponDataResource


func get_wisp_resource(wisp_id: String) -> ElementalWispResource:
	if wisp_resources.has(wisp_id):
		return wisp_resources[wisp_id] as ElementalWispResource
	return wisp_resources["gold_dragon"] as ElementalWispResource


func get_record(character_id: String) -> Dictionary:
	if not _records.has(character_id):
		_records[character_id] = _make_default_record(character_id)
	return (_records[character_id] as Dictionary).duplicate(true)


func get_level(character_id: String) -> int:
	return int(get_record(character_id)["level"])


func get_xp(character_id: String) -> int:
	return int(get_record(character_id)["xp"])


func get_unspent_points(character_id: String) -> int:
	return int(get_record(character_id)["unspent_points"])


func get_gold(character_id: String) -> int:
	return int(get_record(character_id)["gold"])


func get_egg_roll_potions(character_id: String) -> int:
	return int(get_record(character_id)["egg_roll_potions"])


func get_equipped_weapon(character_id: String) -> WeaponDataResource:
	return get_weapon_resource(String(get_record(character_id)["equipped_weapon_id"]))


func get_equipped_wisp(character_id: String) -> ElementalWispResource:
	return get_wisp_resource(String(get_record(character_id)["equipped_wisp_id"]))


func has_weapon(character_id: String, weapon_id: String) -> bool:
	var list: Array = get_record(character_id)["unlocked_weapons"] as Array
	return list.has(weapon_id)


func has_wisp(character_id: String, wisp_id: String) -> bool:
	var list: Array = get_record(character_id)["unlocked_wisps"] as Array
	return list.has(wisp_id)


func is_second_special_unlocked(character_id: String) -> bool:
	return get_level(character_id) >= level_curve.second_special_unlock_level


func get_effective_stats(character_id: String) -> Dictionary:
	var res: CharacterStatsResource = get_character_resource(character_id)
	var rec: Dictionary = get_record(character_id)
	var wpn: WeaponDataResource = get_weapon_resource(String(rec["equipped_weapon_id"]))
	var wisp: ElementalWispResource = get_wisp_resource(String(rec["equipped_wisp_id"]))
	var lvl: int = int(rec["level"])

	var gear_str: int = wpn.bonus_str + wisp.bonus_str
	var gear_def: int = wpn.bonus_def + wisp.bonus_def
	var gear_spi: int = wpn.bonus_spi + wisp.bonus_spi
	var gear_agi: int = wpn.bonus_agi + wisp.bonus_agi

	var total_str: int = maxi(1, res.base_str + int(rec["bonus_str"]) + gear_str)
	var total_def: int = maxi(1, res.base_def + int(rec["bonus_def"]) + gear_def)
	var total_spi: int = maxi(1, res.base_spi + int(rec["bonus_spi"]) + gear_spi)
	var total_agi: int = maxi(1, res.base_agi + int(rec["bonus_agi"]) + gear_agi)

	return {
		"level": lvl,
		"xp": int(rec["xp"]),
		"prev_level_xp": level_curve.get_xp_for_level(lvl),
		"next_level_xp": level_curve.get_next_level_xp(lvl),
		"unspent_points": int(rec["unspent_points"]),
		"gold": int(rec["gold"]),
		"egg_roll_potions": int(rec["egg_roll_potions"]),
		"base_str": res.base_str, "bonus_str": int(rec["bonus_str"]), "gear_str": gear_str, "str": total_str,
		"base_def": res.base_def, "bonus_def": int(rec["bonus_def"]), "gear_def": gear_def, "def": total_def,
		"base_spi": res.base_spi, "bonus_spi": int(rec["bonus_spi"]), "gear_spi": gear_spi, "spi": total_spi,
		"base_agi": res.base_agi, "bonus_agi": int(rec["bonus_agi"]), "gear_agi": gear_agi, "agi": total_agi,
		"max_hp": res.base_max_hp + (lvl - 1) * 8 + total_def * 4,
		"move_speed": res.base_move_speed + float(total_agi) * 6.0,
		"damage_multiplier": 1.0 + float(total_str - 5) * 0.06,
		"defense_mitigation": clampf(float(total_def - 4) * 0.025, 0.0, 0.45),
		"special_multiplier": 1.0 + float(total_spi - 5) * 0.08,
		"meter_gain_multiplier": 1.0 + float(total_spi - 5) * 0.06 + wpn.meter_gain_bonus + wisp.meter_gain_bonus,
		"reach_bonus": wpn.reach_bonus,
		"knockback_bonus": wpn.knockback_bonus,
		"xp_multiplier": 1.0 + wisp.xp_multiplier_bonus,
		"gold_multiplier": 1.0 + wisp.gold_multiplier_bonus,
		"magnet_radius": 68.0 + wisp.magnet_radius_bonus,
		"wave_clear_heal": wisp.wave_clear_heal,
		"second_special_unlocked": lvl >= level_curve.second_special_unlock_level,
		"equipped_weapon_id": wpn.weapon_id,
		"equipped_wisp_id": wisp.wisp_id,
	}


func add_xp(character_id: String, amount: int, apply_wisp_bonus: bool = false) -> Dictionary:
	if amount <= 0:
		return {
			"levels_gained": 0, "new_level": get_level(character_id),
			"unlocked_second_special": false, "unlocked_moves": [], "xp_added": 0,
		}
	if not _records.has(character_id):
		_records[character_id] = _make_default_record(character_id)
	var rec: Dictionary = _records[character_id] as Dictionary
	var final_xp: int = amount
	if apply_wisp_bonus:
		var wisp: ElementalWispResource = get_wisp_resource(String(rec["equipped_wisp_id"]))
		final_xp = maxi(1, int(round(float(amount) * (1.0 + wisp.xp_multiplier_bonus))))

	var old_level: int = int(rec["level"])
	var max_xp: int = level_curve.get_xp_for_level(level_curve.max_level)
	var new_xp: int = mini(int(rec["xp"]) + final_xp, max_xp)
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
	var unlocked_moves: Array[Dictionary] = MoveUnlockTable.get_newly_unlocked_moves(old_level, new_level)
	save_progress()
	progression_changed.emit(character_id)
	if levels_gained > 0:
		leveled_up.emit(character_id, new_level, unlocked_spec2)
	return {
		"levels_gained": levels_gained,
		"new_level": new_level,
		"unlocked_second_special": unlocked_spec2,
		"unlocked_moves": unlocked_moves,
		"xp_added": final_xp,
	}


func add_gold(character_id: String, amount: int, apply_wisp_bonus: bool = false) -> int:
	if amount <= 0:
		return 0
	if not _records.has(character_id):
		_records[character_id] = _make_default_record(character_id)
	var rec: Dictionary = _records[character_id] as Dictionary
	var final_gold: int = amount
	if apply_wisp_bonus:
		var wisp: ElementalWispResource = get_wisp_resource(String(rec["equipped_wisp_id"]))
		final_gold = maxi(1, int(round(float(amount) * (1.0 + wisp.gold_multiplier_bonus))))
	rec["gold"] = int(rec["gold"]) + final_gold
	save_progress()
	progression_changed.emit(character_id)
	return final_gold


func unlock_weapon(character_id: String, weapon_id: String, auto_equip: bool = false) -> bool:
	if not weapon_resources.has(weapon_id):
		return false
	if not _records.has(character_id):
		_records[character_id] = _make_default_record(character_id)
	var rec: Dictionary = _records[character_id] as Dictionary
	var owned: Array = rec["unlocked_weapons"] as Array
	var newly_unlocked: bool = not owned.has(weapon_id)
	if newly_unlocked:
		owned.append(weapon_id)
	if auto_equip:
		var wpn: WeaponDataResource = get_weapon_resource(weapon_id)
		if int(rec["level"]) >= wpn.required_level:
			rec["equipped_weapon_id"] = weapon_id
	save_progress()
	progression_changed.emit(character_id)
	return newly_unlocked


func buy_weapon(character_id: String, weapon_id: String) -> bool:
	if not weapon_resources.has(weapon_id) or has_weapon(character_id, weapon_id):
		return false
	var wpn: WeaponDataResource = get_weapon_resource(weapon_id)
	var rec: Dictionary = _records[character_id] as Dictionary
	if int(rec["gold"]) < wpn.shop_cost:
		return false
	rec["gold"] = int(rec["gold"]) - wpn.shop_cost
	(rec["unlocked_weapons"] as Array).append(weapon_id)
	if int(rec["level"]) >= wpn.required_level:
		rec["equipped_weapon_id"] = weapon_id
	save_progress()
	progression_changed.emit(character_id)
	return true


func equip_weapon(character_id: String, weapon_id: String) -> bool:
	if not has_weapon(character_id, weapon_id):
		return false
	var wpn: WeaponDataResource = get_weapon_resource(weapon_id)
	var rec: Dictionary = _records[character_id] as Dictionary
	if int(rec["level"]) < wpn.required_level:
		return false
	rec["equipped_weapon_id"] = weapon_id
	save_progress()
	progression_changed.emit(character_id)
	return true


func buy_wisp(character_id: String, wisp_id: String) -> bool:
	if not wisp_resources.has(wisp_id) or has_wisp(character_id, wisp_id):
		return false
	var wisp: ElementalWispResource = get_wisp_resource(wisp_id)
	var rec: Dictionary = _records[character_id] as Dictionary
	if int(rec["gold"]) < wisp.shop_cost:
		return false
	rec["gold"] = int(rec["gold"]) - wisp.shop_cost
	(rec["unlocked_wisps"] as Array).append(wisp_id)
	rec["equipped_wisp_id"] = wisp_id
	save_progress()
	progression_changed.emit(character_id)
	return true


func equip_wisp(character_id: String, wisp_id: String) -> bool:
	if not has_wisp(character_id, wisp_id):
		return false
	var rec: Dictionary = _records[character_id] as Dictionary
	rec["equipped_wisp_id"] = wisp_id
	save_progress()
	progression_changed.emit(character_id)
	return true


func buy_egg_roll_potion(character_id: String) -> bool:
	if not _records.has(character_id):
		return false
	var rec: Dictionary = _records[character_id] as Dictionary
	if int(rec["egg_roll_potions"]) >= MAX_EGG_ROLL_POUCH or int(rec["gold"]) < EGG_ROLL_SHOP_COST:
		return false
	rec["gold"] = int(rec["gold"]) - EGG_ROLL_SHOP_COST
	rec["egg_roll_potions"] = int(rec["egg_roll_potions"]) + 1
	save_progress()
	progression_changed.emit(character_id)
	return true


func consume_egg_roll_potion(character_id: String) -> bool:
	if not _records.has(character_id):
		return false
	var rec: Dictionary = _records[character_id] as Dictionary
	if int(rec["egg_roll_potions"]) <= 0:
		return false
	rec["egg_roll_potions"] = int(rec["egg_roll_potions"]) - 1
	save_progress()
	progression_changed.emit(character_id)
	return true


func can_allocate_stat(character_id: String, stat_key: String) -> bool:
	var key: String = stat_key.to_lower()
	if not VALID_STATS.has(key) or not _records.has(character_id):
		return false
	var rec: Dictionary = _records[character_id] as Dictionary
	if int(rec["unspent_points"]) <= 0:
		return false
	var res: CharacterStatsResource = get_character_resource(character_id)
	var base_val: int = 5
	match key:
		"str":
			base_val = res.base_str
		"def":
			base_val = res.base_def
		"spi":
			base_val = res.base_spi
		"agi":
			base_val = res.base_agi
	return (base_val + int(rec["bonus_" + key])) < MAX_STAT_PIPS


func allocate_stat(character_id: String, stat_key: String) -> bool:
	var key: String = stat_key.to_lower()
	if not can_allocate_stat(character_id, key):
		return false
	var rec: Dictionary = _records[character_id] as Dictionary
	var points: int = int(rec["unspent_points"])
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
	var payload: Dictionary = {"version": SAVE_SCHEMA_VERSION, "characters": _records}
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
	var max_curve_xp: int = level_curve.get_xp_for_level(level_curve.max_level)
	for char_id: String in CHARACTER_ORDER:
		if chars.has(char_id) and chars[char_id] is Dictionary:
			var src: Dictionary = chars[char_id] as Dictionary
			var base_rec: Dictionary = _make_default_record(char_id)
			var res: CharacterStatsResource = get_character_resource(char_id)
			for int_field: String in ["level", "xp", "unspent_points", "bonus_str", "bonus_def", "bonus_spi", "bonus_agi", "gold", "egg_roll_potions"]:
				if src.has(int_field) and (src[int_field] is int or src[int_field] is float):
					base_rec[int_field] = int(src[int_field])
			base_rec["xp"] = clampi(int(base_rec["xp"]), 0, max_curve_xp)
			var xp_level: int = level_curve.compute_level_for_xp(int(base_rec["xp"]))
			base_rec["level"] = clampi(maxi(int(base_rec["level"]), xp_level), 1, level_curve.max_level)
			base_rec["unspent_points"] = maxi(0, int(base_rec["unspent_points"]))
			base_rec["gold"] = maxi(0, int(base_rec["gold"]))
			base_rec["egg_roll_potions"] = clampi(int(base_rec["egg_roll_potions"]), 0, MAX_EGG_ROLL_POUCH)
			base_rec["bonus_str"] = clampi(int(base_rec["bonus_str"]), 0, maxi(0, MAX_STAT_PIPS - res.base_str))
			base_rec["bonus_def"] = clampi(int(base_rec["bonus_def"]), 0, maxi(0, MAX_STAT_PIPS - res.base_def))
			base_rec["bonus_spi"] = clampi(int(base_rec["bonus_spi"]), 0, maxi(0, MAX_STAT_PIPS - res.base_spi))
			base_rec["bonus_agi"] = clampi(int(base_rec["bonus_agi"]), 0, maxi(0, MAX_STAT_PIPS - res.base_agi))
			if src.has("unlocked_weapons") and src["unlocked_weapons"] is Array:
				var cleaned_w: Array = []
				for w: Variant in (src["unlocked_weapons"] as Array):
					var ws: String = String(w)
					if weapon_resources.has(ws) and not cleaned_w.has(ws):
						cleaned_w.append(ws)
				if not cleaned_w.has("bare_fists"):
					cleaned_w.insert(0, "bare_fists")
				base_rec["unlocked_weapons"] = cleaned_w
			if src.has("equipped_weapon_id"):
				var eq_w: String = String(src["equipped_weapon_id"])
				if (base_rec["unlocked_weapons"] as Array).has(eq_w):
					var wpn: WeaponDataResource = get_weapon_resource(eq_w)
					if int(base_rec["level"]) >= wpn.required_level:
						base_rec["equipped_weapon_id"] = eq_w
			if src.has("unlocked_wisps") and src["unlocked_wisps"] is Array:
				var cleaned_ws: Array = []
				for ws_var: Variant in (src["unlocked_wisps"] as Array):
					var wsp: String = String(ws_var)
					if wisp_resources.has(wsp) and not cleaned_ws.has(wsp):
						cleaned_ws.append(wsp)
				var starter: String = String(STARTER_WISP_BY_BROTHER.get(char_id, "gold_dragon"))
				if not cleaned_ws.has(starter):
					cleaned_ws.insert(0, starter)
				base_rec["unlocked_wisps"] = cleaned_ws
			if src.has("equipped_wisp_id"):
				var eq_wisp: String = String(src["equipped_wisp_id"])
				if (base_rec["unlocked_wisps"] as Array).has(eq_wisp):
					base_rec["equipped_wisp_id"] = eq_wisp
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
