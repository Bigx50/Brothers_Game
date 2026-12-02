class_name StageHUD
extends CanvasLayer
## In-stage HUD displaying brother portrait, HP/SP bars, combo, boss bar, callouts, and pause menu.

var _banner_timer: float = 0.0
var _callout_timer: float = 0.0
var _cutin_timer: float = 0.0
var _go_blink_time: float = 0.0
var _go_visible: bool = false
var _is_game_over: bool = false
var _portrait_cache: Dictionary = {}

@onready var portrait_rect: TextureRect = $Root/PlayerPanel/HBox/Portrait
@onready var name_label: Label = $Root/PlayerPanel/HBox/Bars/TopRow/NameLabel
@onready var level_label: Label = $Root/PlayerPanel/HBox/Bars/TopRow/LevelLabel
@onready var hp_bar: ProgressBar = $Root/PlayerPanel/HBox/Bars/HpBar
@onready var hp_text: Label = $Root/PlayerPanel/HBox/Bars/HpBar/HpText
@onready var sp_bar: ProgressBar = $Root/PlayerPanel/HBox/Bars/SpBar
@onready var sp_text: Label = $Root/PlayerPanel/HBox/Bars/SpBar/SpText
@onready var pipe_label: Label = $Root/PlayerPanel/HBox/Bars/PipeLabel

@onready var combo_label: Label = $Root/ComboLabel
@onready var go_label: Label = $Root/GoLabel
@onready var controls_label: Label = $Root/ControlsLabel

@onready var boss_panel: PanelContainer = $Root/BossPanel
@onready var boss_name_label: Label = $Root/BossPanel/VBox/BossName
@onready var boss_hp_bar: ProgressBar = $Root/BossPanel/VBox/BossHpBar

@onready var banner_label: Label = $Root/BannerLabel
@onready var cutin_panel: PanelContainer = $Root/CutinPanel
@onready var cutin_portrait: TextureRect = $Root/CutinPanel/HBox/CutinPortrait
@onready var cutin_label: Label = $Root/CutinPanel/HBox/CutinLabel

@onready var callout_panel: PanelContainer = $Root/CalloutPanel
@onready var callout_portrait: TextureRect = $Root/CalloutPanel/HBox/CalloutPortrait
@onready var callout_label: Label = $Root/CalloutPanel/HBox/CalloutLabel

@onready var pause_overlay: ColorRect = $Root/PauseOverlay
@onready var pause_title: Label = $Root/PauseOverlay/Center/Panel/VBox/PauseTitle
@onready var resume_btn: Button = $Root/PauseOverlay/Center/Panel/VBox/ResumeBtn
@onready var retry_btn: Button = $Root/PauseOverlay/Center/Panel/VBox/RetryBtn
@onready var quit_btn: Button = $Root/PauseOverlay/Center/Panel/VBox/QuitBtn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameManager.ensure_translations_loaded()
	_apply_static_translations()
	_connect_signals()
	boss_panel.visible = false
	banner_label.visible = false
	cutin_panel.visible = false
	callout_panel.visible = false
	combo_label.visible = false
	go_label.visible = false
	pause_overlay.visible = false


func _apply_static_translations() -> void:
	go_label.text = tr("ui_hud_go_01")
	controls_label.text = tr("ui_hud_controls_01")
	pause_title.text = tr("ui_pause_title_01")
	resume_btn.text = tr("ui_pause_resume_01")
	retry_btn.text = tr("ui_pause_retry_01")
	quit_btn.text = tr("ui_pause_quit_01")


func _connect_signals() -> void:
	CombatEventBus.player_hud_updated.connect(_on_player_hud_updated)
	CombatEventBus.combo_updated.connect(_on_combo_updated)
	CombatEventBus.callout_requested.connect(_on_callout_requested)
	CombatEventBus.special_cutin_requested.connect(_on_special_cutin_requested)
	CombatEventBus.wave_banner_requested.connect(_on_wave_banner_requested)
	CombatEventBus.go_arrow_toggled.connect(_on_go_arrow_toggled)
	CombatEventBus.boss_hud_updated.connect(_on_boss_hud_updated)
	CombatEventBus.player_defeated.connect(_on_player_defeated)
	resume_btn.pressed.connect(_on_resume_pressed)
	retry_btn.pressed.connect(_on_retry_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("p1_pause") and not _is_game_over:
		var next_paused: bool = not get_tree().paused
		get_tree().paused = next_paused
		pause_overlay.visible = next_paused
		resume_btn.visible = true
		pause_title.text = tr("ui_pause_title_01")
		if next_paused:
			resume_btn.grab_focus()


func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			banner_label.visible = false
	if _callout_timer > 0.0:
		_callout_timer -= delta
		if _callout_timer <= 0.0:
			callout_panel.visible = false
	if _cutin_timer > 0.0:
		_cutin_timer -= delta
		if _cutin_timer <= 0.0:
			cutin_panel.visible = false
	if _go_visible:
		_go_blink_time += delta
		go_label.visible = fmod(_go_blink_time, 0.8) < 0.5


func _load_portrait(speaker_id: String, mood: String) -> Texture2D:
	var key: String = "%s_%s" % [speaker_id, mood]
	if _portrait_cache.has(key):
		return _portrait_cache[key] as Texture2D
	var path: String = "res://assets/portraits/%s.png" % key
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path) as Texture2D
	_portrait_cache[key] = tex
	return tex


func _on_player_hud_updated(
	character_id: String,
	hp: int,
	max_hp: int,
	meter: float,
	max_meter: float,
	pipe_uses: int,
	mood: String
) -> void:
	var res: CharacterStatsResource = ProgressionManager.get_character_resource(character_id)
	name_label.text = tr(res.name_line_id)
	level_label.text = GameManager.format_line("ui_hud_lv_01", {"n": ProgressionManager.get_level(character_id)})
	portrait_rect.texture = _load_portrait(character_id, mood)

	hp_bar.max_value = float(maxi(1, max_hp))
	hp_bar.value = float(hp)
	hp_text.text = "%s %d/%d" % [tr("ui_hud_hp_01"), hp, max_hp]

	sp_bar.max_value = maxf(1.0, max_meter)
	sp_bar.value = meter
	sp_text.text = "%s %d%%" % [tr("ui_hud_sp_01"), int(round((meter / maxf(1.0, max_meter)) * 100.0))]

	pipe_label.visible = pipe_uses > 0
	if pipe_uses > 0:
		pipe_label.text = GameManager.format_line("ui_hud_pipe_01", {"n": pipe_uses})


func _on_combo_updated(combo_count: int) -> void:
	combo_label.visible = combo_count >= 2
	if combo_count >= 2:
		combo_label.text = GameManager.format_line("ui_combo_01", {"n": combo_count})


func _on_callout_requested(speaker_id: String, line_id: String, mood: String, is_banner: bool) -> void:
	var line_text: String = tr(line_id)
	if is_banner:
		banner_label.text = line_text
		banner_label.visible = true
		_banner_timer = 2.0
	var tex: Texture2D = _load_portrait(speaker_id, mood)
	callout_portrait.texture = tex
	callout_portrait.visible = tex != null
	callout_label.text = line_text
	callout_panel.visible = true
	_callout_timer = 2.4


func _on_special_cutin_requested(character_id: String, line_id: String) -> void:
	cutin_portrait.texture = _load_portrait(character_id, "grit")
	cutin_label.text = tr(line_id)
	cutin_panel.visible = true
	_cutin_timer = 1.25


func _on_wave_banner_requested(line_id: String) -> void:
	banner_label.text = tr(line_id)
	banner_label.visible = true
	_banner_timer = 2.0


func _on_go_arrow_toggled(visible_state: bool) -> void:
	_go_visible = visible_state
	_go_blink_time = 0.0
	go_label.visible = visible_state


func _on_boss_hud_updated(visible_state: bool, name_line_id: String, hp: int, max_hp: int) -> void:
	boss_panel.visible = visible_state
	if visible_state:
		boss_name_label.text = tr(name_line_id)
		boss_hp_bar.max_value = float(maxi(1, max_hp))
		boss_hp_bar.value = float(hp)


func _on_player_defeated() -> void:
	_is_game_over = true
	get_tree().paused = true
	pause_title.text = tr("ui_game_over_01")
	resume_btn.visible = false
	pause_overlay.visible = true
	retry_btn.grab_focus()


func _on_resume_pressed() -> void:
	get_tree().paused = false
	pause_overlay.visible = false


func _on_retry_pressed() -> void:
	GameManager.start_stage_01(GameManager.selected_character_id)


func _on_quit_pressed() -> void:
	GameManager.go_to_title()
