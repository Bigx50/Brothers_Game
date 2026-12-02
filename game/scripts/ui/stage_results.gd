class_name StageResultsScreen
extends Control
## Stage clear scoreboard, XP summary, and interactive STR/DEF/SPI/AGI stat point allocation.

var _character_id: String = "long"

@onready var title_label: Label = $Margin/VBox/TitleLabel
@onready var portrait_rect: TextureRect = $Margin/VBox/MainRow/ScorePanel/VBox/Header/Portrait
@onready var brother_label: Label = $Margin/VBox/MainRow/ScorePanel/VBox/Header/BrotherLabel
@onready var score_rows: Label = $Margin/VBox/MainRow/ScorePanel/VBox/ScoreRows

@onready var level_banner: Label = $Margin/VBox/MainRow/ProgPanel/VBox/LevelBanner
@onready var xp_label: Label = $Margin/VBox/MainRow/ProgPanel/VBox/XpLabel
@onready var points_label: Label = $Margin/VBox/MainRow/ProgPanel/VBox/PointsLabel
@onready var str_row_label: Label = $Margin/VBox/MainRow/ProgPanel/VBox/StatGrid/StrLabel
@onready var def_row_label: Label = $Margin/VBox/MainRow/ProgPanel/VBox/StatGrid/DefLabel
@onready var spi_row_label: Label = $Margin/VBox/MainRow/ProgPanel/VBox/StatGrid/SpiLabel
@onready var agi_row_label: Label = $Margin/VBox/MainRow/ProgPanel/VBox/StatGrid/AgiLabel
@onready var str_btn: Button = $Margin/VBox/MainRow/ProgPanel/VBox/StatGrid/StrBtn
@onready var def_btn: Button = $Margin/VBox/MainRow/ProgPanel/VBox/StatGrid/DefBtn
@onready var spi_btn: Button = $Margin/VBox/MainRow/ProgPanel/VBox/StatGrid/SpiBtn
@onready var agi_btn: Button = $Margin/VBox/MainRow/ProgPanel/VBox/StatGrid/AgiBtn

@onready var play_again_btn: Button = $Margin/VBox/ButtonRow/PlayAgainBtn
@onready var switch_btn: Button = $Margin/VBox/ButtonRow/SwitchBtn
@onready var quit_btn: Button = $Margin/VBox/ButtonRow/QuitBtn


func _ready() -> void:
	GameManager.ensure_translations_loaded()
	var summary: Dictionary = GameManager.last_stage_summary
	_character_id = String(summary.get("character_id", GameManager.selected_character_id))
	title_label.text = tr("ui_stage_clear_01")
	play_again_btn.text = tr("ui_results_continue_01")
	switch_btn.text = tr("ui_results_select_01")
	quit_btn.text = tr("ui_pause_quit_01")

	var res: CharacterStatsResource = ProgressionManager.get_character_resource(_character_id)
	brother_label.text = tr(res.name_line_id)
	brother_label.add_theme_color_override("font_color", res.primary_color)
	var p_path: String = res.get_portrait_path("laugh")
	if ResourceLoader.exists(p_path):
		portrait_rect.texture = load(p_path) as Texture2D

	var clear_sec: int = int(round(float(summary.get("clear_time_sec", 0.0))))
	var mins: int = clear_sec / 60
	var secs: int = clear_sec % 60
	score_rows.text = "%s: %02d:%02d\n%s: %d\n%s: %d\n%s: %d\n%s: %d\n%s: +%d" % [
		tr("ui_results_time_01"), mins, secs,
		tr("ui_results_combo_01"), int(summary.get("max_combo", 0)),
		tr("ui_results_health_01"), int(summary.get("health_bonus", 0)),
		tr("ui_results_wave_01"), int(summary.get("wave_bonus", 0)),
		tr("ui_results_total_01"), int(summary.get("total_score", 0)),
		tr("ui_results_xp_01"), int(summary.get("xp_earned", 0)),
	]

	level_banner.visible = int(summary.get("levels_gained", 0)) > 0
	level_banner.text = tr("ui_level_up_01")

	str_btn.pressed.connect(_on_allocate.bind("str"))
	def_btn.pressed.connect(_on_allocate.bind("def"))
	spi_btn.pressed.connect(_on_allocate.bind("spi"))
	agi_btn.pressed.connect(_on_allocate.bind("agi"))
	play_again_btn.pressed.connect(func() -> void: GameManager.start_stage_01(_character_id))
	switch_btn.pressed.connect(func() -> void: GameManager.go_to_brother_select())
	quit_btn.pressed.connect(func() -> void: GameManager.go_to_title())

	_refresh_progression_panel()
	play_again_btn.grab_focus()


func _on_allocate(stat_key: String) -> void:
	if ProgressionManager.allocate_stat(_character_id, stat_key):
		_refresh_progression_panel()


func _refresh_progression_panel() -> void:
	var eff: Dictionary = ProgressionManager.get_effective_stats(_character_id)
	var unspent: int = int(eff["unspent_points"])
	xp_label.text = "%s · %s" % [
		GameManager.format_line("ui_hud_lv_01", {"n": int(eff["level"])}),
		GameManager.format_line("ui_hud_xp_01", {"cur": int(eff["xp"]), "max": int(eff["next_level_xp"])}),
	]
	points_label.text = GameManager.format_line("ui_stat_points_01", {"n": unspent})
	str_row_label.text = "%s: %d" % [tr("ui_stat_str_01"), int(eff["str"])]
	def_row_label.text = "%s: %d" % [tr("ui_stat_def_01"), int(eff["def"])]
	spi_row_label.text = "%s: %d" % [tr("ui_stat_spi_01"), int(eff["spi"])]
	agi_row_label.text = "%s: %d" % [tr("ui_stat_agi_01"), int(eff["agi"])]
	str_btn.disabled = unspent <= 0
	def_btn.disabled = unspent <= 0
	spi_btn.disabled = unspent <= 0
	agi_btn.disabled = unspent <= 0
