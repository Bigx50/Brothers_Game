extends Node
## Manages game flow, selected brother, stage metrics, and runtime CSV translation loading.

const LINES_CSV_PATH: String = "res://text/lines.csv"
const SCENE_TITLE: String = "res://scenes/ui/title_screen.tscn"
const SCENE_SELECT: String = "res://scenes/ui/brother_select.tscn"
const SCENE_STAGE_01: String = "res://scenes/stages/stage_01_bamboo_hollow.tscn"
const SCENE_RESULTS: String = "res://scenes/ui/stage_results.tscn"

var selected_character_id: String = "long"
var last_stage_summary: Dictionary = {}
var _translations_loaded: bool = false


func _ready() -> void:
	ensure_translations_loaded()


func ensure_translations_loaded() -> void:
	if _translations_loaded:
		return
	var file: FileAccess = FileAccess.open(LINES_CSV_PATH, FileAccess.READ)
	if file == null:
		push_error("GameManager: Unable to open %s" % LINES_CSV_PATH)
		return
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
	TranslationServer.set_locale("en")
	_translations_loaded = true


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


func start_stage_01(character_id: String = "") -> void:
	if not character_id.is_empty():
		selected_character_id = character_id
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_STAGE_01)


func go_to_results(summary: Dictionary) -> void:
	last_stage_summary = summary.duplicate(true)
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_RESULTS)
