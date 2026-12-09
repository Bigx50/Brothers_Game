class_name BrotherSelectScreen
extends Control
## Interactive 4-brother character select displaying persisted stats, specials, and join callout.

var _selected_index: int = 0
var _confirming: bool = false
var _confirm_timer: float = 0.0
var _chosen_id: String = "long"
var _cards: Array[PanelContainer] = []

@onready var header_label: Label = $Margin/VBox/HeaderLabel
@onready var roster_row: HBoxContainer = $Margin/VBox/RosterRow
@onready var detail_name: Label = $Margin/VBox/DetailPanel/HBox/InfoCol/DetailName
@onready var detail_role: Label = $Margin/VBox/DetailPanel/HBox/InfoCol/DetailRole
@onready var detail_stats: Label = $Margin/VBox/DetailPanel/HBox/InfoCol/DetailStats
@onready var detail_specials: Label = $Margin/VBox/DetailPanel/HBox/SpecCol/DetailSpecials
@onready var detail_callout: Label = $Margin/VBox/DetailPanel/HBox/SpecCol/DetailCallout
@onready var start_hint: Label = $Margin/VBox/FooterRow/StartHint
@onready var back_hint: Label = $Margin/VBox/FooterRow/BackHint

var _shop_btn: Button


func _ready() -> void:
	GameManager.ensure_translations_loaded()
	AudioManager.play_bgm("title_shop")
	header_label.text = tr("ui_select_01")
	start_hint.text = tr("ui_select_start_01")
	back_hint.text = tr("ui_select_back_01")
	_selected_index = maxi(0, ProgressionManager.CHARACTER_ORDER.find(GameManager.selected_character_id))
	_build_shop_button()
	_build_roster_cards()
	_wire_footer_hint_clicks()
	_refresh_selection()


func _wire_footer_hint_clicks() -> void:
	start_hint.mouse_filter = Control.MOUSE_FILTER_STOP
	start_hint.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	start_hint.gui_input.connect(func(ev: InputEvent) -> void:
		if _confirming:
			return
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_confirm_selection()
	)
	back_hint.mouse_filter = Control.MOUSE_FILTER_STOP
	back_hint.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back_hint.gui_input.connect(func(ev: InputEvent) -> void:
		if _confirming:
			return
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				GameManager.go_to_title()
	)


func _process(delta: float) -> void:
	if _confirming and _confirm_timer > 0.0:
		_confirm_timer -= delta
		if _confirm_timer <= 0.0:
			GameManager.start_stage_01(_chosen_id)


func _build_shop_button() -> void:
	var footer: HBoxContainer = $Margin/VBox/FooterRow as HBoxContainer
	_shop_btn = Button.new()
	_shop_btn.text = tr("ui_shop_open_tab_01")
	_shop_btn.focus_mode = Control.FOCUS_NONE
	_shop_btn.custom_minimum_size = Vector2(360.0, 52.0)
	_shop_btn.add_theme_font_size_override(&"font_size", 22)
	_shop_btn.pressed.connect(func() -> void:
		if _confirming:
			return
		var chosen_id: String = ProgressionManager.CHARACTER_ORDER[_selected_index]
		GameManager.go_to_village_shop(chosen_id)
	)
	footer.add_child(_shop_btn)
	footer.move_child(_shop_btn, 1)


func _build_roster_cards() -> void:
	_cards.clear()
	var roster: Array[String] = ProgressionManager.CHARACTER_ORDER
	for idx: int in range(roster.size()):
		var char_id: String = roster[idx]
		var res: CharacterStatsResource = ProgressionManager.get_character_resource(char_id)
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(340.0, 390.0)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 10)
		card.add_child(vbox)

		var portrait: TextureRect = TextureRect.new()
		portrait.custom_minimum_size = Vector2(220.0, 220.0)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var p_path: String = res.get_portrait_path("neutral")
		if ResourceLoader.exists(p_path):
			portrait.texture = load(p_path) as Texture2D
		vbox.add_child(portrait)

		var name_lbl: Label = Label.new()
		name_lbl.text = tr(res.name_line_id)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 32)
		name_lbl.add_theme_color_override("font_color", res.primary_color)
		vbox.add_child(name_lbl)

		var lv_lbl: Label = Label.new()
		lv_lbl.text = "%s · %s" % [
			GameManager.format_line("ui_hud_lv_01", {"n": ProgressionManager.get_level(char_id)}),
			GameManager.format_line("ui_hud_gold_01", {"n": ProgressionManager.get_gold(char_id)}),
		]
		lv_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lv_lbl.add_theme_font_size_override("font_size", 22)
		vbox.add_child(lv_lbl)

		var click_btn: Button = Button.new()
		click_btn.flat = true
		click_btn.focus_mode = Control.FOCUS_NONE
		click_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		click_btn.pressed.connect(_on_card_clicked.bind(idx))
		card.add_child(click_btn)

		roster_row.add_child(card)
		_cards.append(card)


func _on_card_clicked(idx: int) -> void:
	if _confirming:
		return
	if _selected_index == idx:
		_confirm_selection()
	else:
		_selected_index = idx
		_refresh_selection()


func _unhandled_input(event: InputEvent) -> void:
	if _confirming:
		return
	if event.is_action_pressed("p1_left") or event.is_action_pressed("ui_left"):
		_selected_index = posmod(_selected_index - 1, ProgressionManager.CHARACTER_ORDER.size())
		_refresh_selection()
	elif event.is_action_pressed("p1_right") or event.is_action_pressed("ui_right"):
		_selected_index = posmod(_selected_index + 1, ProgressionManager.CHARACTER_ORDER.size())
		_refresh_selection()
	elif event.is_action_pressed("p1_stats") or event.is_action_pressed("p1_special"):
		var chosen_id: String = ProgressionManager.CHARACTER_ORDER[_selected_index]
		GameManager.go_to_village_shop(chosen_id)
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("p1_attack"):
		_confirm_selection()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("p1_pause"):
		GameManager.go_to_title()


func _refresh_selection() -> void:
	var roster: Array[String] = ProgressionManager.CHARACTER_ORDER
	for i: int in range(_cards.size()):
		var char_id: String = roster[i]
		var res: CharacterStatsResource = ProgressionManager.get_character_resource(char_id)
		var is_sel: bool = i == _selected_index
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0.15, 0.18, 0.25, 0.96) if is_sel else Color(0.09, 0.11, 0.15, 0.85)
		style.border_color = res.primary_color if is_sel else Color(0.26, 0.29, 0.36, 1.0)
		style.set_border_width_all(6 if is_sel else 2)
		style.set_corner_radius_all(18)
		style.set_content_margin_all(14)
		_cards[i].add_theme_stylebox_override("panel", style)

	var active_id: String = roster[_selected_index]
	var active_res: CharacterStatsResource = ProgressionManager.get_character_resource(active_id)
	var eff: Dictionary = ProgressionManager.get_effective_stats(active_id)
	var wpn: WeaponDataResource = ProgressionManager.get_equipped_weapon(active_id)
	var wisp: ElementalWispResource = ProgressionManager.get_equipped_wisp(active_id)
	detail_name.text = "%s · %s · %s" % [
		tr(active_res.name_line_id),
		GameManager.format_line("ui_hud_lv_01", {"n": int(eff["level"])}),
		GameManager.format_line("ui_hud_gold_01", {"n": int(eff["gold"])}),
	]
	detail_name.add_theme_color_override("font_color", active_res.primary_color)
	detail_role.text = "%s   |   %s + %s" % [tr(active_res.role_line_id), tr(wpn.name_line_id), tr(wisp.name_line_id)]
	detail_stats.text = "%s %d   %s %d   %s %d   %s %d   |   %s %d" % [
		tr("ui_stat_str_01"), int(eff["str"]),
		tr("ui_stat_def_01"), int(eff["def"]),
		tr("ui_stat_spi_01"), int(eff["spi"]),
		tr("ui_stat_agi_01"), int(eff["agi"]),
		tr("ui_hud_hp_01"), int(eff["max_hp"]),
	]

	var spec1_line: String = GameManager.format_line("ui_select_spec1_01", {"name": tr(active_res.special_1_name_id)})
	var spec2_status: String = tr("ui_select_unlocked_01") if bool(eff["second_special_unlocked"]) else tr("ui_select_locked_01")
	var spec2_line: String = GameManager.format_line(
		"ui_select_spec2_01",
		{"name": "%s (%s)" % [tr(active_res.special_2_name_id), spec2_status]}
	)
	detail_specials.text = "%s\n%s" % [spec1_line, spec2_line]
	detail_callout.text = tr(active_res.join_callout_id)


func _confirm_selection() -> void:
	_confirming = true
	if _shop_btn != null:
		_shop_btn.disabled = true
	_chosen_id = ProgressionManager.CHARACTER_ORDER[_selected_index]
	GameManager.selected_character_id = _chosen_id
	_confirm_timer = 0.45
