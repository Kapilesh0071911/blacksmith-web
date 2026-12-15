class_name RhythmBar2D
extends Control

var sim: BilletSim3D

func setup(p_sim: BilletSim3D) -> void:
	sim = p_sim

func _process(_delta: float) -> void:
	if visible and sim != null:
		queue_redraw()

func _draw() -> void:
	if sim == null or not visible:
		return
	var track: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(track, Color(0.10, 0.07, 0.05, 0.90), true)
	draw_rect(track, Color(0.75, 0.62, 0.42, 0.85), false, 2.0)
	
	# Dynamic Good & Great bands centered at sim.sweet_spot_center (shifts after every strike!)
	var center_y: float = sim.sweet_spot_center * size.y
	var good_h: float = sim.sweet_spot_width * 2.7 * size.y
	var great_h: float = sim.sweet_spot_width * size.y
	
	var good_y0: float = clampf(center_y - good_h * 0.5, 2.0, size.y - 2.0)
	var good_y1: float = clampf(center_y + good_h * 0.5, 2.0, size.y - 2.0)
	draw_rect(Rect2(2.0, good_y0, size.x - 4.0, maxf(2.0, good_y1 - good_y0)), Color(0.90, 0.64, 0.18, 0.72), true)
	
	var great_y0: float = clampf(center_y - great_h * 0.5, 2.0, size.y - 2.0)
	var great_y1: float = clampf(center_y + great_h * 0.5, 2.0, size.y - 2.0)
	draw_rect(Rect2(2.0, great_y0, size.x - 4.0, maxf(2.0, great_y1 - great_y0)), Color(0.28, 0.95, 0.62, 0.95), true)
	
	# Oscillating needle
	var ny: float = sim.rhythm_cursor * size.y
	draw_line(Vector2(-8.0, ny), Vector2(size.x + 8.0, ny), Color(1.0, 0.98, 0.92), 3.5)
	
	draw_string(ThemeDB.fallback_font, Vector2(-14.0, -10.0), "RHYTHM", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.86, 0.45))
	var grade_col: Color = Color(0.35, 0.98, 0.65) if sim.last_hit_grade == "GREAT" else (Color(1.0, 0.82, 0.30) if sim.last_hit_grade == "GOOD" else Color(0.85, 0.82, 0.78))
	draw_string(ThemeDB.fallback_font, Vector2(-12.0, size.y + 18.0), sim.last_hit_grade, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, grade_col)
	if sim.flow_combo >= 2:
		draw_string(ThemeDB.fallback_font, Vector2(-14.0, size.y + 36.0), "Flow x%d" % sim.flow_combo, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.45, 0.98, 0.70))
