class_name StatAllocationPanel
extends PanelContainer
## Reusable Castle Crashers–style segmented 20-pip STR/DEF/SPI/AGI stat allocation panel + move unlock checklist.

signal closed_requested()

const MAX_PIPS: int = 20
const STAT_META: Array[Dictionary] = [
	{"key": "str", "line_id": "ui_stat_str_01", "color": Color(0.92, 0.28, 0.24, 1.0)},
	{"key": "def", "line_id": "ui_stat_def_01", "color": Color(0.28, 0.62, 0.96, 1.0)},
	{"key": "spi", "line_id": "ui_stat_spi_01", "color": Color(0.96, 0.76, 0.20, 1.0)},
	{"key": "agi", "line_id": "ui_stat_agi_01", "color": Color(0.24, 0.84, 0.44, 1.0)},
]

var character_id: String = "long"
var show_close_button: bool = false
var focus_fallback_control: Control = null
var _rows: Dictionary = {}
var _title_lbl: Label
var _points_lbl: Label
var _moves_lbl: Label
var _close_btn: Button


func _ready() -> void:
	GameManager.ensure_translations_loaded()
	_build_ui()
	refresh(character_id)


func setup(next_character_id: String, allow_close: bool = false) -> void:
	character_id = next_character_id
	show_close_button = allow_close
	if _close_btn != null:
		_close_btn.visible = show_close_button
	refresh(character_id)


func _build_ui() -> void:
	if _title_lbl != null:
		return
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.10, 0.14, 0.96)
	style.border_color = Color(0.96, 0.78, 0.22, 1.0)
	style.set_border_width_all(4)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(20)
	add_theme_stylebox_override(&"panel", style)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 12)
	add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	vbox.add_child(header)

	_title_lbl = Label.new()
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override(&"font_size", 28)
	_title_lbl.add_theme_color_override(&"font_color", Color(1.0, 0.86, 0.24, 1.0))
	header.add_child(_title_lbl)

	_points_lbl = Label.new()
	_points_lbl.add_theme_font_size_override(&"font_size", 24)
	_points_lbl.add_theme_color_override(&"font_color", Color(0.45, 0.94, 1.0, 1.0))
	header.add_child(_points_lbl)

	for meta: Dictionary in STAT_META:
		var key: String = String(meta["key"])
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 10)
		vbox.add_child(row)

		var lbl: Label = Label.new()
		lbl.custom_minimum_size = Vector2(92.0, 0.0)
		lbl.add_theme_font_size_override(&"font_size", 22)
		lbl.add_theme_color_override(&"font_color", meta["color"] as Color)
		row.add_child(lbl)

		var pip_row: HBoxContainer = HBoxContainer.new()
		pip_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pip_row.add_theme_constant_override(&"separation", 4)
		row.add_child(pip_row)

		var pips: Array[ColorRect] = []
		for _pi: int in range(MAX_PIPS):
			var pip: ColorRect = ColorRect.new()
			pip.custom_minimum_size = Vector2(16.0, 24.0)
			pip.color = Color(0.18, 0.20, 0.25, 1.0)
			pip_row.add_child(pip)
			pips.append(pip)

		var btn: Button = Button.new()
		btn.text = tr("ui_stat_add_01")
		btn.custom_minimum_size = Vector2(68.0, 36.0)
		btn.add_theme_font_size_override(&"font_size", 20)
		btn.pressed.connect(_on_allocate.bind(key))
		row.add_child(btn)

		_rows[key] = {"label": lbl, "pips": pips, "btn": btn, "meta": meta}

	_moves_lbl = Label.new()
	_moves_lbl.add_theme_font_size_override(&"font_size", 18)
	_moves_lbl.add_theme_color_override(&"font_color", Color(0.86, 0.90, 0.96, 1.0))
	_moves_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_moves_lbl)

	_close_btn = Button.new()
	_close_btn.custom_minimum_size = Vector2(220.0, 44.0)
	_close_btn.add_theme_font_size_override(&"font_size", 20)
	_close_btn.visible = show_close_button
	_close_btn.pressed.connect(func() -> void: closed_requested.emit())
	vbox.add_child(_close_btn)


func _on_allocate(stat_key: String) -> void:
	if ProgressionManager.allocate_stat(character_id, stat_key):
		AudioManager.play_sfx("pickup", 0.05)
		refresh(character_id)
		var info: Dictionary = _rows.get(stat_key, {}) as Dictionary
		var pressed_btn: Button = info.get("btn", null) as Button
		if pressed_btn != null and pressed_btn.disabled:
			grab_initial_focus()


func get_enabled_stat_buttons() -> Array[Button]:
	var enabled: Array[Button] = []
	for meta: Dictionary in STAT_META:
		var key: String = String(meta["key"])
		if _rows.has(key):
			var info: Dictionary = _rows[key] as Dictionary
			var btn: Button = info["btn"] as Button
			if btn != null and not btn.disabled:
				enabled.append(btn)
	return enabled


func grab_initial_focus() -> void:
	var enabled: Array[Button] = get_enabled_stat_buttons()
	if not enabled.is_empty():
		enabled[0].grab_focus()
		return
	if show_close_button and _close_btn != null and _close_btn.visible:
		_close_btn.grab_focus()
	elif focus_fallback_control != null and is_instance_valid(focus_fallback_control):
		focus_fallback_control.grab_focus()


func refresh(next_char_id: String = "") -> void:
	if not next_char_id.is_empty():
		character_id = next_char_id
	if _title_lbl == null:
		return
	var eff: Dictionary = ProgressionManager.get_effective_stats(character_id)
	var unspent: int = int(eff["unspent_points"])
	var lv: int = int(eff["level"])

	_title_lbl.text = "%s · %s" % [
		tr("ui_stats_title_01"),
		GameManager.format_line("ui_hud_lv_01", {"n": lv}),
	]
	_points_lbl.text = GameManager.format_line("ui_stat_points_01", {"n": unspent})
	_close_btn.text = tr("ui_stats_close_01")

	for meta: Dictionary in STAT_META:
		var key: String = String(meta["key"])
		var info: Dictionary = _rows[key] as Dictionary
		var lbl: Label = info["label"] as Label
		var pips: Array = info["pips"] as Array
		var btn: Button = info["btn"] as Button
		var base_val: int = int(eff["base_" + key])
		var bonus_val: int = int(eff["bonus_" + key])
		var total_val: int = int(eff[key])
		var col: Color = meta["color"] as Color
		lbl.text = "%s %d" % [tr(String(meta["line_id"])), total_val]
		btn.disabled = not ProgressionManager.can_allocate_stat(character_id, key)

		# Respect negative gear penalties (e.g. -1 AGI) so lit pips always match total_val
		var base_shown: int = clampi(mini(base_val, total_val), 0, MAX_PIPS)
		var core_shown: int = clampi(mini(base_val + bonus_val, total_val), 0, MAX_PIPS)
		var total_shown: int = clampi(total_val, 0, MAX_PIPS)
		for i: int in range(MAX_PIPS):
			var pip: ColorRect = pips[i] as ColorRect
			if i < base_shown:
				pip.color = col.darkened(0.22)
			elif i < core_shown:
				pip.color = col
			elif i < total_shown:
				pip.color = Color(1.0, 0.94, 0.45, 1.0)
			else:
				pip.color = Color(0.18, 0.20, 0.25, 1.0)

	var enabled_btns: Array[Button] = get_enabled_stat_buttons()
	for i: int in range(enabled_btns.size()):
		var b: Button = enabled_btns[i]
		b.focus_neighbor_top = enabled_btns[i - 1].get_path() if i > 0 else NodePath("")
		if i + 1 < enabled_btns.size():
			b.focus_neighbor_bottom = enabled_btns[i + 1].get_path()
		elif show_close_button and _close_btn != null:
			b.focus_neighbor_bottom = _close_btn.get_path()
		elif focus_fallback_control != null and is_instance_valid(focus_fallback_control):
			b.focus_neighbor_bottom = focus_fallback_control.get_path()
	if _close_btn != null and show_close_button:
		_close_btn.focus_neighbor_top = enabled_btns[enabled_btns.size() - 1].get_path() if not enabled_btns.is_empty() else NodePath("")

	var move_parts: Array[String] = []
	var ok_mark: String = tr("ui_move_ok_01")
	var lock_mark: String = tr("ui_move_locked_01")
	for entry: Dictionary in MoveUnlockTable.UNLOCK_ENTRIES:
		var req: int = int(entry["level"])
		var mark: String = ok_mark if lv >= req else lock_mark
		move_parts.append("%s %s" % [mark, tr(String(entry["name_line_id"]))])
	_moves_lbl.text = "%s:  %s" % [tr("ui_stats_moves_01"), "   |   ".join(move_parts)]
