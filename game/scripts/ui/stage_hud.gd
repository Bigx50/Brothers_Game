class_name StageHUD
extends CanvasLayer
## Streets of Rage 4 x Castle Crashers HUD: delayed-damage ghost HP bar, live XP bar, Gold & Egg Roll pouch,
## combo heat ramp, mid-stage [TAB] StatAllocationPanel drawer, level-up banners, and pause menu.

const STAT_PANEL_SCENE: PackedScene = preload("res://scenes/ui/stat_allocation_panel.tscn")

var _banner_timer: float = 0.0
var _callout_timer: float = 0.0
var _go_blink_time: float = 0.0
var _go_visible: bool = false
var _is_game_over: bool = false
var _is_stage_cleared: bool = false
var _stats_open: bool = false
var _active_char_id: String = "long"
var _combo_pop_scale: float = 1.0
var _hp_ghost_val: float = 100.0
var _pts_pulse_t: float = 0.0
var _portrait_cache: Dictionary = {}

var _hp_ghost_bar: ProgressBar
var _xp_bar: ProgressBar
var _xp_text: Label
var _rpg_strip_label: Label
var _pts_badge_label: Label
var _stats_backdrop: ColorRect
var _stats_panel: StatAllocationPanel
var _mute_btn: Button

@onready var root_ctrl: Control = $Root
@onready var player_panel: PanelContainer = $Root/PlayerPanel
@onready var bars_vbox: VBoxContainer = $Root/PlayerPanel/HBox/Bars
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
@onready var special_cutin: SpecialCutinBanner = $Root/SpecialCutin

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
	_build_sor4_rpg_hud_widgets()
	_apply_static_translations()
	_connect_signals()
	boss_panel.visible = false
	banner_label.visible = false
	if special_cutin != null:
		special_cutin.visible = false
	callout_panel.visible = false
	combo_label.visible = false
	go_label.visible = false
	pause_overlay.visible = false


func _build_sor4_rpg_hud_widgets() -> void:
	# Expand PlayerPanel cleanly to house Live XP bar + Gold/Potion RPG strip
	player_panel.offset_right = 570.0
	player_panel.offset_bottom = 216.0

	# Delayed-damage ghost bar behind hp_bar fill (SoR4 impact readability)
	_hp_ghost_bar = ProgressBar.new()
	_hp_ghost_bar.show_percentage = false
	_hp_ghost_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_ghost_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hp_ghost_bar.z_index = -1
	var ghost_bg: StyleBoxFlat = StyleBoxFlat.new()
	ghost_bg.bg_color = Color(0.14, 0.14, 0.17, 1.0)
	ghost_bg.set_corner_radius_all(6)
	var ghost_fill: StyleBoxFlat = StyleBoxFlat.new()
	ghost_fill.bg_color = Color(1.0, 0.84, 0.34, 0.92)
	ghost_fill.set_corner_radius_all(6)
	_hp_ghost_bar.add_theme_stylebox_override(&"background", ghost_bg)
	_hp_ghost_bar.add_theme_stylebox_override(&"fill", ghost_fill)
	hp_bar.add_child(_hp_ghost_bar)
	hp_bar.move_child(_hp_ghost_bar, 0)

	# Live Castle Crashers XP Bar
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(0.0, 18.0)
	_xp_bar.show_percentage = false
	var xp_bg: StyleBoxFlat = StyleBoxFlat.new()
	xp_bg.bg_color = Color(0.12, 0.14, 0.18, 1.0)
	xp_bg.set_corner_radius_all(5)
	var xp_fill: StyleBoxFlat = StyleBoxFlat.new()
	xp_fill.bg_color = Color(0.98, 0.78, 0.18, 1.0)
	xp_fill.set_corner_radius_all(5)
	_xp_bar.add_theme_stylebox_override(&"background", xp_bg)
	_xp_bar.add_theme_stylebox_override(&"fill", xp_fill)
	bars_vbox.add_child(_xp_bar)

	_xp_text = Label.new()
	_xp_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_xp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_xp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_xp_text.add_theme_font_size_override(&"font_size", 14)
	_xp_text.add_theme_color_override(&"font_color", Color(0.98, 0.96, 0.90, 1.0))
	_xp_text.add_theme_color_override(&"font_outline_color", Color(0.08, 0.07, 0.07, 1.0))
	_xp_text.add_theme_constant_override(&"outline_size", 3)
	_xp_bar.add_child(_xp_text)

	# Gold + Carried Egg Roll Pouch + Equipped Gear strip
	_rpg_strip_label = Label.new()
	_rpg_strip_label.add_theme_font_size_override(&"font_size", 17)
	_rpg_strip_label.add_theme_color_override(&"font_color", Color(1.0, 0.90, 0.42, 1.0))
	bars_vbox.add_child(_rpg_strip_label)

	# Pulsing [TAB] LEVEL UP (+N PTS) callout badge positioned below PlayerPanel & strictly beneath PauseOverlay
	_pts_badge_label = Label.new()
	_pts_badge_label.position = Vector2(36.0, 224.0)
	_pts_badge_label.add_theme_font_size_override(&"font_size", 24)
	_pts_badge_label.add_theme_color_override(&"font_color", Color(1.0, 0.88, 0.24, 1.0))
	_pts_badge_label.add_theme_color_override(&"font_outline_color", Color(0.118, 0.098, 0.094, 1.0))
	_pts_badge_label.add_theme_constant_override(&"outline_size", 6)
	_pts_badge_label.visible = false
	root_ctrl.add_child(_pts_badge_label)
	root_ctrl.move_child(_pts_badge_label, pause_overlay.get_index())
	player_panel.resized.connect(_sync_pts_badge_position)

	# Mid-stage [TAB] Castle Crashers Stat Allocation Overlay (also beneath PauseOverlay)
	_stats_backdrop = ColorRect.new()
	_stats_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stats_backdrop.color = Color(0.04, 0.05, 0.08, 0.65)
	_stats_backdrop.visible = false
	root_ctrl.add_child(_stats_backdrop)
	root_ctrl.move_child(_stats_backdrop, pause_overlay.get_index())

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stats_backdrop.add_child(center)

	_stats_panel = STAT_PANEL_SCENE.instantiate() as StatAllocationPanel
	center.add_child(_stats_panel)
	_stats_panel.closed_requested.connect(_toggle_stats_drawer.bind(false))

	# Pause Menu Audio Mute/Unmute Toggle Button
	var pause_vbox: VBoxContainer = $Root/PauseOverlay/Center/Panel/VBox as VBoxContainer
	_mute_btn = Button.new()
	_mute_btn.name = "MuteBtn"
	_mute_btn.custom_minimum_size = Vector2(0.0, 56.0)
	_mute_btn.add_theme_font_size_override(&"font_size", 28)
	pause_vbox.add_child(_mute_btn)
	pause_vbox.move_child(_mute_btn, quit_btn.get_index())


func _apply_static_translations() -> void:
	go_label.text = tr("ui_hud_go_01")
	controls_label.text = tr("ui_hud_controls_01")
	pause_title.text = tr("ui_pause_title_01")
	resume_btn.text = tr("ui_pause_resume_01")
	retry_btn.text = tr("ui_pause_retry_01")
	_refresh_mute_button_label()
	quit_btn.text = tr("ui_pause_quit_01")


func _refresh_mute_button_label() -> void:
	if _mute_btn != null:
		_mute_btn.text = tr("ui_pause_unmute_01") if AudioManager.is_muted() else tr("ui_pause_mute_01")


func _connect_signals() -> void:
	CombatEventBus.player_hud_updated.connect(_on_player_hud_updated)
	CombatEventBus.combo_updated.connect(_on_combo_updated)
	CombatEventBus.callout_requested.connect(_on_callout_requested)
	CombatEventBus.special_cutin_requested.connect(_on_special_cutin_requested)
	CombatEventBus.wave_banner_requested.connect(_on_wave_banner_requested)
	CombatEventBus.banner_text_requested.connect(_on_banner_text_requested)
	CombatEventBus.level_up_fx_requested.connect(_on_level_up_fx_requested)
	CombatEventBus.go_arrow_toggled.connect(_on_go_arrow_toggled)
	CombatEventBus.boss_hud_updated.connect(_on_boss_hud_updated)
	CombatEventBus.player_defeated.connect(_on_player_defeated)
	CombatEventBus.stage_cleared.connect(_on_stage_cleared)
	resume_btn.pressed.connect(_on_resume_pressed)
	retry_btn.pressed.connect(_on_retry_pressed)
	if _mute_btn != null:
		_mute_btn.pressed.connect(_on_mute_pressed)
	quit_btn.pressed.connect(_on_quit_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if _is_game_over or _is_stage_cleared:
		return
	if event.is_action_pressed("p1_stats"):
		if pause_overlay.visible:
			return
		_toggle_stats_drawer(not _stats_open)
		return
	if event.is_action_pressed("p1_pause"):
		if _stats_open:
			_toggle_stats_drawer(false)
			return
		var next_paused: bool = not get_tree().paused
		get_tree().paused = next_paused
		pause_overlay.visible = next_paused
		resume_btn.visible = true
		pause_title.text = tr("ui_pause_title_01")
		if next_paused:
			_refresh_mute_button_label()
			resume_btn.grab_focus()


func _toggle_stats_drawer(open_state: bool) -> void:
	_stats_open = open_state
	_stats_backdrop.visible = _stats_open
	pause_overlay.visible = false
	get_tree().paused = _stats_open
	if _stats_open and _stats_panel != null:
		_stats_panel.setup(_active_char_id, true)
		_stats_panel.grab_initial_focus()


func _sync_pts_badge_position() -> void:
	if _pts_badge_label != null and player_panel != null:
		_pts_badge_label.position = Vector2(36.0, player_panel.position.y + player_panel.size.y + 8.0)


func _process(delta: float) -> void:
	if _hp_ghost_bar != null:
		if _hp_ghost_val > hp_bar.value:
			_hp_ghost_val = move_toward(_hp_ghost_val, hp_bar.value, delta * maxf(22.0, hp_bar.max_value * 0.42))
		else:
			_hp_ghost_val = hp_bar.value
		_hp_ghost_bar.max_value = hp_bar.max_value
		_hp_ghost_bar.value = _hp_ghost_val

	if _pts_badge_label != null and _pts_badge_label.visible:
		_sync_pts_badge_position()
		_pts_pulse_t += delta
		var sc: float = 1.0 + sin(_pts_pulse_t * 7.0) * 0.06
		_pts_badge_label.scale = Vector2(sc, sc)

	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			banner_label.visible = false
	if _callout_timer > 0.0:
		_callout_timer -= delta
		if _callout_timer <= 0.0:
			callout_panel.visible = false
	if _go_visible:
		_go_blink_time += delta
		go_label.visible = fmod(_go_blink_time, 0.8) < 0.5
	if _combo_pop_scale > 1.0:
		_combo_pop_scale = move_toward(_combo_pop_scale, 1.0, delta * 2.8)
		combo_label.scale = Vector2(_combo_pop_scale, _combo_pop_scale)


func _load_portrait(speaker_id: String, mood: String) -> Texture2D:
	var key: String = "%s_%s" % [speaker_id, mood]
	if _portrait_cache.has(key):
		return _portrait_cache[key] as Texture2D
	var primary_path: String = "res://art/portraits/%s/%s.png" % [speaker_id, mood]
	if not ResourceLoader.exists(primary_path):
		return null
	var tex: Texture2D = load(primary_path) as Texture2D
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
	_active_char_id = character_id
	var res: CharacterStatsResource = ProgressionManager.get_character_resource(character_id)
	var eff: Dictionary = ProgressionManager.get_effective_stats(character_id)
	name_label.text = tr(res.name_line_id)
	level_label.text = GameManager.format_line("ui_hud_lv_01", {"n": int(eff["level"])})
	portrait_rect.texture = _load_portrait(character_id, mood)

	hp_bar.max_value = float(maxi(1, max_hp))
	hp_bar.value = float(hp)
	hp_text.text = "%s %d/%d" % [tr("ui_hud_hp_01"), hp, max_hp]

	sp_bar.max_value = maxf(1.0, max_meter)
	sp_bar.value = meter
	sp_text.text = "%s %d%%" % [tr("ui_hud_sp_01"), int(round((meter / maxf(1.0, max_meter)) * 100.0))]

	var prev_xp: int = int(eff["prev_level_xp"])
	var next_xp: int = int(eff["next_level_xp"])
	var cur_xp: int = int(eff["xp"])
	if int(eff["level"]) >= ProgressionManager.level_curve.max_level or next_xp <= prev_xp:
		_xp_bar.max_value = 1.0
		_xp_bar.value = 1.0
	else:
		var span: int = maxi(1, next_xp - prev_xp)
		_xp_bar.max_value = float(span)
		_xp_bar.value = float(clampi(cur_xp - prev_xp, 0, span))
	_xp_text.text = GameManager.format_line("ui_hud_xp_01", {"cur": cur_xp, "max": next_xp})

	var wpn: WeaponDataResource = ProgressionManager.get_equipped_weapon(character_id)
	_rpg_strip_label.text = "%s  ·  %s  ·  %s" % [
		GameManager.format_line("ui_hud_gold_01", {"n": int(eff["gold"])}),
		GameManager.format_line("ui_hud_potion_01", {"n": int(eff["egg_roll_potions"])}),
		tr(wpn.name_line_id),
	]

	var unspent: int = int(eff["unspent_points"])
	_pts_badge_label.visible = unspent > 0
	if unspent > 0:
		_pts_badge_label.text = GameManager.format_line("ui_hud_pts_ready_01", {"n": unspent})

	pipe_label.visible = pipe_uses > 0
	if pipe_uses > 0:
		pipe_label.text = GameManager.format_line("ui_hud_pipe_01", {"n": pipe_uses})
	_sync_pts_badge_position()
	_sync_pts_badge_position.call_deferred()


func _on_combo_updated(combo_count: int) -> void:
	combo_label.visible = combo_count >= 2
	if combo_count >= 2:
		combo_label.text = GameManager.format_line("ui_combo_01", {"n": combo_count})
		_combo_pop_scale = 1.38 if combo_count >= 10 else 1.24
		combo_label.pivot_offset = combo_label.size * 0.5
		combo_label.scale = Vector2(_combo_pop_scale, _combo_pop_scale)
		if combo_count >= 10:
			combo_label.add_theme_color_override(&"font_color", Color(1.0, 0.42, 0.14, 1.0))
		elif combo_count >= 5:
			combo_label.add_theme_color_override(&"font_color", Color(1.0, 0.78, 0.16, 1.0))
		else:
			combo_label.add_theme_color_override(&"font_color", Color(1.0, 0.94, 0.45, 1.0))


func _on_callout_requested(speaker_id: String, line_id: String, mood: String, is_banner: bool) -> void:
	var txt: String = tr(line_id)
	if is_banner:
		banner_label.text = txt
		banner_label.add_theme_color_override(&"font_color", Color(1.0, 0.90, 0.34, 1.0))
		banner_label.visible = true
		_banner_timer = 2.2
	callout_label.text = txt
	callout_portrait.texture = _load_portrait(speaker_id, mood)
	callout_panel.visible = true
	_callout_timer = 2.6


func _on_special_cutin_requested(character_id: String, line_id: String) -> void:
	if special_cutin != null:
		special_cutin.show_cutin(character_id, line_id)


func _on_wave_banner_requested(line_id: String) -> void:
	banner_label.text = tr(line_id)
	banner_label.add_theme_color_override(&"font_color", Color(1.0, 0.90, 0.25, 1.0))
	banner_label.visible = true
	_banner_timer = 2.4


func _on_banner_text_requested(text_str: String, tint_color: Color) -> void:
	banner_label.text = text_str
	banner_label.add_theme_color_override(&"font_color", tint_color)
	banner_label.visible = true
	_banner_timer = 2.4


func _on_level_up_fx_requested(_character_id: String, new_level: int, unlocked_moves: Array) -> void:
	var msg: String = GameManager.format_line("ui_level_up_banner_01", {"n": new_level})
	if not unlocked_moves.is_empty():
		var first_move: Dictionary = unlocked_moves[0] as Dictionary
		var move_name: String = tr(String(first_move["name_line_id"]))
		msg += "\n" + GameManager.format_line("ui_move_unlocked_01", {"name": move_name})
	banner_label.text = msg
	banner_label.add_theme_color_override(&"font_color", Color(1.0, 0.88, 0.22, 1.0))
	banner_label.visible = true
	_banner_timer = 2.8


func _on_go_arrow_toggled(visible_state: bool) -> void:
	_go_visible = visible_state
	go_label.visible = visible_state
	_go_blink_time = 0.0


func _on_boss_hud_updated(visible_state: bool, name_line_id: String, hp: int, max_hp: int) -> void:
	boss_panel.visible = visible_state
	if visible_state:
		boss_name_label.text = tr(name_line_id)
		boss_hp_bar.max_value = float(maxi(1, max_hp))
		boss_hp_bar.value = float(hp)


func _on_player_defeated() -> void:
	_is_game_over = true
	_stats_open = false
	_stats_backdrop.visible = false
	get_tree().paused = true
	pause_title.text = tr("ui_game_over_01")
	resume_btn.visible = false
	pause_overlay.visible = true
	_refresh_mute_button_label()
	retry_btn.grab_focus()


func _on_stage_cleared(_summary: Dictionary) -> void:
	_is_stage_cleared = true
	_stats_open = false
	_stats_backdrop.visible = false
	pause_overlay.visible = false
	get_tree().paused = false


func _on_resume_pressed() -> void:
	get_tree().paused = false
	pause_overlay.visible = false


func _on_retry_pressed() -> void:
	get_tree().paused = false
	GameManager.start_stage_01(GameManager.selected_character_id)


func _on_mute_pressed() -> void:
	AudioManager.toggle_mute()
	_refresh_mute_button_label()


func _on_quit_pressed() -> void:
	get_tree().paused = false
	GameManager.go_to_title()
