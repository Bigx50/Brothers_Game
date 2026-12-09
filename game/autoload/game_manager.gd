extends Node
## Manages game flow, selected brother, stage metrics, UI input mapping, and runtime translation loading.

const LINES_CSV_PATH: String = "res://text/lines.csv"
const IMPORTED_TRANSLATION_PATH: String = "res://text/lines.en.translation"
const SCENE_TITLE: String = "res://scenes/ui/title_screen.tscn"
const SCENE_SELECT: String = "res://scenes/ui/brother_select.tscn"
const SCENE_SHOP: String = "res://scenes/ui/village_shop.tscn"
const SCENE_STAGE_01: String = "res://levels/stage_01_bamboo.tscn"
const SCENE_RESULTS: String = "res://scenes/ui/stage_results.tscn"

var selected_character_id: String = "long"
var last_stage_summary: Dictionary = {}
var _translations_loaded: bool = false


func _ready() -> void:
	_configure_ui_input_bindings()
	ensure_translations_loaded()


func _configure_ui_input_bindings() -> void:
	# Free KEY_TAB from ui_focus_next / ui_focus_prev so [TAB] always toggles stats / opens Shop
	for focus_act: StringName in [&"ui_focus_next", &"ui_focus_prev"]:
		if not InputMap.has_action(focus_act):
			continue
		var existing: Array[InputEvent] = InputMap.action_get_events(focus_act)
		for ev: InputEvent in existing:
			if ev is InputEventKey:
				var kev: InputEventKey = ev as InputEventKey
				if kev.keycode == KEY_TAB or kev.physical_keycode == KEY_TAB:
					InputMap.action_erase_event(focus_act, ev)

	# Mirror WASD + Gamepad Left Stick onto ui_* directional actions so menus work without a mouse
	var mirror_pairs: Dictionary = {
		&"p1_up": &"ui_up",
		&"p1_down": &"ui_down",
		&"p1_left": &"ui_left",
		&"p1_right": &"ui_right",
	}
	for src_act: StringName in mirror_pairs.keys():
		var dst_act: StringName = mirror_pairs[src_act] as StringName
		if not InputMap.has_action(src_act) or not InputMap.has_action(dst_act):
			continue
		for ev: InputEvent in InputMap.action_get_events(src_act):
			if not InputMap.action_has_event(dst_act, ev):
				InputMap.action_add_event(dst_act, ev)

	# Mirror primary/alt attack bindings (J, Z, Gamepad Face-West) onto ui_accept alongside Enter/Space
	if InputMap.has_action(&"p1_attack") and InputMap.has_action(&"ui_accept"):
		for atk_ev: InputEvent in InputMap.action_get_events(&"p1_attack"):
			if not InputMap.action_has_event(&"ui_accept", atk_ev):
				InputMap.action_add_event(&"ui_accept", atk_ev)


func ensure_translations_loaded() -> void:
	if _translations_loaded:
		return
	if ResourceLoader.exists(IMPORTED_TRANSLATION_PATH):
		var compiled: Translation = ResourceLoader.load(IMPORTED_TRANSLATION_PATH) as Translation
		if compiled != null:
			TranslationServer.add_translation(compiled)
			_translations_loaded = true
	if FileAccess.file_exists(LINES_CSV_PATH):
		var file: FileAccess = FileAccess.open(LINES_CSV_PATH, FileAccess.READ)
		if file != null:
			var translation: Translation = Translation.new()
			translation.locale = "en"
			var is_header: bool = true
			while not file.eof_reached():
				var row: PackedStringArray = file.get_csv_line()
				if is_header:
					is_header = false
					continue
				if row.size() < 2:
					continue
				var key: String = row[0].strip_edges()
				if key.is_empty():
					continue
				translation.add_message(StringName(key), row[1])
			file.close()
			TranslationServer.add_translation(translation)
			_translations_loaded = true
	if not _translations_loaded:
		push_error("GameManager: Unable to load translations from %s or %s" % [IMPORTED_TRANSLATION_PATH, LINES_CSV_PATH])
		return
	TranslationServer.set_locale("en")


func format_line(line_id: String, replacements: Dictionary = {}) -> String:
	ensure_translations_loaded()
	var text: String = tr(line_id)
	for token: Variant in replacements.keys():
		text = text.replace("{%s}" % str(token), str(replacements[token]))
	return text


func go_to_title() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_TITLE)


func go_to_brother_select() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_SELECT)


func go_to_village_shop(character_id: String = "") -> void:
	if not character_id.is_empty():
		selected_character_id = character_id
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_SHOP)


func start_stage_01(character_id: String = "") -> void:
	if not character_id.is_empty():
		selected_character_id = character_id
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_STAGE_01)


func go_to_results(summary: Dictionary) -> void:
	last_stage_summary = summary.duplicate(true)
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_RESULTS)
