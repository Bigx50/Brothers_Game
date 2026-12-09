class_name TitleScreen
extends Control
## Arcade title screen showcasing all four brothers and routing into Brother Select.

var _blink_time: float = 0.0
var _starting: bool = false

@onready var title_label: Label = $Center/VBox/TitleLabel
@onready var subtitle_label: Label = $Center/VBox/SubtitleLabel
@onready var tribute_label: Label = $Center/VBox/TributeLabel
@onready var press_label: Label = $Center/VBox/PressLabel
@onready var portrait_row: HBoxContainer = $Center/VBox/PortraitRow


func _ready() -> void:
	GameManager.ensure_translations_loaded()
	AudioManager.play_bgm("title_shop")
	title_label.text = tr("ui_title_01")
	subtitle_label.text = tr("ui_title_sub_01")
	tribute_label.text = tr("ui_title_tribute_01")
	press_label.text = tr("ui_title_press_01")
	_populate_portraits()


func _populate_portraits() -> void:
	var roster: Array[String] = ProgressionManager.CHARACTER_ORDER
	for i: int in range(roster.size()):
		var char_id: String = roster[i]
		var res: CharacterStatsResource = ProgressionManager.get_character_resource(char_id)
		var card: PanelContainer = PanelContainer.new()
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0.11, 0.13, 0.18, 0.92)
		style.border_color = res.primary_color
		style.set_border_width_all(4)
		style.set_corner_radius_all(18)
		style.set_content_margin_all(12)
		card.add_theme_stylebox_override("panel", style)

		var vbox: VBoxContainer = VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 8)
		card.add_child(vbox)

		var tex_rect: TextureRect = TextureRect.new()
		tex_rect.custom_minimum_size = Vector2(180.0, 180.0)
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var p_path: String = res.get_portrait_path("neutral")
		if ResourceLoader.exists(p_path):
			tex_rect.texture = load(p_path) as Texture2D
		vbox.add_child(tex_rect)

		var lbl: Label = Label.new()
		lbl.text = tr(res.name_line_id)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 26)
		lbl.add_theme_color_override("font_color", res.primary_color)
		vbox.add_child(lbl)

		portrait_row.add_child(card)


func _process(delta: float) -> void:
	_blink_time += delta
	press_label.modulate.a = 0.45 + 0.55 * absf(sin(_blink_time * 3.0))


func _input(event: InputEvent) -> void:
	if _starting:
		return
	var mouse_clicked: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		mouse_clicked = mb.pressed and (
			mb.button_index == MOUSE_BUTTON_LEFT
			or mb.button_index == MOUSE_BUTTON_RIGHT
			or mb.button_index == MOUSE_BUTTON_MIDDLE
		)
	var triggered: bool = (
		(event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo)
		or (event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed)
		or mouse_clicked
	)
	if triggered:
		_starting = true
		if get_viewport() != null:
			get_viewport().set_input_as_handled()
		GameManager.go_to_brother_select()
