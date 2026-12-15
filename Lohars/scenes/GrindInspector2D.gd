class_name GrindInspector2D
extends Control

var sim: BilletSim3D
var hover_seg_idx: int = 24

func setup(p_sim: BilletSim3D) -> void:
	sim = p_sim

func _process(_delta: float) -> void:
	if visible and sim != null:
		queue_redraw()

func _draw() -> void:
	if sim == null or not visible:
		return
	var panel_rect: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(panel_rect, Color(0.08, 0.06, 0.05, 0.88), true)
	draw_rect(panel_rect, Color(0.85, 0.68, 0.36, 0.75), false, 2.0)
	
	draw_string(ThemeDB.fallback_font, Vector2(14, 24), "2D + 3D EDGE & BEVEL INSPECTOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.84, 0.45))
	draw_string(ThemeDB.fallback_font, Vector2(14, 42), "Hold [LMB] & sweep along blade to grind scale | Hold [RMB] to tilt 3D blade", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.82, 0.80, 0.76))
	
	var strip_x: float = 16.0
	var strip_y: float = 56.0
	var strip_w: float = size.x - 150.0
	var strip_h: float = 46.0
	draw_rect(Rect2(strip_x, strip_y, strip_w, strip_h), Color(0.14, 0.12, 0.11, 1.0), true)
	
	var lens: PackedFloat32Array = sim.get_segment_lengths()
	var total_len: float = maxf(1.0, sim.get_total_length())
	var cur_x: float = strip_x
	for i: int in range(BilletSim3D.N):
		var seg_w: float = (lens[i] / total_len) * strip_w
		var pol: float = sim.polish_level[i]
		var edge_mm: float = sim.edge_thickness[i]
		var sharpness: float = clampf(1.0 - (edge_mm - 0.25) / 2.2, 0.0, 1.0)
		var col: Color = Color(0.22, 0.20, 0.20).lerp(Color(0.95, 0.62, 0.18), pol * 0.5).lerp(Color(0.32, 0.94, 0.82), pol * sharpness)
		var h_frac: float = clampf((sim.width_left[i] + sim.width_right[i]) / 45.0, 0.25, 1.0)
		var bar_h: float = strip_h * h_frac
		draw_rect(Rect2(cur_x, strip_y + (strip_h - bar_h) * 0.5, maxf(1.5, seg_w), bar_h), col, true)
		if i == hover_seg_idx:
			draw_line(Vector2(cur_x + seg_w * 0.5, strip_y - 4.0), Vector2(cur_x + seg_w * 0.5, strip_y + strip_h + 4.0), Color(1.0, 1.0, 1.0), 2.0)
		cur_x += seg_w
		
	draw_string(ThemeDB.fallback_font, Vector2(strip_x, strip_y + strip_h + 16), "Tang", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.75, 0.72, 0.68))
	draw_string(ThemeDB.fallback_font, Vector2(strip_x + strip_w - 24, strip_y + strip_h + 16), "Tip", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.75, 0.72, 0.68))
	
	var idx: int = clampi(hover_seg_idx, 0, BilletSim3D.N - 1)
	var cx: float = size.x - 68.0
	var cy: float = 82.0
	var spine_h: float = clampf(sim.thickness[idx] * 3.2, 6.0, 38.0)
	var edge_h: float = clampf(sim.edge_thickness[idx] * 3.2, 1.5, spine_h)
	var half_w: float = 38.0
	
	var wedge_pts: PackedVector2Array = PackedVector2Array([
		Vector2(cx - half_w, cy - spine_h * 0.5),
		Vector2(cx + half_w, cy - edge_h * 0.5),
		Vector2(cx + half_w, cy + edge_h * 0.5),
		Vector2(cx - half_w, cy + spine_h * 0.5)
	])
	var pol_here: float = sim.polish_level[idx]
	var wedge_col: Color = Color(0.32, 0.34, 0.38).lerp(Color(0.75, 0.88, 0.96), pol_here)
	draw_colored_polygon(wedge_pts, wedge_col)
	wedge_pts.append(wedge_pts[0])
	draw_polyline(wedge_pts, Color(1.0, 0.95, 0.85, 0.85), 1.5)
	draw_string(ThemeDB.fallback_font, Vector2(cx - 46, cy + 34), "Edge: %.2fmm" % sim.edge_thickness[idx], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.65, 0.96, 0.82))
