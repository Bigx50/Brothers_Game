class_name BambooHollowBackdrop
extends Node2D
## Stylized cartoon Stage 1 Bamboo Hollow environment across the 4200px belt-scroller lane.

@export var stage_width: float = 4200.0
@export var lane_min_y: float = 600.0
@export var lane_max_y: float = 960.0


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	# Warm golden-green sky
	draw_rect(Rect2(0.0, 0.0, stage_width, 520.0), Color(0.72, 0.89, 0.78, 1.0), true)
	draw_rect(Rect2(0.0, 0.0, stage_width, 240.0), Color(0.56, 0.82, 0.74, 1.0), true)

	# Distant sunlit hills
	var hill_x: float = 0.0
	while hill_x < stage_width:
		draw_circle(Vector2(hill_x + 260.0, 520.0), 340.0, Color(0.32, 0.56, 0.42, 1.0))
		draw_circle(Vector2(hill_x + 620.0, 540.0), 290.0, Color(0.24, 0.48, 0.34, 1.0))
		hill_x += 720.0

	# Dense bamboo grove mid-ground
	var bx: float = 40.0
	var idx: int = 0
	while bx < stage_width:
		var stalk_w: float = 20.0 + float(idx % 3) * 6.0
		var col: Color = Color(0.2, 0.52, 0.24, 1.0) if idx % 2 == 0 else Color(0.27, 0.62, 0.28, 1.0)
		draw_rect(Rect2(bx, 60.0, stalk_w, 540.0), col, true)
		var seg_y: float = 120.0
		while seg_y < 580.0:
			draw_line(Vector2(bx - 2.0, seg_y), Vector2(bx + stalk_w + 2.0, seg_y), Color(0.14, 0.36, 0.16, 1.0), 3.0)
			seg_y += 95.0
		bx += 115.0 + float((idx * 37) % 55)
		idx += 1

	# Upper grass bank above walkable lane
	draw_rect(Rect2(0.0, 520.0, stage_width, lane_min_y - 520.0), Color(0.24, 0.52, 0.22, 1.0), true)
	draw_rect(Rect2(0.0, lane_min_y - 14.0, stage_width, 16.0), Color(0.17, 0.38, 0.16, 1.0), true)

	# Walkable Bamboo Hollow dirt trail (2.5D combat playfield)
	draw_rect(Rect2(0.0, lane_min_y, stage_width, lane_max_y - lane_min_y), Color(0.76, 0.63, 0.42, 1.0), true)
	# Subtle perspective path stripes & stepping stones
	draw_rect(Rect2(0.0, lane_min_y + 110.0, stage_width, 130.0), Color(0.81, 0.69, 0.47, 0.55), true)

	var sx: float = 160.0
	while sx < stage_width:
		# Stone lanterns along top trail edge
		draw_rect(Rect2(sx - 12.0, lane_min_y - 74.0, 24.0, 62.0), Color(0.48, 0.5, 0.46, 1.0), true)
		draw_rect(Rect2(sx - 20.0, lane_min_y - 84.0, 40.0, 12.0), Color(0.36, 0.38, 0.35, 1.0), true)
		draw_rect(Rect2(sx - 6.0, lane_min_y - 62.0, 12.0, 14.0), Color(0.99, 0.82, 0.34, 1.0), true)
		sx += 540.0

	# Lower foreground grass trim below walkable lane
	draw_rect(Rect2(0.0, lane_max_y, stage_width, 1080.0 - lane_max_y), Color(0.16, 0.36, 0.15, 1.0), true)
	draw_line(Vector2(0.0, lane_max_y), Vector2(stage_width, lane_max_y), Color(0.1, 0.24, 0.1, 1.0), 4.0)
