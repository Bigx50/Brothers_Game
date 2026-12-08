class_name StageResultsScreen
extends Control
## Stage clear scoreboard, XP summary, and interactive STR/DEF/SPI/AGI stat point allocation.

const STAT_PANEL_SCENE: PackedScene = preload("res://scenes/ui/stat_allocation_panel.tscn")

var _character_id: String = "long"
var _stat_panel: StatAllocationPanel
var _shop_btn: Button

@onready var title_label: Label = $Margin/VBox/TitleLabel
@onready var portrait_rect: TextureRect = $Margin/VBox/MainRow/ScorePanel/VBox/Header/Portrait
@onready var brother_label: Label = $Margin/VBox/MainRow/ScorePanel/VBox/Header/BrotherLabel
@onready var score_rows: Label = $Margin/VBox/MainRow/ScorePanel/VBox/ScoreRows

@onready var prog_vbox: VBoxContainer = $Margin/VBox/MainRow/ProgPanel/VBox
@onready var level_banner: Label = $Margin/VBox/MainRow/ProgPanel/VBox/LevelBanner
@onready var xp_label: Label = $Margin/VBox/MainRow/ProgPanel/VBox/XpLabel
@onready var points_label: Label = $Margin/VBox/MainRow/ProgPanel/VBox/PointsLabel
@onready var legacy_grid: GridContainer = $Margin/VBox/MainRow/ProgPanel/VBox/StatGrid
@onready var button_row: HBoxContainer = $Margin/VBox/ButtonRow
@onready var play_again_btn: Button = $Margin/VBox/ButtonRow/PlayAgainBtn
@onready var switch_btn: Button = $Margin/VBox/ButtonRow/SwitchBtn
@onready var quit_btn: Button = $Margin/VBox/ButtonRow/QuitBtn


func _ready() -> void:
	GameManager.ensure_translations_loaded()
	AudioManager.play_bgm("title_shop")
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
	score_rows.text = "%s: %02d:%02d\n%s: %d\n%s: %d\n%s: %d\n%s: %d\n%s: +%d\n%s" % [
		tr("ui_results_time_01"), mins, secs,
		tr("ui_results_combo_01"), int(summary.get("max_combo", 0)),
		tr("ui_results_health_01"), int(summary.get("health_bonus", 0)),
		tr("ui_results_wave_01"), int(summary.get("wave_bonus", 0)),
		tr("ui_results_total_01"), int(summary.get("total_score", 0)),
		tr("ui_results_xp_01"), int(summary.get("xp_earned", 0)),
		GameManager.format_line("ui_hud_gold_01", {"n": ProgressionManager.get_gold(_character_id)}),
	]

	level_banner.visible = int(summary.get("levels_gained", 0)) > 0
	level_banner.text = tr("ui_level_up_01")

	# Replace plain legacy buttons with visual Castle Crashers 20-pip segmented StatAllocationPanel
	legacy_grid.visible = false
	points_label.visible = false
	_stat_panel = STAT_PANEL_SCENE.instantiate() as StatAllocationPanel
	_stat_panel.focus_fallback_control = play_again_btn
	prog_vbox.add_child(_stat_panel)
	_stat_panel.setup(_character_id, false)

	_shop_btn = Button.new()
	_shop_btn.text = tr("ui_shop_open_01")
	_shop_btn.custom_minimum_size = Vector2(300.0, 64.0)
	_shop_btn.add_theme_font_size_override(&"font_size", 26)
	_shop_btn.pressed.connect(func() -> void: GameManager.go_to_village_shop(_character_id))
	button_row.add_child(_shop_btn)
	button_row.move_child(_shop_btn, 1)

	play_again_btn.pressed.connect(func() -> void: GameManager.start_stage_01(_character_id))
	switch_btn.pressed.connect(func() -> void: GameManager.go_to_brother_select())
	quit_btn.pressed.connect(func() -> void: GameManager.go_to_title())

	if not ProgressionManager.progression_changed.is_connected(_on_progression_changed):
		ProgressionManager.progression_changed.connect(_on_progression_changed)

	_refresh_progression_panel()
	play_again_btn.grab_focus()


func _exit_tree() -> void:
	if ProgressionManager.progression_changed.is_connected(_on_progression_changed):
		ProgressionManager.progression_changed.disconnect(_on_progression_changed)


func _on_progression_changed(changed_id: String) -> void:
	if changed_id == _character_id:
		_refresh_progression_panel()


func _refresh_progression_panel() -> void:
	var eff: Dictionary = ProgressionManager.get_effective_stats(_character_id)
	xp_label.text = "%s · %s" % [
		GameManager.format_line("ui_hud_lv_01", {"n": int(eff["level"])}),
		GameManager.format_line("ui_hud_xp_01", {"cur": int(eff["xp"]), "max": int(eff["next_level_xp"])}),
	]
	if _stat_panel != null:
		_stat_panel.refresh(_character_id)
	_wire_results_focus()


func _wire_results_focus() -> void:
	var row_btns: Array[Button] = [play_again_btn, _shop_btn, switch_btn, quit_btn]
	for i: int in range(row_btns.size()):
		var b: Button = row_btns[i]
		if b == null:
			continue
		b.focus_neighbor_left = row_btns[i - 1].get_path() if i > 0 and row_btns[i - 1] != null else NodePath("")
		b.focus_neighbor_right = row_btns[i + 1].get_path() if i + 1 < row_btns.size() and row_btns[i + 1] != null else NodePath("")

	if _stat_panel == null:
		return
	var enabled_btns: Array[Button] = _stat_panel.get_enabled_stat_buttons()
	if enabled_btns.is_empty():
		for b: Button in row_btns:
			if b != null:
				b.focus_neighbor_top = NodePath("")
	else:
		var last_stat_path: NodePath = enabled_btns[enabled_btns.size() - 1].get_path()
		for b: Button in row_btns:
			if b != null:
				b.focus_neighbor_top = last_stat_path
		enabled_btns[enabled_btns.size() - 1].focus_neighbor_bottom = play_again_btn.get_path()
