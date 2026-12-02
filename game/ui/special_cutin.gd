class_name SpecialCutinBanner
extends Control
## Comic diagonal speed-line special cut-in banner (0.65s) with grit portrait and paj ntaub trim.

const DISPLAY_SEC: float = 0.65
const PAJ_RED: Color = Color(0.788, 0.231, 0.231, 1.0)
const PAJ_TEAL: Color = Color(0.18, 0.545, 0.518, 1.0)
const INK: Color = Color(0.118, 0.098, 0.094, 1.0)

var _timer: float = 0.0
var _accent_color: Color = Color(0.96, 0.72, 0.0, 1.0)

@onready var portrait_rect: TextureRect = $Band/HBox/Portrait
@onready var callout_label: Label = $Band/HBox/CalloutLabel


func _ready() -> void:
	visible = false


func show_cutin(character_id: String, line_id: String) -> void:
	var res: CharacterStatsResource = ProgressionManager.get_character_resource(character_id)
	_accent_color = res.primary_color
	var p_path: String = res.get_portrait_path("grit")
	if ResourceLoader.exists(p_path):
		portrait_rect.texture = load(p_path) as Texture2D
	callout_label.text = tr(line_id)
	_timer = DISPLAY_SEC
	visible = true
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_timer -= delta
	if _timer <= 0.0:
		visible = false
	else:
		queue_redraw()


func _draw() -> void:
	if not visible:
		return
	var w: float = size.x
	var cy: float = size.y * 0.5
	var half_h: float = 78.0
	var slant: float = 42.0
	# Main diagonal comic strip + charcoal ink border
	var strip: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, cy - half_h + slant),
		Vector2(w, cy - half_h - slant),
		Vector2(w, cy + half_h - slant),
		Vector2(0.0, cy + half_h + slant),
	])
	draw_colored_polygon(strip, INK)
	var inner: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, cy - half_h + slant + 8.0),
		Vector2(w, cy - half_h - slant + 8.0),
		Vector2(w, cy + half_h - slant - 8.0),
		Vector2(0.0, cy + half_h + slant - 8.0),
	])
	draw_colored_polygon(inner, Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.94))

	# Speed lines
	for i: int in range(6):
		var y_off: float = -50.0 + float(i) * 20.0
		draw_line(
			Vector2(0.0, cy + y_off + slant),
			Vector2(w, cy + y_off - slant),
			Color(1.0, 0.96, 0.84, 0.25),
			3.0
		)

	# Subtle paj ntaub geometric border accents along top and bottom trim
	var x: float = 24.0
	while x < w - 24.0:
		var frac: float = x / maxf(1.0, w)
		var top_y: float = (cy - half_h + slant) * (1.0 - frac) + (cy - half_h - slant) * frac + 4.0
		var bot_y: float = (cy + half_h + slant) * (1.0 - frac) + (cy + half_h - slant) * frac - 4.0
		var col: Color = PAJ_RED if (int(x / 36.0) % 2 == 0) else PAJ_TEAL
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, top_y - 5.0), Vector2(x + 8.0, top_y), Vector2(x, top_y + 5.0), Vector2(x - 8.0, top_y)
		]), col)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x, bot_y - 5.0), Vector2(x + 8.0, bot_y), Vector2(x, bot_y + 5.0), Vector2(x - 8.0, bot_y)
		]), col)
		x += 36.0
