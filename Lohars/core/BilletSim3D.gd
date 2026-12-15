class_name BilletSim3D
extends Resource

const N: int = 48

@export var steel_key: String = "steel"
@export var blueprint_key: String = "knife"
@export var steel_name: String = "Carbon Steel"
@export var ore_name: String = "Magnetite + Charcoal Dust"
@export var base_carbon: float = 0.75
@export var impurity: float = 0.02
@export var hardenability: float = 0.50
@export var melt_temp_c: float = 1320.0
@export var forge_min_c: float = 800.0
@export var forge_max_c: float = 1200.0
@export var base_toughness: float = 65.0

var thickness: PackedFloat32Array = PackedFloat32Array()
var edge_thickness: PackedFloat32Array = PackedFloat32Array()
var width_left: PackedFloat32Array = PackedFloat32Array()
var width_right: PackedFloat32Array = PackedFloat32Array()
var polish_level: PackedFloat32Array = PackedFloat32Array()
var area_init: PackedFloat32Array = PackedFloat32Array()
var segment_cracks: PackedFloat32Array = PackedFloat32Array()
var seg_len_init: float = 2.6

var crucible_temp: float = 420.0
var ingot_poured_ratio: float = 0.0
var ingot_cast_complete: bool = false

var temp_surface: float = 25.0
var temp_core: float = 25.0
var furnace_temp: float = 520.0
var airflow: float = 0.25
var fuel: float = 100.0

var station: String = "smelt"
var flux_timer: float = 0.0
var flipped: bool = false
var side_bias: float = 0.0

var carbon: float = 0.75
var grain_size: float = 70.0
var burn_damage: float = 0.0
var layers: int = 1
var warp_mm: float = 0.0
var hrc_hardness: float = 20.0
var quenched: bool = false
var ruined: bool = false
var ruin_reason: String = ""

var rhythm_cursor: float = 0.5
var rhythm_dir: float = 1.0
var sweet_spot_center: float = 0.50
var sweet_spot_width: float = 0.24
var rhythm_speed: float = 1.15
var flow_combo: int = 0
var best_flow: int = 0
var last_hit_grade: String = "READY"
var last_deform_mm: float = 0.0
var blade_tier: int = 0
var total_hits: int = 0
var cold_hits: int = 0

var compact: PackedFloat32Array = PackedFloat32Array()
var tempered: bool = false
var temper_c: float = 0.0
var quench_medium: String = "water"
var normalized_count: int = 0
var grind_heat: float = 0.0
var overheated: bool = false
var filed_ok: bool = false
var file_overcut: float = 0.0
var quench_risk_last: float = 0.0
var grip_idx: int = 0
var guard_idx_style: int = 0
var pommel_idx: int = 0
const SPREAD_LENGTH: float = 0.30

var prog_t: PackedFloat32Array = PackedFloat32Array()
var prog_w: PackedFloat32Array = PackedFloat32Array()
var edge_cut: PackedFloat32Array = PackedFloat32Array()
var overfile: PackedFloat32Array = PackedFloat32Array()
var bar_len: float = 120.0
var bar_w: float = 22.0
var bar_t: float = 10.0
var cur_len: float = 120.0

var wood_key: String = "rosewood"
var guard_key: String = "brass"
var handle_step: int = 0
var handle_shape_ratio: float = 0.0

signal strike_resolved(result: Dictionary)
signal catastrophic_failure(reason: String)

func configure(p_steel_key: String, p_blueprint_key: String = "knife") -> void:
	steel_key = p_steel_key
	blueprint_key = p_blueprint_key
	var s: Dictionary = SteelPresets.STEELS.get(steel_key, SteelPresets.STEELS["steel"])
	var b: Dictionary = SteelPresets.BLUEPRINTS.get(blueprint_key, SteelPresets.BLUEPRINTS["knife"])
	steel_name = str(s["name"])
	ore_name = str(s["ore_name"])
	base_carbon = float(s["carbon"])
	impurity = float(s["impurity"])
	hardenability = float(s["hardenability"])
	melt_temp_c = float(s["melt_c"])
	forge_min_c = float(s["fmin"])
	forge_max_c = float(s["fmax"])
	base_toughness = float(s["tough"])

	var tgt_len: float = float(b["length"])
	var init_len: float = tgt_len * 0.58
	var init_w: float = float(b["max_w"]) * 0.62
	initialize(init_len, init_w, 10.0)

func initialize(length_mm: float = 130.0, width_mm: float = 30.0, thick_mm: float = 11.0) -> void:
	carbon = base_carbon
	grain_size = 70.0
	burn_damage = 0.0
	layers = 1
	warp_mm = 0.0
	hrc_hardness = 20.0
	quenched = false
	ruined = false
	ruin_reason = ""
	crucible_temp = 420.0
	ingot_poured_ratio = 0.0
	ingot_cast_complete = false
	temp_surface = 950.0
	temp_core = 920.0
	furnace_temp = 560.0
	airflow = 0.28
	fuel = 100.0
	station = "smelt"
	flux_timer = 0.0
	flipped = false
	side_bias = 0.0

	rhythm_cursor = 0.1
	rhythm_dir = 1.0
	sweet_spot_center = 0.50
	sweet_spot_width = 0.24
	rhythm_speed = 1.05
	flow_combo = 0
	best_flow = 0
	last_hit_grade = "READY"
	last_deform_mm = 0.0
	blade_tier = 0
	total_hits = 0
	cold_hits = 0
	tempered = false
	temper_c = 0.0
	normalized_count = 0
	grind_heat = 0.0
	overheated = false
	filed_ok = false
	file_overcut = 0.0
	handle_step = 0
	handle_shape_ratio = 0.0

	seg_len_init = length_mm / float(N)
	thickness.resize(N)
	edge_thickness.resize(N)
	width_left.resize(N)
	width_right.resize(N)
	polish_level.resize(N)
	area_init.resize(N)
	segment_cracks.resize(N)
	compact.resize(N)

	for i: int in range(N):
		thickness[i] = thick_mm
		edge_thickness[i] = thick_mm * 0.95
		width_left[i] = width_mm * 0.5
		width_right[i] = width_mm * 0.5
		polish_level[i] = 0.0
		area_init[i] = thick_mm * width_mm
		segment_cracks[i] = 0.0
		compact[i] = 1.0

	bar_len = length_mm
	bar_w = width_mm
	bar_t = thick_mm
	cur_len = length_mm

	prog_t.resize(N)
	prog_w.resize(N)
	edge_cut.resize(N)
	overfile.resize(N)

	for i: int in range(N):
		prog_t[i] = 0.0
		prog_w[i] = 0.0
		edge_cut[i] = 0.0
		overfile[i] = 0.0

	refresh_geometry()

func pump_bellows() -> void:
	if fuel <= 0.0:
		fuel = 45.0
	airflow = minf(1.0, airflow + 0.34)
	fuel = maxf(0.0, fuel - 1.0)

func flip_billet() -> void:
	flipped = not flipped
	var tmp: PackedFloat32Array = width_left.duplicate()
	width_left = width_right.duplicate()
	width_right = tmp

func get_effective_temp() -> float:
	return 0.65 * temp_core + 0.35 * temp_surface

func get_critical_ac_temp() -> float:
	return maxf(727.0, 910.0 - 203.0 * sqrt(carbon))

func get_segment_lengths() -> PackedFloat32Array:
	var lens: PackedFloat32Array = PackedFloat32Array()
	lens.resize(N)
	var l: float = cur_len / float(N)
	for i: int in range(N):
		lens[i] = l
	return lens

func _blueprint() -> Dictionary:
	return SteelPresets.BLUEPRINTS.get(blueprint_key, SteelPresets.BLUEPRINTS["knife"])

func target_length() -> float:
	return float(_blueprint()["length"])

func target_thickness_at(s: float) -> float:
	var b: Dictionary = _blueprint()
	var tang_f: float = float(b["tang_frac"])
	if s < tang_f:
		return float(b.get("t_tang", 6.0))
	var t: float = clampf((s - tang_f) / maxf(0.05, 1.0 - tang_f), 0.0, 1.0)
	return lerpf(float(b.get("t_base", 5.5)), float(b.get("t_tip", 3.0)), pow(t, 1.3))

func refresh_geometry() -> void:
	var tgt: float = target_length()
	var mean_t: float = 0.0
	for i: int in range(N):
		mean_t += prog_t[i]
	mean_t /= float(N)
	cur_len = lerpf(bar_len, tgt, clampf(mean_t, 0.0, 1.0))

	for i: int in range(N):
		var s: float = (float(i) + 0.5) / float(N)
		var pt: float = clampf(prog_t[i], 0.0, 1.0)
		var pw: float = clampf(prog_w[i], 0.0, 1.0)
		var base_t: float = lerpf(bar_t, target_thickness_at(s), pt)
		thickness[i] = base_t * (1.0 + 0.62 * (1.0 - compact[i]))
		edge_thickness[i] = maxf(0.25, thickness[i] * 0.92 - edge_cut[i])
		var half: float = lerpf(bar_w * 0.5, target_half_width_at(s), pw)
		half = maxf(2.0, half - overfile[i])
		width_left[i] = half
		width_right[i] = half

func get_forge_progress() -> float:
	var sum: float = 0.0
	for i: int in range(N):
		sum += minf(1.0, prog_t[i]) * 0.5 + minf(1.0, prog_w[i]) * 0.5
	return sum / float(N)

func next_hit_segment() -> int:
	for i: int in range(N):
		if minf(prog_t[i], prog_w[i]) < 0.93 or compact[i] < 0.9:
			return i
	return -1

func get_total_length() -> float:
	var total: float = 0.0
	for l: float in get_segment_lengths():
		total += l
	return total

func get_average_polish() -> float:
	var sum: float = 0.0
	for p: float in polish_level:
		sum += p
	return sum / float(N)

func get_average_edge_mm() -> float:
	var sum: float = 0.0
	for e: float in edge_thickness:
		sum += e
	return sum / float(N)

func target_half_width_at(s: float) -> float:
	var b: Dictionary = SteelPresets.BLUEPRINTS.get(blueprint_key, SteelPresets.BLUEPRINTS["knife"])
	var max_w: float = float(b["max_w"])
	var tang_f: float = float(b["tang_frac"])
	var tap_s: float = float(b["tap_start"])
	var tap_p: float = float(b["tap_pow"])

	if s < tang_f:
		return max_w * 0.20

	var t: float = clampf((s - tap_s) / maxf(0.05, 1.0 - tap_s), 0.0, 1.0)
	return max_w * 0.5 * (1.0 - 0.92 * pow(t, tap_p))

func get_shape_accuracy_pct() -> float:
	var tgt_len: float = target_length()
	var max_w: float = float(_blueprint()["max_w"])
	var width_err: float = 0.0
	var thick_err: float = 0.0

	for i: int in range(N):
		var s: float = (float(i) + 0.5) / float(N)
		var cur_half_w: float = (width_left[i] + width_right[i]) * 0.5
		width_err += absf(cur_half_w - target_half_width_at(s)) / (max_w * 0.5)
		var tt: float = target_thickness_at(s)
		thick_err += absf(thickness[i] - tt) / maxf(1.0, tt)

	width_err /= float(N)
	thick_err /= float(N)
	var len_err: float = absf(cur_len - tgt_len) / maxf(1.0, tgt_len)
	return clampf(100.0 - width_err * 150.0 - thick_err * 40.0 - len_err * 90.0, 0.0, 100.0)

func step_physics(dt: float) -> void:
	if ruined:
		return

	rhythm_cursor += rhythm_dir * rhythm_speed * dt
	if rhythm_cursor >= 1.0:
		rhythm_cursor = 1.0
		rhythm_dir = -1.0
	elif rhythm_cursor <= 0.0:
		rhythm_cursor = 0.0
		rhythm_dir = 1.0

	grind_heat = maxf(0.0, grind_heat - 0.10 * dt)
	airflow = lerpf(airflow, 0.18, minf(1.0, 1.35 * dt))
	var target_furnace: float = (350.0 + 1120.0 * pow(airflow, 0.85)) if fuel > 0.0 else 140.0
	furnace_temp = lerpf(furnace_temp, target_furnace, 0.85 * dt)
	fuel = maxf(0.0, fuel - (0.05 + 0.45 * airflow) * dt)

	if station == "smelt":
		crucible_temp = lerpf(crucible_temp, furnace_temp, 0.26 * dt)

	if flux_timer > 0.0:
		flux_timer = maxf(0.0, flux_timer - dt)

	var avg_thick: float = 0.0
	for t: float in thickness:
		avg_thick += t
	avg_thick /= float(N)
	var thin_factor: float = clampf(6.0 / maxf(1.0, avg_thick), 0.7, 2.3)

	if station == "hearth":
		temp_surface = lerpf(temp_surface, furnace_temp, 0.25 * dt)
		temp_core = lerpf(temp_core, temp_surface, 0.13 * dt)
	elif station != "smelt":
		temp_surface = lerpf(temp_surface, 25.0, 0.008 * thin_factor * dt)
		temp_core = lerpf(temp_core, temp_surface, 0.055 * dt)

	if temp_surface > 850.0 and station != "smelt":
		var flux_shield: float = 0.2 if flux_timer > 0.0 else 1.0
		var decarb_rate: float = ((temp_surface - 850.0) / 300.0) * 0.0008 * flux_shield
		carbon = maxf(0.05, carbon - decarb_rate * dt)

	if temp_surface > forge_max_c and station != "smelt":
		burn_damage += ((temp_surface - forge_max_c) / 6.5) * dt
		if burn_damage >= 100.0:
			ruined = true
			ruin_reason = "Overheated past " + str(int(forge_max_c)) + "°C! Steel crumbled."
			catastrophic_failure.emit(ruin_reason)

func _shift_rhythm_bar_after_strike() -> void:
	sweet_spot_center = 0.5 + 0.20 * sin(float(total_hits) * 1.15)
	sweet_spot_width = clampf(0.24 - minf(float(flow_combo), 8.0) * 0.006, 0.16, 0.24)
	rhythm_speed = 1.05

func strike_3d(x_mm: float, z_mm: float, power_01: float, hammer_mode: int) -> void:
	if station != "anvil" or ruined:
		return

	total_hits += 1
	var power: float = clampf(power_01, 0.25, 1.0)
	side_bias += (-power if flipped else power) * 0.25

	var dist: float = absf(rhythm_cursor - sweet_spot_center)
	var half_great: float = sweet_spot_width * 0.5
	var half_good: float = sweet_spot_width * 1.35
	var grade: String = "OFF"

	if dist <= half_great:
		grade = "GREAT"
		flow_combo += 1
		blade_tier += 2
	elif dist <= half_good:
		grade = "GOOD"
		flow_combo += 1
		blade_tier += 1
	else:
		grade = "OFF"
		flow_combo = 0

	best_flow = maxi(best_flow, flow_combo)
	last_hit_grade = grade

	_shift_rhythm_bar_after_strike()

	var rhythm_mult: float = (1.40 if grade == "GREAT" else (1.15 if grade == "GOOD" else 0.78)) * (1.0 + minf(float(flow_combo), 8.0) * 0.03)
	var te: float = get_effective_temp()
	var plasticity: float = clampf(0.65 + 0.35 * (te - forge_min_c) / 150.0, 0.35, 1.0) if te >= forge_min_c else 0.28 * maxf(0.2, te / forge_min_c)

	temp_surface -= 3.2 * power

	var lens: PackedFloat32Array = get_segment_lengths()
	var cursor: float = 0.0
	var j0: int = -1

	for i: int in range(N):
		if x_mm >= cursor and x_mm < cursor + lens[i]:
			j0 = i
			break
		cursor += lens[i]

	if j0 == -1 or z_mm < -width_left[j0] - 12.0 or z_mm > width_right[j0] + 12.0:
		flow_combo = 0
		last_hit_grade = "MISS"
		strike_resolved.emit({"hit": false, "te": te, "power": power, "x_mm": x_mm, "z_mm": z_mm, "grade": "MISS", "combo": 0, "deform": 0.0})
		return

	var seg_centers: PackedFloat32Array = PackedFloat32Array()
	seg_centers.resize(N)
	var acc: float = 0.0

	for i: int in range(N):
		seg_centers[i] = acc + lens[i] * 0.5
		acc += lens[i]

	var deform_accum: float = 0.0
	var hot: bool = te >= forge_min_c

	for j: int in range(maxi(0, j0 - 4), mini(N - 1, j0 + 4) + 1):
		var gauss: float = exp(-pow(seg_centers[j] - x_mm, 2.0) / (2.0 * 70.0))
		if gauss < 0.05:
			continue

		var dp: float = 0.38 * power * plasticity * rhythm_mult * gauss
		if not hot:
			dp *= 0.15

		var before: float = prog_t[j] + prog_w[j]

		if hammer_mode == 2:
			prog_w[j] = minf(1.0, prog_w[j] + dp * 1.5)
			prog_t[j] = minf(1.0, prog_t[j] + dp * 0.25)
		elif hammer_mode == 1:
			edge_cut[j] = minf(thickness[j] * 0.6, edge_cut[j] + dp * 0.9)
			prog_w[j] = minf(1.0, prog_w[j] + dp * 0.3)
		else:
			prog_t[j] = minf(1.0, prog_t[j] + dp)
			prog_w[j] = minf(1.0, prog_w[j] + dp * 0.6)

		deform_accum += ((prog_t[j] + prog_w[j]) - before) * 8.0 * gauss

		if hot:
			compact[j] = minf(1.0, compact[j] + 0.32 * power * plasticity * gauss * (1.3 if grade == "GREAT" else 1.0) * (0.55 if hammer_mode != 0 else 1.0))
		else:
			segment_cracks[j] = minf(1.0, segment_cracks[j] + 0.10 * gauss)

		if flux_timer > 0.0 and te > 1050.0 and segment_cracks[j] > 0.0 and segment_cracks[j] < 0.65:
			segment_cracks[j] = maxf(0.0, segment_cracks[j] - 0.40 * gauss)

	refresh_geometry()
	last_deform_mm = deform_accum

	if te >= forge_min_c and te < forge_max_c - 60.0:
		grain_size = maxf(15.0, grain_size - 0.35 * rhythm_mult)
	elif te < forge_min_c:
		cold_hits += 1
		segment_cracks[j0] = minf(1.0, segment_cracks[j0] + 0.12)

	strike_resolved.emit({
		"hit": true,
		"te": te,
		"power": power,
		"x_mm": x_mm,
		"z_mm": z_mm,
		"grade": grade,
		"combo": flow_combo,
		"deform": deform_accum
	})

func apply_fold_contraction(weld_ok: bool) -> void:
	for i: int in range(N):
		prog_t[i] = maxf(0.0, prog_t[i] - 0.40)
		prog_w[i] = maxf(0.0, prog_w[i] - 0.12)
		compact[i] = 0.22 if weld_ok else 0.05
		if not weld_ok:
			segment_cracks[i] = minf(1.0, segment_cracks[i] + 0.20)

	layers += 1
	refresh_geometry()

func get_mean_overfile() -> float:
	var t: float = 0.0
	for v: float in overfile:
		t += v
	return t / float(N)

func get_average_compact() -> float:
	var sum: float = 0.0
	for c: float in compact:
		sum += c
	return sum / float(N)

func grind_segment(x_mm: float, dt: float) -> void:
	grind_heat = minf(1.6, grind_heat + 0.24 * dt)
	if grind_heat > 1.0:
		overheated = true
		if quenched:
			hrc_hardness = maxf(20.0, hrc_hardness - 2.5 * dt)

	var lens: PackedFloat32Array = get_segment_lengths()
	var cursor: float = 0.0

	for i: int in range(N):
		var seg_mid: float = cursor + lens[i] * 0.5
		var dist: float = absf(seg_mid - x_mm)
		if dist < 26.0:
			var w: float = 1.0 - (dist / 26.0)
			polish_level[i] = minf(1.0, polish_level[i] + 1.8 * w * dt)
			edge_cut[i] += 0.52 * w * dt
		cursor += lens[i]

	refresh_geometry()

func cool_blade() -> void:
	grind_heat = 0.0

func file_segment(x_mm: float, side: int, dt: float) -> void:
	var lens: PackedFloat32Array = get_segment_lengths()
	var cursor: float = 0.0

	for i: int in range(N):
		var seg_mid: float = cursor + lens[i] * 0.5
		var dist: float = absf(seg_mid - x_mm)
		if dist < 18.0:
			var wgt: float = 1.0 - dist / 18.0
			if prog_w[i] < 0.999:
				prog_w[i] = minf(1.0, prog_w[i] + 1.1 * wgt * dt)
			else:
				overfile[i] = minf(4.0, overfile[i] + 0.6 * wgt * dt)
		cursor += lens[i]

	filed_ok = true
	refresh_geometry()

func normalize() -> String:
	var te: float = get_effective_temp()
	var ac: float = get_critical_ac_temp()

	if te < ac:
		return "Too cold: normalize only works above the critical temperature (about %d°C, when steel loses its magnetism)." % int(ac)

	if te > ac + 170.0:
		grain_size = minf(120.0, grain_size + 6.0)
		return "Too hot: the grain grew coarse. Normalize just above %d°C." % int(ac)

	grain_size = maxf(15.0, grain_size * 0.78)
	normalized_count += 1
	side_bias *= 0.35
	temp_surface = 650.0
	temp_core = 650.0

	return "Normalized (cycle %d): grain refined to %.0f µm and forging stress relieved." % [normalized_count, grain_size]

func quench_risk(medium: String) -> float:
	var water: bool = (medium == "water")
	var r: float = (0.05 + carbon * 0.16) if water else (0.01 + carbon * 0.03)

	if grain_size > 45.0:
		r += (grain_size - 45.0) * 0.003

	r += (1.0 - get_average_compact()) * 0.45
	r += absf(side_bias) * 0.006

	if normalized_count == 0 and water:
		r += 0.04

	var te: float = (temp_surface + temp_core) * 0.5
	if te > get_critical_ac_temp() + 130.0:
		r += 0.05

	if hardenability < 0.2:
		r *= 0.1

	return clampf(r, 0.0, 0.95)

func do_quench(medium: String) -> Dictionary:
	quench_medium = medium
	var tq: float = (temp_surface + temp_core) * 0.5
	var ac: float = get_critical_ac_temp()
	var mt: float = smoothstep(ac - 30.0, ac + 15.0, tq)
	var max_hrc: float = clampf(14.0 + 75.0 * carbon, 20.0, 68.0)

	if medium == "oil":
		max_hrc = 20.0 + (max_hrc - 20.0) * (0.90 + 0.10 * hardenability)

	var risk: float = quench_risk(medium)
	quench_risk_last = risk
	hrc_hardness = 20.0 + (max_hrc - 20.0) * mt
	warp_mm = clampf(absf(side_bias) * (0.14 if medium == "water" else 0.08), 0.0, 7.5)
	temp_surface = 35.0
	temp_core = 35.0
	quenched = true
	tempered = false

	var cracked: bool = (risk >= 0.40) and mt > 0.3
	if cracked:
		var cj: int = N / 2
		segment_cracks[cj] = 1.0
		ruined = true
		ruin_reason = "The blade cracked in the %s quench (crack risk was %d%%, the safe limit is 40%%). Next time: oil, normalizing, and a fully compacted blade." % [medium, int(risk * 100.0)]
		catastrophic_failure.emit(ruin_reason)

	return {"hrc": hrc_hardness, "warp": warp_mm, "risk": risk, "cracked": cracked, "reached": mt}

func do_temper(temp_c: float) -> String:
	if not quenched:
		return "Quench the blade first."

	if tempered:
		return "Already tempered."

	var drop: float = (temp_c - 100.0) * 0.055
	hrc_hardness = maxf(20.0, hrc_hardness - drop)
	tempered = true
	temper_c = temp_c

	return "Tempered at %d°C: hardness now %.1f HRC and the brittleness is gone." % [int(temp_c), hrc_hardness]

func score_report(handle_quality: float = 0.0) -> Dictionary:
	var b: Dictionary = SteelPresets.BLUEPRINTS.get(blueprint_key, SteelPresets.BLUEPRINTS["knife"])
	var flaws: Array[String] = []
	var praise: Array[String] = []
	var shape: float = get_shape_accuracy_pct()
	var lo: float = float(b["hrc_lo"])
	var hi: float = float(b["hrc_hi"])
	var hard: float = 0.0

	if quenched:
		var dist: float = maxf(lo - hrc_hardness, hrc_hardness - hi)
		hard = clampf(100.0 - maxf(0.0, dist) * 7.0, 0.0, 100.0)
		if dist > 3.0:
			flaws.append("Hardness %.0f HRC is far from the ideal %d-%d." % [hrc_hardness, int(lo), int(hi)])
		else:
			praise.append("Hardness %.0f HRC sits in the ideal window." % hrc_hardness)
	else:
		flaws.append("Never heat treated: the blade is soft.")

	var max_crack: float = 0.0
	for c: float in segment_cracks:
		max_crack = maxf(max_crack, c)

	var integ: float = 100.0 - max_crack * 90.0 - (1.0 - get_average_compact()) * 70.0 - burn_damage * 0.6

	if quenched and not tempered:
		integ -= 22.0
		flaws.append("Not tempered: glass-hard and brittle.")

	if get_average_compact() < 0.85:
		flaws.append("Folded metal was not hammered solid (%d%% compact): hidden laminations." % int(get_average_compact() * 100.0))
	elif layers > 1:
		praise.append("%d layers forge-welded and fully compacted." % int(pow(2, layers - 1)))

	if max_crack > 0.3:
		flaws.append("Cracks from cold hammering or a bad weld.")

	if burn_damage > 10.0:
		flaws.append("Steel was overheated (burnt grain).")

	if overheated:
		flaws.append("Edge overheated on the wheel: temper drawn soft.")

	integ = clampf(integ, 0.0, 100.0)
	var grain: float = clampf(100.0 - (grain_size - 15.0) * 1.2, 0.0, 100.0)

	if normalized_count > 0:
		praise.append("Normalized %d times: fine, even grain." % normalized_count)
	elif grain_size > 55.0:
		flaws.append("Coarse grain: normalize before the quench.")

	var carb_loss: float = maxf(0.0, base_carbon - carbon)
	if carb_loss > 0.1:
		flaws.append("Decarburized: lost %.2f%% carbon to the fire (use flux, don't soak long)." % carb_loss)

	grain = clampf(grain - carb_loss * 80.0, 0.0, 100.0)
	var edge_mm: float = get_average_edge_mm()
	var finish: float = clampf(get_average_polish() * 70.0 + clampf((1.3 - edge_mm) / 1.0, 0.0, 1.0) * 30.0, 0.0, 100.0)

	var of_sum: float = 0.0
	for v: float in overfile:
		of_sum += v

	file_overcut = of_sum / float(N)

	if file_overcut > 0.8:
		flaws.append("Over-filed: the outline is thinner than the pattern in places.")

	if shape >= 80.0:
		praise.append("Outline matches the pattern closely (%d%%)." % int(shape))
	elif shape < 55.0:
		flaws.append("Outline is far from the pattern (%d%%)." % int(shape))

	if warp_mm > 2.0:
		flaws.append("Blade warped %.1f mm in the quench." % warp_mm)

	var handle: float = handle_quality
	var total: float = shape * 0.24 + hard * 0.2 + integ * 0.2 + grain * 0.1 + finish * 0.14 + handle * 0.12

	if ruined:
		total = minf(total, 15.0)

	var steel_mult: float = 0.6 if steel_key == "iron" else (1.0 if steel_key == "steel" else 1.25)

	return {
		"total": clampf(total, 0.0, 100.0),
		"shape": shape,
		"hardness": hard,
		"integrity": integ,
		"grain": grain,
		"finish": finish,
		"handle": handle,
		"flaws": flaws,
		"praise": praise,
		"steel_mult": steel_mult,
		"base_value": int(b["base_value"])
	}
