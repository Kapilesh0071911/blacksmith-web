class_name Hud
extends CanvasLayer
## Clean in-game HUD drawn by one custom control.

var ctrl: Control
var rhythm: RhythmBar2D
var grind: GrindInspector2D
var st_names: Array[String] = ["SMELT", "HEARTH", "ANVIL", "FILE", "QUENCH", "GRIND", "HANDLE", "DISPLAY"]
var station_idx: int = 0
var coach: String = ""
var coach_t: float = 0.0
var info_line: String = ""
var backend: String = ""
var temp: float = 25.0
var tmin: float = 900.0
var tmax: float = 1250.0
var tcap: float = 1350.0
var shape: float = 0.0
var hrc: float = 0.0
var fuel: float = 100.0
var flux: float = 0.0
var polish: float = 0.0
var power: float = 0.0
var mode_text: String = ""
var steel_text: String = ""
var layers_text: String = ""
var popups: Array = []
var fonts_size: int = 16
var sim_ref: BilletSim3D
var compaction: float = 1.0
var edge_heat: float = 0.0
var crit: float = 727.0
var quenched: bool = false
var tempered: bool = false
var medium: String = "water"
var risk: float = 0.0
var temper_c: float = 200.0
var hrc_now: float = 0.0
var style_text: String = ""
var wood_text: String = ""
var report: Dictionary = {}
var show_report: bool = false
var guide: Dictionary = {}
var seg_prog: PackedFloat32Array = PackedFloat32Array()
var next_seg: int = -1
var strip_on: bool = false
var strip_label: String = ""

func build() -> void:
	layer = 5
	ctrl = Control.new()
	ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctrl.draw.connect(_draw_hud)
	add_child(ctrl)
	rhythm = RhythmBar2D.new(); rhythm.position = Vector2(1214, 250); rhythm.size = Vector2(24, 280); rhythm.visible = false
	ctrl.add_child(rhythm)
	grind = GrindInspector2D.new(); grind.position = Vector2(790, 440); grind.size = Vector2(470, 152); grind.visible = false
	ctrl.add_child(grind)

func say(t: String) -> void:
	coach = t
	coach_t = 0.0

func popup(text: String, col: Color, pos: Vector2 = Vector2(640, 330)) -> void:
	popups.append({"t": text, "c": col, "p": pos, "age": 0.0})

func _process(delta: float) -> void:
	coach_t += delta
	for p: Dictionary in popups:
		p["age"] = float(p["age"]) + delta
	popups = popups.filter(func(p: Dictionary) -> bool: return float(p["age"]) < 1.1)
	ctrl.queue_redraw()

func _panel(r: Rect2, col: Color = Color(0.05, 0.035, 0.03, 0.72)) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(6)
	sb.border_color = Color(0.85, 0.62, 0.3, 0.35)
	sb.set_border_width_all(1)
	sb.shadow_size = 6
	sb.shadow_color = Color(0, 0, 0, 0.35)
	ctrl.draw_style_box(sb, r)

func _t(pos: Vector2, s: String, size: int, col: Color, w: float = -1.0, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var f: Font = ThemeDB.fallback_font
	ctrl.draw_string(f, pos + Vector2(1, 1), s, align, w, size, Color(0, 0, 0, 0.7))
	ctrl.draw_string(f, pos, s, align, w, size, col)

func _bar(r: Rect2, v: float, col: Color, label: String) -> void:
	ctrl.draw_rect(r, Color(0.1, 0.07, 0.05, 0.9), true)
	ctrl.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v, 0.0, 1.0), r.size.y)), col, true)
	ctrl.draw_rect(r, Color(0.8, 0.6, 0.35, 0.4), false, 1.0)
	_t(r.position + Vector2(0, -4), label, 11, Color(0.92, 0.85, 0.74))

func _draw_hud() -> void:
	var st: String = st_names[station_idx].to_lower()
	# station tabs
	var x: float = 18.0
	for i: int in range(8):
		var r: Rect2 = Rect2(x, 14, 88, 30)
		var act: bool = (i == station_idx)
		_panel(r, Color(0.85, 0.45, 0.12, 0.9) if act else Color(0.05, 0.035, 0.03, 0.65))
		_t(Vector2(x + 8, 34), "%d %s" % [i, st_names[i].capitalize()], 12, Color(1, 0.96, 0.86) if act else Color(0.8, 0.72, 0.62))
		x += 93.0
	# right info panel
	var pr: Rect2 = Rect2(1280 - 262, 14, 246, 178)
	_panel(pr)
	_t(Vector2(pr.position.x + 12, 36), steel_text, 14, Color(1.0, 0.84, 0.5))
	_t(Vector2(pr.position.x + 12, 56), layers_text, 11, Color(0.75, 0.72, 0.68), 224.0)
	_bar(Rect2(pr.position.x + 12, 84, 220, 10), shape, Color(0.35, 0.9, 0.55), "Outline match  %d%%" % int(shape * 100.0))
	_bar(Rect2(pr.position.x + 12, 112, 220, 10), compaction, Color(0.75, 0.75, 0.82) if compaction > 0.85 else Color(0.9, 0.55, 0.3), "Metal compaction  %d%%" % int(compaction * 100.0))
	_bar(Rect2(pr.position.x + 12, 140, 105, 10), fuel / 100.0, Color(0.92, 0.38, 0.16), "Fuel")
	_bar(Rect2(pr.position.x + 127, 140, 105, 10), flux, Color(0.5, 0.8, 1.0), "Flux")
	_bar(Rect2(pr.position.x + 12, 168, 105, 10), polish, Color(0.4, 0.95, 0.85), "Polish")
	_bar(Rect2(pr.position.x + 127, 168, 105, 10), edge_heat, Color(1.0, 0.45, 0.2) if edge_heat < 0.8 else Color(1.0, 0.15, 0.1), "Edge heat")
	# thermometer with real smith's colour names
	var tr: Rect2 = Rect2(20, 60, 22, 240)
	_panel(Rect2(10, 54, 112, 280), Color(0.05, 0.035, 0.03, 0.6))
	ctrl.draw_rect(tr, Color(0.1, 0.07, 0.06), true)
	var yv: Callable = func(v: float) -> float: return tr.end.y - clampf(v / tcap, 0.0, 1.0) * tr.size.y
	ctrl.draw_rect(Rect2(tr.position.x, yv.call(tmax), tr.size.x, yv.call(tmin) - yv.call(tmax)), Color(0.3, 0.9, 0.45, 0.35), true)
	var fh: float = tr.end.y - yv.call(temp)
	var hot: Color = Color(1.0, 0.35 + 0.5 * clampf(temp / 1300.0, 0, 1), 0.1 + 0.4 * clampf((temp - 1000.0) / 300.0, 0, 1))
	ctrl.draw_rect(Rect2(tr.position.x + 5, yv.call(temp), tr.size.x - 10, fh), hot, true)
	ctrl.draw_rect(tr, Color(0.9, 0.7, 0.45, 0.6), false, 1.0)
	var marks: Array = [[700.0, "dull red"], [800.0, "cherry"], [900.0, "orange"], [1050.0, "yellow"], [1200.0, "pale yellow"], [1300.0, "white: burns!"]]
	for m: Array in marks:
		var my: float = yv.call(float(m[0]))
		ctrl.draw_line(Vector2(tr.end.x, my), Vector2(tr.end.x + 6, my), Color(0.9, 0.8, 0.6, 0.7), 1.0)
		_t(Vector2(tr.end.x + 9, my + 4), str(m[1]), 10, Color(0.85, 0.78, 0.66))
	var cy: float = yv.call(crit)
	ctrl.draw_line(Vector2(tr.position.x - 4, cy), Vector2(tr.end.x + 6, cy), Color(0.5, 0.8, 1.0, 0.9), 2.0)
	_t(Vector2(tr.end.x + 9, cy + 4), "critical", 10, Color(0.55, 0.85, 1.0))
	_t(Vector2(14, 326), "%d°C" % int(temp), 12, Color(1, 0.9, 0.7))
	if st == "anvil":
		_t(Vector2(130, 62), mode_text, 13, Color(0.55, 0.92, 1.0))
		_bar(Rect2(130, 90, 170, 8), power, Color(1.0, 0.82, 0.25), "Swing force")
	# station specific cards
	if st == "quench":
		var qr: Rect2 = Rect2(1280 - 262, 204, 246, 108)
		_panel(qr)
		_t(Vector2(qr.position.x + 12, 226), "Quench in: %s  [O]" % medium.to_upper(), 13, Color(0.6, 0.9, 1.0))
		_t(Vector2(qr.position.x + 12, 246), "Crack risk now: %d%%" % int(risk * 100.0), 13, Color(1.0, 0.6, 0.45) if risk > 0.2 else Color(0.6, 0.95, 0.6))
		_t(Vector2(qr.position.x + 12, 266), "Hardness: %.0f HRC%s" % [hrc_now, ("  (tempered)" if tempered else ("  (brittle!)" if quenched else ""))], 12, Color(0.95, 0.9, 0.8))
		_t(Vector2(qr.position.x + 12, 288), "Temper heat: %d°C  [ ] [E]" % int(temper_c), 12, Color(1.0, 0.8, 0.5))
	elif st == "handle":
		var hr: Rect2 = Rect2(1280 - 330, 204, 314, 64)
		_panel(hr)
		_t(Vector2(hr.position.x + 12, 226), style_text, 11, Color(1.0, 0.9, 0.7), 292.0)
		_t(Vector2(hr.position.x + 12, 248), wood_text + "   [H][G][P][M]", 11, Color(0.8, 0.8, 0.9), 292.0)
	# step guide panel
	if not guide.is_empty() and not show_report:
		_draw_guide(st)
	if strip_on and not show_report:
		_draw_strip()
	# coach bubble
	if coach != "" and not show_report:
		var w: float = 780.0
		var lines: int = 1 + int(float(coach.length()) * 7.4 / (w - 90.0))
		var h: float = 30.0 + lines * 19.0
		var br: Rect2 = Rect2((1280.0 - w) * 0.5, 720.0 - h - 54.0, w, h)
		_panel(br, Color(0.06, 0.04, 0.03, 0.8))
		ctrl.draw_circle(Vector2(br.position.x + 26, br.position.y + h * 0.5), 15, Color(0.85, 0.45, 0.12))
		_t(Vector2(br.position.x + 20, br.position.y + h * 0.5 + 5), "ML", 12, Color(1, 0.95, 0.85))
		ctrl.draw_multiline_string(ThemeDB.fallback_font, Vector2(br.position.x + 54, br.position.y + 24), coach, HORIZONTAL_ALIGNMENT_LEFT, w - 70.0, 15, -1, Color(0.97, 0.93, 0.85))
	_t(Vector2(1280 - 262, 204 + (112 if st == "quench" else 0)), backend, 11, Color(0.6, 0.85, 1.0))
	_t(Vector2(18, 708), "[0-7] Stations  [SPACE] Bellows  [LMB] Hammer/Pour/File/Grind  [Wheel] Hammer mode  [A/D] Feed  [RMB] Flip  [R] Fold  [F] Flux  [N] Normalize  [O] Oil  [Q] Quench  [E] Temper  [C] Cool  [T] Cut test  [M] Material  [B] Blade  [Backspace] New", 10, Color(0.8, 0.74, 0.65, 0.8))
	if show_report and not report.is_empty():
		_draw_report()
	for p: Dictionary in popups:
		var a: float = float(p["age"])
		var c: Color = p["c"]
		c.a = clampf(1.0 - a / 1.1, 0.0, 1.0)
		var pos: Vector2 = p["p"] + Vector2(0, -a * 70.0)
		_t(pos, str(p["t"]), 34 if a < 0.2 else 28, c, 300.0, HORIZONTAL_ALIGNMENT_CENTER)

func _rank_for(total: float) -> String:
	if total >= 90.0:
		return "LEGENDARY"
	if total >= 78.0:
		return "MASTERWORK"
	if total >= 62.0:
		return "FINE"
	if total >= 45.0:
		return "JOURNEYMAN"
	if total >= 25.0:
		return "APPRENTICE"
	return "SCRAP"

func _draw_report() -> void:
	var r: Rect2 = Rect2(18, 60, 380, 560)
	_panel(r, Color(0.05, 0.035, 0.03, 0.97))
	var total: float = float(report["total"])
	_t(Vector2(r.position.x + 18, r.position.y + 34), _rank_for(total), 26, Color(1.0, 0.82, 0.4))
	_t(Vector2(r.position.x + 18, r.position.y + 58), "Quality %d / 100" % int(total), 14, Color(0.95, 0.9, 0.8))
	_t(Vector2(r.position.x + 230, r.position.y + 34), "Worth %d gold" % int(report.get("value", 0)), 15, Color(1.0, 0.85, 0.35))
	var rows: Array = [["Outline", "shape"], ["Hardness", "hardness"], ["Integrity", "integrity"], ["Grain", "grain"], ["Finish", "finish"], ["Handle", "handle"]]
	var y: float = r.position.y + 90
	for row: Array in rows:
		var v: float = float(report[str(row[1])])
		_bar(Rect2(r.position.x + 18, y + 12, 340, 9), v / 100.0, Color(0.4, 0.9, 0.55) if v >= 70.0 else (Color(0.95, 0.75, 0.3) if v >= 45.0 else Color(0.9, 0.4, 0.3)), "%s  %d" % [row[0], int(v)])
		y += 36.0
	y += 6.0
	for pr: String in report["praise"]:
		ctrl.draw_multiline_string(ThemeDB.fallback_font, Vector2(r.position.x + 18, y), "+ " + pr, HORIZONTAL_ALIGNMENT_LEFT, 345.0, 12, -1, Color(0.55, 0.95, 0.6))
		y += 18.0 * (1.0 + float(int(float(pr.length()) * 6.4 / 345.0)))
	for fl: String in report["flaws"]:
		ctrl.draw_multiline_string(ThemeDB.fallback_font, Vector2(r.position.x + 18, y), "- " + fl, HORIZONTAL_ALIGNMENT_LEFT, 345.0, 12, -1, Color(1.0, 0.62, 0.5))
		y += 18.0 * (1.0 + float(int(float(fl.length()) * 6.4 / 345.0)))

func _wrap_lines(text: String, width: float, size: int) -> int:
	var per: int = maxi(8, int(width / (float(size) * 0.52)))
	var words: PackedStringArray = text.split(" ")
	var lines: int = 1
	var cur: int = 0
	for w: String in words:
		if cur + w.length() + 1 > per and cur > 0:
			lines += 1
			cur = 0
		cur += w.length() + 1
	return lines

func _draw_guide(_st: String) -> void:
	var x0: float = 14.0
	var y0: float = 346.0
	var w: float = 262.0
	var steps: Array = guide["steps"]
	var h: float = 50.0
	for stp: Array in steps:
		h += 16.0 * _wrap_lines(str(stp[1]), w - 44.0, 12) + 6.0
	h += 20.0 + 16.0 * _wrap_lines(str(guide["next"]), w - 24.0, 12)
	var r: Rect2 = Rect2(x0, y0, w, h)
	_panel(r, Color(0.05, 0.035, 0.03, 0.82))
	_t(Vector2(x0 + 12, y0 + 22), str(guide["title"]), 12, Color(1.0, 0.82, 0.45))
	var y: float = y0 + 42.0
	for stp: Array in steps:
		var state: int = int(stp[0])
		var col: Color = Color(0.9, 0.86, 0.78)
		var ic: Color = Color(0.5, 0.5, 0.5)
		if state == 1:
			col = Color(0.6, 0.95, 0.65); ic = Color(0.35, 0.9, 0.5)
		elif state == 2:
			col = Color(1.0, 0.62, 0.45); ic = Color(1.0, 0.35, 0.25)
		elif state == 3:
			col = Color(0.72, 0.78, 0.86); ic = Color(0.5, 0.65, 0.85)
		var c: Vector2 = Vector2(x0 + 18, y + 4)
		if state == 1:
			ctrl.draw_circle(c, 6.0, ic)
			ctrl.draw_line(c + Vector2(-3, 0), c + Vector2(-1, 3), Color(0.05, 0.1, 0.05), 2.0)
			ctrl.draw_line(c + Vector2(-1, 3), c + Vector2(3.5, -3), Color(0.05, 0.1, 0.05), 2.0)
		elif state == 2:
			ctrl.draw_circle(c, 6.0, ic)
			_t(c + Vector2(-2.5, 4.5), "!", 11, Color(1, 1, 1))
		elif state == 3:
			ctrl.draw_circle(c, 3.0, ic)
		else:
			ctrl.draw_arc(c, 5.5, 0.0, TAU, 16, ic, 1.5)
		var txt: String = str(stp[1])
		var n: int = _wrap_lines(txt, w - 44.0, 12)
		ctrl.draw_multiline_string(ThemeDB.fallback_font, Vector2(x0 + 32, y + 9), txt, HORIZONTAL_ALIGNMENT_LEFT, w - 44.0, 12, -1, col)
		y += 16.0 * n + 6.0
	var nr: Rect2 = Rect2(x0 + 8, y + 2, w - 16, 16.0 * _wrap_lines(str(guide["next"]), w - 24.0, 12) + 12.0)
	ctrl.draw_rect(nr, Color(0.85, 0.5, 0.15, 0.25), true)
	ctrl.draw_rect(nr, Color(1.0, 0.7, 0.3, 0.6), false, 1.0)
	ctrl.draw_multiline_string(ThemeDB.fallback_font, Vector2(nr.position.x + 8, nr.position.y + 17), str(guide["next"]), HORIZONTAL_ALIGNMENT_LEFT, w - 28.0, 12, -1, Color(1.0, 0.9, 0.65))

func _draw_strip() -> void:
	var n: int = seg_prog.size()
	if n == 0:
		return
	var r: Rect2 = Rect2(330, 606, 620, 16)
	_t(Vector2(r.position.x, r.position.y - 6), strip_label, 11, Color(0.95, 0.88, 0.7))
	ctrl.draw_rect(Rect2(r.position - Vector2(3, 3), r.size + Vector2(6, 6)), Color(0.05, 0.035, 0.03, 0.8), true)
	var cw: float = r.size.x / float(n)
	for i: int in range(n):
		var v: float = clampf(seg_prog[i], 0.0, 1.0)
		var col: Color = Color(0.22, 0.16, 0.12).lerp(Color(0.95, 0.55, 0.15), clampf(v * 2.0, 0.0, 1.0))
		if v > 0.5:
			col = Color(0.95, 0.55, 0.15).lerp(Color(0.3, 0.9, 0.5), (v - 0.5) * 2.0)
		ctrl.draw_rect(Rect2(r.position.x + cw * float(i), r.position.y, cw - 0.5, r.size.y), col, true)
	ctrl.draw_rect(r, Color(0.9, 0.7, 0.4, 0.6), false, 1.0)
	if next_seg >= 0:
		var mx: float = r.position.x + cw * (float(next_seg) + 0.5)
		ctrl.draw_colored_polygon(PackedVector2Array([Vector2(mx - 7, r.position.y - 10), Vector2(mx + 7, r.position.y - 10), Vector2(mx, r.position.y - 1)]), Color(1.0, 0.85, 0.25))
	_t(Vector2(r.position.x - 28, r.position.y + 12), "tang", 9, Color(0.8, 0.75, 0.65))
	_t(Vector2(r.end.x + 6, r.position.y + 12), "tip", 9, Color(0.8, 0.75, 0.65))
