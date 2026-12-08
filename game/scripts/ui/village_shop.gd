class_name VillageShopScreen
extends Control
## Highland Village Merchant Shop for per-brother Weapons, Elemental Martial Wisps, and Crispy Egg Rolls.

var _character_id: String = "long"
var _active_tab: String = "weapons"
var _item_buttons: Array[Button] = []

@onready var title_label: Label = $Margin/VBox/TopBar/TitleLabel
@onready var gold_label: Label = $Margin/VBox/TopBar/GoldLabel
@onready var brother_portrait: TextureRect = $Margin/VBox/TopBar/BrotherPortrait
@onready var welcome_label: Label = $Margin/VBox/WelcomeLabel
@onready var tab_weapons_btn: Button = $Margin/VBox/TabRow/WeaponsTab
@onready var tab_wisps_btn: Button = $Margin/VBox/TabRow/WispsTab
@onready var tab_food_btn: Button = $Margin/VBox/TabRow/FoodTab
@onready var items_list: VBoxContainer = $Margin/VBox/Scroll/ItemsList
@onready var back_btn: Button = $Margin/VBox/FooterRow/BackBtn
@onready var fight_btn: Button = $Margin/VBox/FooterRow/FightBtn


func _ready() -> void:
	GameManager.ensure_translations_loaded()
	AudioManager.play_bgm("title_shop")
	_character_id = GameManager.selected_character_id
	title_label.text = tr("ui_shop_title_01")
	welcome_label.text = tr("ui_shop_welcome_01")
	tab_weapons_btn.text = tr("ui_shop_weapons_01")
	tab_wisps_btn.text = tr("ui_shop_wisps_01")
	tab_food_btn.text = tr("ui_shop_food_01")
	back_btn.text = tr("ui_shop_back_01")
	fight_btn.text = tr("ui_shop_fight_01")

	var res: CharacterStatsResource = ProgressionManager.get_character_resource(_character_id)
	var p_path: String = res.get_portrait_path("neutral")
	if ResourceLoader.exists(p_path):
		brother_portrait.texture = load(p_path) as Texture2D

	tab_weapons_btn.pressed.connect(func() -> void: _switch_tab("weapons"))
	tab_wisps_btn.pressed.connect(func() -> void: _switch_tab("wisps"))
	tab_food_btn.pressed.connect(func() -> void: _switch_tab("food"))
	back_btn.pressed.connect(func() -> void: GameManager.go_to_brother_select())
	fight_btn.pressed.connect(func() -> void: GameManager.start_stage_01(_character_id))
	_refresh_shop()
	_grab_default_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("p1_pause"):
		GameManager.go_to_brother_select()


func _switch_tab(tab_name: String) -> void:
	var keep_tab_focus: Control = _get_active_tab_button()
	var had_tab_focus: bool = get_viewport() != null and get_viewport().gui_get_focus_owner() in [tab_weapons_btn, tab_wisps_btn, tab_food_btn]
	_active_tab = tab_name
	_refresh_shop()
	if had_tab_focus:
		_get_active_tab_button().grab_focus()
	elif get_viewport() == null or get_viewport().gui_get_focus_owner() == null:
		_grab_default_focus()
	elif keep_tab_focus == null:
		_grab_default_focus()


func _get_active_tab_button() -> Button:
	if _active_tab == "wisps":
		return tab_wisps_btn
	if _active_tab == "food":
		return tab_food_btn
	return tab_weapons_btn


func _refresh_shop() -> void:
	var prev_item_idx: int = -1
	if get_viewport() != null:
		var focused_ctrl: Control = get_viewport().gui_get_focus_owner()
		if focused_ctrl is Button:
			prev_item_idx = _item_buttons.find(focused_ctrl as Button)

	var eff: Dictionary = ProgressionManager.get_effective_stats(_character_id)
	var res: CharacterStatsResource = ProgressionManager.get_character_resource(_character_id)
	gold_label.text = "%s · %s · %s" % [
		tr(res.name_line_id),
		GameManager.format_line("ui_hud_lv_01", {"n": int(eff["level"])}),
		GameManager.format_line("ui_hud_gold_01", {"n": int(eff["gold"])}),
	]
	_item_buttons.clear()
	for child: Node in items_list.get_children():
		items_list.remove_child(child)
		child.queue_free()

	if _active_tab == "weapons":
		_populate_weapons(int(eff["level"]), int(eff["gold"]), String(eff["equipped_weapon_id"]))
	elif _active_tab == "wisps":
		_populate_wisps(int(eff["gold"]), String(eff["equipped_wisp_id"]))
	else:
		_populate_food(int(eff["gold"]), int(eff["egg_roll_potions"]))

	_wire_focus_neighbors()
	if prev_item_idx >= 0:
		_restore_item_focus(prev_item_idx)


func _wire_focus_neighbors() -> void:
	var enabled_items: Array[Button] = []
	for btn: Button in _item_buttons:
		if not btn.disabled:
			enabled_items.append(btn)

	var active_tab_btn: Button = _get_active_tab_button()
	var top_target: NodePath = enabled_items[0].get_path() if not enabled_items.is_empty() else fight_btn.get_path()
	var bottom_target: NodePath = enabled_items[enabled_items.size() - 1].get_path() if not enabled_items.is_empty() else active_tab_btn.get_path()

	for tb: Button in [tab_weapons_btn, tab_wisps_btn, tab_food_btn]:
		tb.focus_neighbor_bottom = top_target

	tab_weapons_btn.focus_neighbor_right = tab_wisps_btn.get_path()
	tab_wisps_btn.focus_neighbor_left = tab_weapons_btn.get_path()
	tab_wisps_btn.focus_neighbor_right = tab_food_btn.get_path()
	tab_food_btn.focus_neighbor_left = tab_wisps_btn.get_path()

	for i: int in range(enabled_items.size()):
		var cur: Button = enabled_items[i]
		cur.focus_neighbor_top = active_tab_btn.get_path() if i == 0 else enabled_items[i - 1].get_path()
		cur.focus_neighbor_bottom = fight_btn.get_path() if i == enabled_items.size() - 1 else enabled_items[i + 1].get_path()

	back_btn.focus_neighbor_top = bottom_target
	fight_btn.focus_neighbor_top = bottom_target
	back_btn.focus_neighbor_right = fight_btn.get_path()
	fight_btn.focus_neighbor_left = back_btn.get_path()


func _grab_default_focus() -> void:
	for btn: Button in _item_buttons:
		if not btn.disabled:
			btn.grab_focus()
			return
	fight_btn.grab_focus()


func _restore_item_focus(prev_idx: int) -> void:
	if _item_buttons.is_empty():
		fight_btn.grab_focus()
		return
	var start_idx: int = clampi(prev_idx, 0, _item_buttons.size() - 1)
	if not _item_buttons[start_idx].disabled:
		_item_buttons[start_idx].grab_focus()
		return
	for idx: int in range(start_idx + 1, _item_buttons.size()):
		if not _item_buttons[idx].disabled:
			_item_buttons[idx].grab_focus()
			return
	for idx: int in range(start_idx - 1, -1, -1):
		if not _item_buttons[idx].disabled:
			_item_buttons[idx].grab_focus()
			return
	fight_btn.grab_focus()


func _populate_weapons(lv: int, gold: int, equipped_id: String) -> void:
	for wid: String in ProgressionManager.WEAPON_ORDER:
		var wpn: WeaponDataResource = ProgressionManager.get_weapon_resource(wid)
		var owned: bool = ProgressionManager.has_weapon(_character_id, wid)
		var is_eq: bool = (wid == equipped_id)
		var btn_text: String = ""
		var disabled: bool = false
		if is_eq:
			btn_text = tr("ui_shop_equipped_01")
			disabled = true
		elif owned:
			if lv < wpn.required_level:
				btn_text = GameManager.format_line("ui_shop_reqlv_01", {"n": wpn.required_level})
				disabled = true
			else:
				btn_text = tr("ui_shop_equip_01")
		else:
			btn_text = GameManager.format_line("ui_shop_buy_01", {"cost": wpn.shop_cost})
			disabled = gold < wpn.shop_cost

		_add_item_card(
			wpn.sprite_path,
			"%s (%s)" % [tr(wpn.name_line_id), GameManager.format_line("ui_hud_lv_01", {"n": wpn.required_level})],
			tr(wpn.desc_line_id),
			btn_text,
			disabled,
			func() -> void:
				if owned:
					if ProgressionManager.equip_weapon(_character_id, wid):
						AudioManager.play_sfx("pickup")
				else:
					if ProgressionManager.buy_weapon(_character_id, wid):
						AudioManager.play_sfx("shop_buy")
				_refresh_shop()
		)


func _populate_wisps(gold: int, equipped_id: String) -> void:
	for wisp_id: String in ProgressionManager.WISP_ORDER:
		var wisp: ElementalWispResource = ProgressionManager.get_wisp_resource(wisp_id)
		var owned: bool = ProgressionManager.has_wisp(_character_id, wisp_id)
		var is_eq: bool = (wisp_id == equipped_id)
		var btn_text: String = tr("ui_shop_equipped_01") if is_eq else (
			tr("ui_shop_equip_01") if owned else GameManager.format_line("ui_shop_buy_01", {"cost": wisp.shop_cost})
		)
		var disabled: bool = is_eq or (not owned and gold < wisp.shop_cost)
		_add_item_card(
			wisp.sprite_path,
			tr(wisp.name_line_id),
			tr(wisp.desc_line_id),
			btn_text,
			disabled,
			func() -> void:
				if owned:
					if ProgressionManager.equip_wisp(_character_id, wisp_id):
						AudioManager.play_sfx("pickup")
				else:
					if ProgressionManager.buy_wisp(_character_id, wisp_id):
						AudioManager.play_sfx("shop_buy")
				_refresh_shop()
		)


func _populate_food(gold: int, carried: int) -> void:
	var cost: int = ProgressionManager.EGG_ROLL_SHOP_COST
	var at_cap: bool = carried >= ProgressionManager.MAX_EGG_ROLL_POUCH
	var btn_text: String = GameManager.format_line("ui_shop_eggroll_owned_01", {"n": carried}) if at_cap else GameManager.format_line("ui_shop_buy_01", {"cost": cost})
	_add_item_card(
		"res://art/shared/egg_roll.png",
		"%s · %s" % [tr("ui_shop_eggroll_01"), GameManager.format_line("ui_shop_eggroll_owned_01", {"n": carried})],
		tr("ui_shop_eggroll_desc_01"),
		btn_text,
		at_cap or gold < cost,
		func() -> void:
			if ProgressionManager.buy_egg_roll_potion(_character_id):
				AudioManager.play_sfx("shop_buy")
				_refresh_shop()
	)


func _add_item_card(icon_path: String, title_txt: String, desc_txt: String, action_txt: String, is_disabled: bool, on_press: Callable) -> void:
	var card: PanelContainer = PanelContainer.new()
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.10, 0.11, 0.15, 0.92)
	st.border_color = Color(0.84, 0.62, 0.24, 1.0)
	st.set_border_width_all(3)
	st.set_corner_radius_all(12)
	st.set_content_margin_all(14)
	card.add_theme_stylebox_override(&"panel", st)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override(&"separation", 20)
	card.add_child(hbox)

	var icon: TextureRect = TextureRect.new()
	icon.custom_minimum_size = Vector2(96.0, 68.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(icon_path):
		icon.texture = load(icon_path) as Texture2D
	hbox.add_child(icon)

	var text_col: VBoxContainer = VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(text_col)

	var name_l: Label = Label.new()
	name_l.text = title_txt
	name_l.add_theme_font_size_override(&"font_size", 26)
	name_l.add_theme_color_override(&"font_color", Color(1.0, 0.88, 0.34, 1.0))
	text_col.add_child(name_l)

	var desc_l: Label = Label.new()
	desc_l.text = desc_txt
	desc_l.add_theme_font_size_override(&"font_size", 20)
	desc_l.add_theme_color_override(&"font_color", Color(0.90, 0.92, 0.95, 1.0))
	text_col.add_child(desc_l)

	var act_btn: Button = Button.new()
	act_btn.text = action_txt
	act_btn.disabled = is_disabled
	act_btn.custom_minimum_size = Vector2(210.0, 54.0)
	act_btn.add_theme_font_size_override(&"font_size", 22)
	act_btn.pressed.connect(on_press)
	hbox.add_child(act_btn)
	_item_buttons.append(act_btn)

	items_list.add_child(card)
