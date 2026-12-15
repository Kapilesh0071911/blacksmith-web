extends Node3D
## Lohar's Forge 3D - controller. Smelt -> forge -> file -> heat treat -> grind -> handle -> display.

const MPM: float = 0.0021
const ANVIL_Y: float = 0.9
const ST_KEYS: Array[String] = ["smelt", "hearth", "anvil", "shape", "quench", "grind", "handle", "display"]
const STX: Dictionary = {"smelt": -2.65, "hearth": -1.35, "anvil": 0.0, "shape": 1.2, "quench": 2.45, "grind": 3.55, "handle": 4.75, "display": 6.1}
const ANCHOR_X: float = -0.2     # where the tang end sits on the anvil

var cam: Camera3D
var ws: Workshop
var rig: SmithRig
var hud: Hud
var billet_holder: Node3D
var blade_mesh: BladeMesh3D
var hilt: Dictionary = {}
var billet_light: OmniLight3D
var ai_director: IntelSmithDirector
var vignette_mat: ShaderMaterial
var bamboo: MeshInstance3D

var sim: BilletSim3D = BilletSim3D.new()
var steel_keys: Array[String] = ["iron", "steel", "tool"]
var steel_idx: int = 1
var blueprint_keys: Array[String] = ["knife", "dagger", "sword"]
var blueprint_idx: int = 2
var wood_keys: Array[String] = ["rosewood", "ebony", "ivory_ash"]
var wood_idx: int = 0
var guard_keys: Array[String] = ["brass", "steel", "copper"]
var guard_idx: int = 0
var temper_options: Array[float] = [150.0, 200.0, 250.0, 300.0, 400.0]
var temper_idx: int = 1
var quench_oil: bool = false

var charging_hammer: bool = false
var hammer_charge: float = 0.0
var hammer_mode: int = 0
var flip_angle: float = 0.0
var grind_tilt_x: float = 0.35
var grind_tilt_y: float = 0.0
var is_folding: bool = false
var shake_trauma: float = 0.0
var ai_timer: float = 0.0
var elapsed: float = 0.0
var swing_phase: int = 0
var swing_t: float = 0.0
var swing_from: float = 0.0
var hammer_pitch: float = 0.15
var pending: Dictionary = {}
var punch: float = 0.0
var quench_t: float = -1.0
var temper_t: float = -1.0
var rasp_phase: float = 0.0
var hit_xz: Vector3 = Vector3(0, ANVIL_Y, 0)
var cam_pos_t: Vector3 = Vector3.ZERO
var cam_look_t: Vector3 = Vector3.ZERO
var cam_look: Vector3 = Vector3.ZERO
var billet_target_pos: Vector3 = Vector3.ZERO
var billet_target_rot: Vector3 = Vector3.ZERO
var feed_x: float = 0.0
var manual_feed_t: float = 0.0
var base_time_scale: float = 1.0
var sim_station_idx: int = 0
var autoplay: bool = false
var _grind_auto: bool = false
var _pour_auto: bool = false
var _plunged: bool = false
var file_side: int = 1
var file_x_mm: float = 100.0
var file_active: bool = false
var file_hit: Vector3 = Vector3.ZERO
var disp_angle: float = 0.0
var disp_zoom: float = 0.7
var disp_drag: bool = false
var disp_pitch: float = 0.0
var finished: bool = false
var report: Dictionary = {}

func _ready() -> void:
	ws = Workshop.new()
	add_child(ws)
	ws.build()
	cam = Camera3D.new()
	cam.fov = 52.0
	cam.near = 0.03
	cam.far = 40.0
	cam.current = true
	add_child(cam)
	rig = SmithRig.new()
	add_child(rig)
	rig.build(cam)
	_build_billet()
	hud = Hud.new()
	add_child(hud)
	hud.build()
	ai_director = IntelSmithDirector.new()
	add_child(ai_director)
	var amb: Node = load("res://visual/AmbientAudio.gd").new()
	amb.set("forge", self)
	add_child(amb)
	var vg: CanvasLayer = CanvasLayer.new()
	vg.layer = 1
	add_child(vg)
	var cr: ColorRect = ColorRect.new()
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette_mat = Mats.shader_mat("res://shaders/vignette.gdshader", {"strength": 0.55})
	cr.material = vignette_mat
	vg.add_child(cr)
	_build_bamboo()
	_reset_billet()
	cam.global_position = cam_pos_t
	cam_look = cam_look_t
	if OS.get_environment("LOHAR_PROBE") != "":
		var pr: Node = load("res://dev/Probe.gd").new()
		pr.set("game", self)
		add_child(pr)
	if OS.get_environment("LOHAR_AUTOPLAY") != "":
		autoplay = true
		var ap: Node = load("res://dev/AutoPlay.gd").new()
		ap.set("game", self)
		add_child(ap)

func _build_billet() -> void:
	billet_holder = Node3D.new()
	add_child(billet_holder)
	blade_mesh = BladeMesh3D.new()
	blade_mesh.meters_per_mm = MPM
	billet_holder.add_child(blade_mesh)
	billet_light = OmniLight3D.new()
	billet_light.light_color = Color(1.0, 0.5, 0.15)
	billet_light.omni_range = 1.4
	billet_light.light_energy = 0.0
	billet_light.position = Vector3(0, 0.06, 0.05)
	billet_holder.add_child(billet_light)
	billet_holder.add_child(rig.tongs)

func _build_bamboo() -> void:
	bamboo = MeshInstance3D.new()
	var c: CylinderMesh = CylinderMesh.new(); c.top_radius = 0.022; c.bottom_radius = 0.022; c.height = 0.36
	bamboo.mesh = c
	bamboo.material_override = Mats.wood(Color(0.45, 0.5, 0.2), Color(0.62, 0.64, 0.3), Vector3(0, 1, 0), Vector3(1, 0, 0), false, 3.0)
	add_child(bamboo)

func _reset_billet() -> void:
	sim = BilletSim3D.new()
	sim.configure(steel_keys[steel_idx], blueprint_keys[blueprint_idx])
	sim.strike_resolved.connect(_on_strike_resolved)
	sim.catastrophic_failure.connect(_on_catastrophic_failure)
	blade_mesh.setup(sim)
	hud.rhythm.setup(sim)
	hud.grind.setup(sim)
	flip_angle = 0.0
	grind_tilt_x = 0.35
	grind_tilt_y = 0.0
	is_folding = false
	pending = {}
	swing_phase = 0
	quench_t = -1.0
	temper_t = -1.0
	feed_x = 0.0
	finished = false
	report = {}
	hud.report = {}
	quench_oil = false
	ws.set_quench_medium(false)
	bamboo.position = Vector3(3.9, 0.55, 0.45)
	bamboo.rotation = Vector3(0, 0, 0)
	ws.crucible_pivot.rotation = Vector3.ZERO
	billet_holder.scale = Vector3.ONE
	_rebuild_hilt()
	_update_hammer_mode_badge()
	_go_station("smelt")

func _update_hammer_mode_badge() -> void:
	var names: Array[String] = ["Flat face: draws out and flattens", "Peen: thins the edge into a wedge", "Taper: narrows the profile"]
	hud.mode_text = "Hammer: " + names[hammer_mode] + "  [wheel]"

# ------------------------------------------------------------------ handle fittings
func _rebuild_hilt() -> void:
	if not hilt.is_empty():
		(hilt["root"] as Node3D).queue_free()
	var total_len_m: float = sim.get_total_length() * MPM
	var b: Dictionary = SteelPresets.BLUEPRINTS[blueprint_keys[blueprint_idx]]
	var w_info: Dictionary = SteelPresets.HANDLE_WOODS[wood_keys[wood_idx]]
	var g_info: Dictionary = SteelPresets.GUARD_METALS[guard_keys[guard_idx]]
	hilt = Hilt.build(billet_holder, str(SteelPresets.GRIPS[sim.grip_idx]["key"]), str(SteelPresets.GUARDS[sim.guard_idx_style]["key"]), str(SteelPresets.POMMELS[sim.pommel_idx]["key"]), w_info["color"], g_info["color"], float(g_info["metallic"]), total_len_m, float(b["tang_frac"]))
	_sync_handle_meshes()

func _sync_handle_meshes() -> void:
	if hilt.is_empty():
		return
	var step: int = sim.handle_step
	var no_guard: bool = str(SteelPresets.GUARDS[sim.guard_idx_style]["key"]) == "none"
	(hilt["guard"] as Node3D).visible = (step >= 1 and not no_guard)
	var r: float = sim.handle_shape_ratio
	var block: MeshInstance3D = hilt["block"]
	var grip: MeshInstance3D = hilt["grip"]
	var gl: float = float(hilt["gl"])
	block.visible = (step == 2 and r < 0.4)
	grip.visible = (step >= 3) or (step == 2 and r >= 0.4)
	var k: float = lerpf(1.35, 1.0, clampf((r - 0.4) / 0.6, 0.0, 1.0)) if step < 3 else 1.0
	var base_z: float = 0.9 if str(SteelPresets.GRIPS[sim.grip_idx]["key"]) == "octagon" else 0.8
	grip.scale = Vector3(k, gl - 0.006, base_z * k)
	block.scale = Vector3(1.0, lerpf(1.0, 0.9, r), lerpf(1.0, 0.9, r))
	(hilt["pommel"] as Node3D).visible = (step >= 4)

func _handle_quality() -> float:
	if sim.handle_step < 4:
		return 0.0
	return 70.0 + 30.0 * sim.handle_shape_ratio

# ------------------------------------------------------------------ stations
func _go_station(st: String) -> void:
	sim.station = st
	sim_station_idx = ST_KEYS.find(st)
	hud.station_idx = sim_station_idx
	charging_hammer = false
	hammer_charge = 0.0
	hud.rhythm.visible = (st == "anvil")
	hud.grind.visible = (st == "grind")
	hud.show_report = (st == "display")
	var half: float = sim.get_total_length() * MPM * 0.5
	var x: float = float(STX[st])
	ws.display_spot.light_energy = 7.0 if st == "display" else 0.0
	rig.file_tool.visible = (st == "shape")
	if st == "smelt":
		cam_pos_t = Vector3(x + 0.2, 1.42, 1.25); cam_look_t = Vector3(x, 0.88, 0.0)
		billet_target_pos = Vector3(x, 0.80, 0.02); billet_target_rot = Vector3(0, 0, 0)
	elif st == "hearth":
		cam_pos_t = Vector3(x + 0.15, 1.38, 1.12); cam_look_t = Vector3(x - 0.03, 0.9, 0.0)
		billet_target_pos = Vector3(x - 0.1, 0.93, -0.02); billet_target_rot = Vector3(0, deg_to_rad(70.0), 0)
	elif st == "anvil":
		cam_pos_t = Vector3(0.0, 1.30, 0.66); cam_look_t = Vector3(0.0, 0.89, 0.02)
		billet_target_pos = Vector3(ANCHOR_X + feed_x + half, ANVIL_Y + 0.0116, 0.0); billet_target_rot = Vector3.ZERO
	elif st == "shape":
		cam_pos_t = Vector3(x + 0.05, 1.5, 0.52); cam_look_t = Vector3(x + 0.05, 0.85, 0.0)
		billet_target_pos = Vector3(x - 0.25 + half, 0.835 + 0.012, 0.0); billet_target_rot = Vector3.ZERO
	elif st == "quench":
		cam_pos_t = Vector3(x + 0.2, 1.6, 1.4); cam_look_t = Vector3(x, 0.9, 0.0)
		billet_target_pos = Vector3(x, 0.75 + half * 0.906 + 0.28, 0.02); billet_target_rot = Vector3(0, deg_to_rad(40.0), deg_to_rad(-60.0))
	elif st == "grind":
		cam_pos_t = Vector3(x, 1.25, 0.95); cam_look_t = Vector3(x, 0.92, 0.0)
		billet_target_pos = Vector3(x, 0.9, 0.13); billet_target_rot = Vector3(PI * 0.5, 0, 0)
	elif st == "handle":
		cam_pos_t = Vector3(x, 1.2, 0.62); cam_look_t = Vector3(x, 0.88, 0.0)
		billet_target_pos = Vector3(x, 0.855 + 0.012, 0.02); billet_target_rot = Vector3.ZERO
	elif st == "display":
		_enter_display()
	_sync_handle_meshes()
	var msgs: Dictionary = {
		"smelt": "Tap [SPACE] to pump the bellows. When the crucible glows white-orange, hold [LMB] to pour the ingot.",
		"hearth": "Heat the billet to a bright orange (inside the green band). [SPACE] bellows, [F] flux, [N] normalize at the critical temperature.",
		"anvil": "Hold [LMB] to raise the hammer, release inside the green band. Hit where the gold arrow is: the blade grows into the green outline. The work feeds itself.",
		"shape": "Hold [LMB] and sweep the file along the blade until the strip turns green. Stop there.",
		"quench": "Heat to just past critical temperature first. [O] switches water/oil, [Q] quenches, then temper with [E]. [ ] sets the temper heat.",
		"grind": "Hold [LMB] and sweep along the blade to grind in the bevels. Cool it with [C] before it blues. [T] cut-tests the edge.",
		"handle": "Pick a grip [H], guard [G], pommel [P], wood [M]. Then [SPACE] fits each part.",
		"display": "Your finished piece. Drag [LMB] to turn it, wheel to zoom. [Backspace] starts a new blade."
	}
	hud.say(str(msgs[st]))
	if st == "handle":
		_update_handle_prompt()

func _enter_display() -> void:
	report = sim.score_report(_handle_quality())
	hud.report = report
	var gv: float = float(SteelPresets.GUARDS[sim.guard_idx_style]["value"]) * float(SteelPresets.GRIPS[sim.grip_idx]["value"]) * float(SteelPresets.POMMELS[sim.pommel_idx]["value"])
	var val: float = float(report["base_value"]) * pow(float(report["total"]) / 100.0, 2.0) * float(report["steel_mult"]) * gv
	report["value"] = int(val)
	hud.report = report
	billet_target_pos = Vector3(float(STX["display"]), 0.924, 0.0)
	billet_target_rot = Vector3.ZERO
	cam_pos_t = Vector3(5.82, 1.45, 1.15)
	cam_look_t = Vector3(5.82, 0.92, 0.0)
	disp_zoom = 0.62

func _process(delta: float) -> void:
	elapsed += delta
	sim.step_physics(delta)
	var st: String = sim.station
	billet_holder.visible = (st != "smelt" or sim.ingot_poured_ratio > 0.05)
	rig.tongs.visible = (st == "hearth" or st == "anvil" or st == "quench" or st == "grind")
	var pouring: bool = false
	if st == "smelt":
		var molten_ready: bool = sim.crucible_temp >= sim.melt_temp_c
		if (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or _pour_auto) and molten_ready and not sim.ingot_cast_complete:
			pouring = true
			ws.crucible_pivot.rotation.z = lerpf(ws.crucible_pivot.rotation.z, deg_to_rad(-62.0), 6.0 * delta)
			sim.ingot_poured_ratio = minf(1.0, sim.ingot_poured_ratio + delta * 0.65)
			billet_holder.scale = Vector3(1.0, maxf(0.15, sim.ingot_poured_ratio), 1.0)
			sim.temp_surface = 1080.0
			sim.temp_core = 1040.0
			if randf() < 0.25:
				AudioSynth.play_molten_pour()
			if sim.ingot_poured_ratio >= 1.0:
				sim.ingot_cast_complete = true
				ws.crucible_pivot.rotation.z = 0.0
				hud.say("Ingot cast from scratch! Press [2] to forge it, or [1] to reheat.")
		else:
			ws.crucible_pivot.rotation.z = lerpf(ws.crucible_pivot.rotation.z, 0.0, 5.0 * delta)
			if not sim.ingot_cast_complete:
				if molten_ready:
					hud.say("Ore molten (%d°C)! Hold [LMB] to tilt the crucible and pour." % int(sim.crucible_temp))
				else:
					hud.say("Smelting %s (%d / %d°C): tap [SPACE] to pump the bellows." % [sim.ore_name, int(sim.crucible_temp), int(sim.melt_temp_c)])
	elif st != "display":
		billet_holder.scale = Vector3.ONE
	ws.update(delta, sim.furnace_temp, sim.airflow, sim.fuel, sim.crucible_temp, sim.melt_temp_c, sim.ingot_poured_ratio, pouring, st == "grind" and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or _grind_auto))
	_update_hud_values()
	_place_billet(delta)
	_anvil_logic(delta)
	_shape_logic(delta)
	_grind_logic(delta)
	_handle_logic(delta)
	_quench_anim(delta)
	_display_logic(delta)
	_camera(delta)
	_update_rig(delta)
	var glow: float = clampf((sim.get_effective_temp() - 500.0) / 700.0, 0.0, 1.0)
	billet_light.light_energy = glow * 1.8
	vignette_mat.set_shader_parameter("hot", clampf(glow * 0.6 + sim.furnace_temp / 2500.0, 0.0, 1.0))
	ai_timer += delta
	if ai_timer >= 0.4:
		ai_timer = 0.0
		var pred: Dictionary = ai_director.query_telemetry(sim)
		hud.backend = ai_director.backend_label
		hud.hrc = sim.hrc_hardness if sim.quenched else float(pred["hrc_potential"])
		if not is_folding and sim.ingot_cast_complete and st in ["hearth", "anvil", "shape", "quench", "grind"] and hud.coach_t > 8.0:
			hud.say("Master Lohar: " + str(pred["advice"]))

func _update_hud_values() -> void:
	var st: String = sim.station
	hud.temp = sim.crucible_temp if st == "smelt" else sim.get_effective_temp()
	hud.power = hammer_charge if charging_hammer else 0.0
	hud.shape = sim.get_shape_accuracy_pct() / 100.0
	hud.fuel = sim.fuel
	hud.flux = clampf(sim.flux_timer / 25.0, 0.0, 1.0)
	hud.polish = sim.get_average_polish()
	hud.compaction = sim.get_average_compact()
	hud.edge_heat = clampf(sim.grind_heat / 1.0, 0.0, 1.0)
	hud.tmin = sim.forge_min_c
	hud.tmax = sim.forge_max_c
	hud.crit = sim.get_critical_ac_temp()
	hud.steel_text = sim.steel_name
	hud.layers_text = "%s | %d layers | %.0f / %.0f mm" % [str(SteelPresets.BLUEPRINTS[blueprint_keys[blueprint_idx]]["name"]), int(pow(2, sim.layers - 1)), sim.get_total_length(), float(SteelPresets.BLUEPRINTS[blueprint_keys[blueprint_idx]]["length"])]
	hud.quenched = sim.quenched
	hud.tempered = sim.tempered
	hud.medium = "oil" if quench_oil else "water"
	hud.risk = sim.quench_risk("oil" if quench_oil else "water")
	hud.temper_c = temper_options[temper_idx]
	hud.hrc_now = sim.hrc_hardness
	var gi: Dictionary = SteelPresets.GRIPS[sim.grip_idx]
	hud.style_text = "%s | %s | %s" % [gi["name"], SteelPresets.GUARDS[sim.guard_idx_style]["name"], SteelPresets.POMMELS[sim.pommel_idx]["name"]]
	hud.wood_text = "%s + %s" % [SteelPresets.HANDLE_WOODS[wood_keys[wood_idx]]["name"], SteelPresets.GUARD_METALS[guard_keys[guard_idx]]["name"]]
	hud.guide = GuideCoach.build(sim, {"oil": quench_oil, "risk": hud.risk})
	hud.strip_on = (st == "anvil" or st == "shape")
	if st == "anvil":
		hud.strip_label = "BLADE FORMED (hammer where the gold arrow points)"
		var arr: PackedFloat32Array = PackedFloat32Array()
		for i: int in range(BilletSim3D.N):
			arr.append(minf(minf(sim.prog_t[i], sim.prog_w[i]), clampf(sim.compact[i] / 0.9, 0.0, 1.0)))
		hud.seg_prog = arr
		hud.next_seg = sim.next_hit_segment()
	elif st == "shape":
		hud.strip_label = "OUTLINE FILED (sweep the file over the dark parts)"
		hud.seg_prog = sim.prog_w
		hud.next_seg = _next_file_segment()
	_update_target_marker()

func _next_file_segment() -> int:
	for i: int in range(BilletSim3D.N):
		if sim.prog_w[i] < 0.97:
			return i
	return -1

func _update_target_marker() -> void:
	var seg: int = -1
	if sim.station == "anvil" and not sim.ruined and not is_folding:
		seg = sim.next_hit_segment()
	elif sim.station == "shape" and not sim.ruined:
		seg = _next_file_segment()
	var xmm: float = (float(seg) + 0.5) * sim.get_total_length() / float(BilletSim3D.N) - sim.get_total_length() * 0.5
	blade_mesh.set_target_marker(xmm if seg >= 0 else 0.0, seg >= 0, elapsed)

func _place_billet(delta: float) -> void:
	var st: String = sim.station
	var half: float = sim.get_total_length() * MPM * 0.5
	if st == "anvil":
		billet_target_pos.x = ANCHOR_X + feed_x + half
	elif st == "shape":
		billet_target_pos.x = float(STX["shape"]) - 0.25 + half
	if st == "display":
		billet_holder.position = billet_holder.position.lerp(billet_target_pos, minf(1.0, 5.0 * delta))
		billet_holder.rotation = Vector3(0, disp_angle, 0)
		return
	billet_holder.position = billet_holder.position.lerp(billet_target_pos, minf(1.0, 9.0 * delta))
	var tx: float = billet_target_rot.x + (grind_tilt_x - 0.35 if st == "grind" else 0.0) + flip_angle
	var ty: float = billet_target_rot.y + (grind_tilt_y if st == "grind" else 0.0)
	billet_holder.rotation.x = lerpf(billet_holder.rotation.x, tx, minf(1.0, 12.0 * delta))
	billet_holder.rotation.y = lerpf(billet_holder.rotation.y, ty, minf(1.0, 10.0 * delta))
	billet_holder.rotation.z = lerpf(billet_holder.rotation.z, billet_target_rot.z, minf(1.0, 10.0 * delta))
	rig.tongs.position = Vector3(-half + 0.03, 0, 0)
	rig.tongs.rotation = Vector3.ZERO

func _camera(delta: float) -> void:
	var sway: Vector3 = Vector3(sin(elapsed * 0.7) * 0.004, sin(elapsed * 1.1) * 0.003, 0.0)
	var pos_t: Vector3 = cam_pos_t
	if sim.station == "display":
		pos_t = Vector3(5.82, 0.92 + 0.55 * disp_zoom + disp_pitch, 0.35 + 0.8 * disp_zoom)
	cam.global_position = cam.global_position.lerp(pos_t + sway, minf(1.0, 4.0 * delta))
	cam_look = cam_look.lerp(cam_look_t, minf(1.0, 5.0 * delta))
	cam.look_at(cam_look, Vector3.UP)
	punch = maxf(0.0, punch - 4.5 * delta)
	cam.fov = 52.0 - punch * 3.5
	if shake_trauma > 0.0:
		shake_trauma = maxf(0.0, shake_trauma - 3.0 * delta)
		var mag: float = shake_trauma * shake_trauma * 0.02
		cam.h_offset = randf_range(-mag, mag)
		cam.v_offset = randf_range(-mag, mag)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0

# ------------------------------------------------------------------ anvil
func _hammer_pitch_for(delta: float) -> void:
	if swing_phase == 1:
		swing_t += delta / 0.085
		hammer_pitch = lerpf(swing_from, -0.02, clampf(swing_t * swing_t, 0.0, 1.0))
		if swing_t >= 1.0:
			_fire_strike()
			swing_phase = 2
			swing_t = 0.0
	elif swing_phase == 2:
		swing_t += delta / 0.22
		hammer_pitch = lerpf(-0.02, 0.28, 1.0 - pow(1.0 - clampf(swing_t, 0.0, 1.0), 2.0))
		if swing_t >= 1.0:
			swing_phase = 0
	else:
		var target: float = deg_to_rad(10.0 + hammer_charge * 62.0) if charging_hammer else deg_to_rad(14.0 + sin(elapsed * 1.7) * 1.5)
		hammer_pitch = lerpf(hammer_pitch, target, minf(1.0, 14.0 * delta))

func _fire_strike() -> void:
	if pending.is_empty():
		return
	sim.strike_3d(float(pending["x"]), float(pending["z"]), float(pending["p"]), int(pending["m"]))
	pending = {}

func _ray_plane(y: float, clamp_x: Vector2, clamp_z: Vector2) -> Vector3:
	var mpos: Vector2 = get_viewport().get_mouse_position()
	var from: Vector3 = cam.project_ray_origin(mpos)
	var dir: Vector3 = cam.project_ray_normal(mpos)
	if absf(dir.y) < 0.001:
		return Vector3(0, y, 0)
	var t: float = (y - from.y) / dir.y
	var hit: Vector3 = from + dir * t
	return Vector3(clampf(hit.x, clamp_x.x, clamp_x.y), y, clampf(hit.z, clamp_z.x, clamp_z.y))

func _anvil_logic(delta: float) -> void:
	var on_anvil: bool = (sim.station == "anvil" and not sim.ruined and not is_folding)
	if sim.station == "anvil":
		if charging_hammer:
			hammer_charge = minf(1.0, hammer_charge + delta * 1.45)
		var feed: float = 0.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			feed -= 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			feed += 1.0
		if feed != 0.0 and swing_phase == 0:
			feed_x = clampf(feed_x + feed * 0.22 * delta, -0.55, 0.3)
			manual_feed_t = 1.6
		else:
			manual_feed_t = maxf(0.0, manual_feed_t - delta)
		if manual_feed_t <= 0.0 and swing_phase == 0 and not charging_hammer and not is_folding:
			# automatic feed: slide the blade so the next spot to hammer sits on the anvil
			var seg: int = sim.next_hit_segment()
			var seglen: float = sim.get_total_length() / float(BilletSim3D.N)
			var want_x: float = 0.0
			if seg >= 0:
				want_x = 0.02 - ANCHOR_X - (float(seg) + 0.5) * seglen * MPM
			else:
				want_x = 0.05 - ANCHOR_X - sim.get_total_length() * 0.5 * MPM
			feed_x = lerpf(feed_x, clampf(want_x, -0.55, 0.3), minf(1.0, 2.2 * delta))
		if not autoplay:
			hit_xz = _ray_plane(ANVIL_Y + 0.0116, Vector2(-0.3, 0.32), Vector2(-0.075, 0.075))
		var local: Vector3 = Vector3(hit_xz.x - billet_holder.position.x, 0.0, hit_xz.z - billet_holder.position.z)
		blade_mesh.set_impact_cursor(local.x, local.z, hammer_mode, on_anvil and swing_phase == 0)
	else:
		blade_mesh.set_impact_cursor(0, 0, 0, false)
	_hammer_pitch_for(delta)

# ------------------------------------------------------------------ filing bench
func _shape_logic(delta: float) -> void:
	file_active = false
	if sim.station != "shape" or sim.ruined:
		ws.file_dust.emitting = false
		return
	var total: float = sim.get_total_length()
	if not autoplay:
		file_hit = _ray_plane(0.86, Vector2(0.7, 1.9), Vector2(-0.12, 0.12))
	var local_x: float = (file_hit.x - billet_holder.position.x) / MPM + total * 0.5
	file_x_mm = clampf(local_x, 0.0, total)
	file_side = 1 if file_hit.z >= billet_holder.position.z else -1
	var filing: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or _grind_auto
	if filing:
		file_active = true
		sim.file_segment(file_x_mm, file_side, delta)
		ws.file_dust.position = Vector3(file_hit.x, 0.87, billet_holder.position.z + 0.04 * file_side)
		ws.file_dust.emitting = true
		if randf() < 0.12:
			AudioSynth.play_handle_fit(false)
	else:
		ws.file_dust.emitting = false

# ------------------------------------------------------------------ grinder
func _grind_logic(delta: float) -> void:
	if sim.station == "grind" and not sim.ruined:
		var mpos: Vector2 = get_viewport().get_mouse_position()
		if autoplay:
			mpos = Vector2(640.0 + sin(elapsed * 1.3) * 250.0, 360.0)
		var gx: float = float(STX["grind"])
		var norm_x: float = clampf((mpos.x - 640.0) / 640.0 * 0.5, -0.22, 0.22)
		var total_len: float = sim.get_total_length()
		var local_x_mm: float = clampf((total_len * 0.5) - (norm_x / MPM), 0.0, total_len)
		hud.grind.hover_seg_idx = clampi(int((local_x_mm / maxf(1.0, total_len)) * float(BilletSim3D.N)), 0, BilletSim3D.N - 1)
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			grind_tilt_x = clampf(0.35 + ((mpos.y - 360.0) / 360.0) * 0.5, -0.2, 0.9)
			grind_tilt_y = clampf(((mpos.x - 640.0) / 640.0) * 0.4, -0.4, 0.4)
		else:
			grind_tilt_x = lerpf(grind_tilt_x, 0.35, 6.0 * delta)
			grind_tilt_y = lerpf(grind_tilt_y, 0.0, 6.0 * delta)
		var grinding: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or _grind_auto
		billet_target_pos.x = gx + norm_x
		if grinding:
			billet_target_pos.z = 0.046
			sim.grind_segment(local_x_mm, delta)
			ws.grind_sparks.global_position = Vector3(gx, 0.905, 0.035)
			ws.grind_sparks.rotation_degrees = Vector3(115, 0, 0)
			ws.grind_sparks.emitting = true
			if randf() < 0.28:
				AudioSynth.play_grind_spark()
			if sim.grind_heat > 1.0 and randf() < 0.02:
				hud.say("The edge is blueing: the temper is being drawn out! Press [C] to dunk it in the trough.")
		else:
			billet_target_pos.z = 0.13
			ws.grind_sparks.emitting = false
	else:
		ws.grind_sparks.emitting = false

func _handle_logic(delta: float) -> void:
	if sim.station == "handle" and sim.handle_step == 2 and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or _grind_auto):
		sim.handle_shape_ratio = minf(1.0, sim.handle_shape_ratio + delta * 0.45)
		rasp_phase += delta * 14.0
		_sync_handle_meshes()
		if randf() < 0.2:
			AudioSynth.play_handle_fit(false)
		if sim.handle_shape_ratio >= 0.98:
			sim.handle_step = 3
			_sync_handle_meshes()
			hud.say("Grip shaped! Press [SPACE] to peen the pommel and lock the tang.")

func _quench_anim(delta: float) -> void:
	if quench_t >= 0.0:
		quench_t += delta
		var half: float = sim.get_total_length() * MPM * 0.5
		var down_y: float = 0.75 + half * 0.906 - 0.1
		var up_y: float = 0.75 + half * 0.906 + 0.28
		if quench_t < 0.55:
			billet_target_pos.y = lerpf(up_y, down_y, smoothstep(0.0, 0.55, quench_t))
			if quench_t > 0.42 and not _plunged:
				_plunged = true
				ws.disturb_water(1.0)
				ws.quench_steam.restart()
				ws.quench_steam.emitting = true
		elif quench_t > 1.8:
			billet_target_pos.y = lerpf(billet_target_pos.y, up_y - 0.1, 3.0 * delta)
		if quench_t > 3.5:
			quench_t = -1.0
			_plunged = false
	if temper_t >= 0.0:
		temper_t += delta
		var half2: float = sim.get_total_length() * MPM * 0.5
		billet_target_pos.y = 0.75 + half2 * 0.906 + 0.28 + 0.12 * sin(minf(temper_t / 2.5, 1.0) * PI)
		if temper_t > 2.5:
			temper_t = -1.0

func _display_logic(delta: float) -> void:
	if sim.station != "display":
		ws.turntable.rotation.y = 0.0
		return
	if not disp_drag:
		disp_angle += delta * 0.35
	ws.turntable.rotation.y = disp_angle
	billet_target_rot = Vector3.ZERO

# ------------------------------------------------------------------ rig
func _update_rig(delta: float) -> void:
	var st: String = sim.station
	var tongs_end: Vector3 = rig.tongs.to_global(Vector3(-0.34, 0.0, 0.0))
	rig.hand_l_target = tongs_end
	rig.right_visible = true
	rig.hammer_pivot.visible = false
	rig.pose_l = "tongs" if rig.tongs.visible else "relax"
	rig.pose_r = "relax"
	var yb: Basis = Basis(Vector3.UP, cam.global_rotation.y)
	var rest_r: Vector3 = cam.global_position + yb * Vector3(0.22, -0.5, -0.35)
	var rest_l: Vector3 = cam.global_position + yb * Vector3(-0.22, -0.5, -0.35)
	if not rig.tongs.visible:
		rig.hand_l_target = rig.hand_l_target.lerp(rest_l, 1.0)
		if st == "shape":
			rig.hand_l_target = Vector3(float(STX["shape"]) - 0.3, 0.88, 0.1)
		elif st == "handle":
			rig.hand_l_target = billet_holder.position + Vector3(-0.1, 0.03, 0.1)
		elif st == "display":
			rig.right_visible = false
	rig.hand_r_target = rig.hand_r_target.lerp(rest_r, minf(1.0, 6.0 * delta))
	if st == "anvil" and not sim.ruined and not is_folding:
		rig.hammer_pivot.visible = true
		var lift: float = hammer_charge * 0.10 if swing_phase == 0 else (0.0 if swing_phase == 2 else 0.04)
		var yawh: float = PI * 0.5 if hammer_mode == 2 else 0.0
		var roll: float = deg_to_rad(24.0) if hammer_mode == 1 else 0.0
		var off: Vector3 = Basis(Vector3.UP, yawh) * Vector3(0, 0, 0.22)
		rig.hammer_pivot.position = hit_xz + Vector3(0.0, 0.07 + lift, 0.0) + off
		rig.hammer_pivot.basis = Basis(Vector3.UP, yawh) * Basis(Vector3(1, 0, 0), hammer_pitch) * Basis(Vector3(0, 0, 1), roll)
		rig.hand_r_target = rig.hammer_pivot.global_position
		rig.pose_r = "hammer"
		rig.ref_r = rig.hammer_pivot.global_transform.basis
	elif st == "smelt" or st == "hearth":
		rig.pose_r = "hold"
		rig.hand_r_target = rig.hand_r_target.lerp(ws.bellows_handle.global_position + Vector3(-0.35, 0.05, 0.1), minf(1.0, 8.0 * delta))
	elif st == "shape":
		var stroke: float = sin(elapsed * 16.0) * 0.045 if file_active else 0.0
		var fpos: Vector3 = Vector3(file_hit.x, 0.875, billet_holder.position.z + 0.14 + stroke)
		rig.file_tool.global_position = fpos
		rig.file_tool.rotation_degrees = Vector3(0, 90, 0)
		rig.hand_r_target = rig.file_tool.to_global(Vector3(-0.07, 0.0, 0.0))
		rig.pose_r = "file"
		rig.pose_l = "press"
	elif st == "handle" and sim.handle_step == 2:
		rig.hand_r_target = Vector3(float(STX["handle"]) + sin(rasp_phase) * 0.05, 0.93, 0.12)
		rig.pose_r = "file"
	elif st == "grind":
		rig.hand_r_target = rig.hand_r_target.lerp(billet_holder.position + Vector3(0.13, 0.03, 0.18), minf(1.0, 8.0 * delta))
		rig.pose_r = "press"
	rig.update_rig(delta)

# ------------------------------------------------------------------ input
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		if key_ev.pressed and not key_ev.echo:
			match key_ev.keycode:
				KEY_0: _go_station("smelt")
				KEY_1: _go_station("hearth")
				KEY_2: _go_station("anvil")
				KEY_3: _go_station("shape")
				KEY_4: _go_station("quench")
				KEY_5: _go_station("grind")
				KEY_6: _go_station("handle")
				KEY_7: _go_station("display")
				KEY_SPACE:
					if sim.station == "smelt" or sim.station == "hearth":
						sim.pump_bellows()
						ws.pump_bellows()
						AudioSynth.play_bellows_whoosh()
					elif sim.station == "handle":
						_advance_handle_assembly()
				KEY_F:
					sim.flux_timer = 25.0
					hud.say("Borax flux dusted onto the billet (25 s oxidation shield, forge-weld enabled).")
				KEY_N:
					if sim.station == "hearth":
						hud.say(sim.normalize())
						AudioSynth.play_handle_fit(true)
				KEY_R:
					if sim.station == "anvil" and sim.layers < 5 and not is_folding and not sim.ruined:
						_animate_fold_and_contract()
				KEY_Q:
					if sim.station == "quench":
						_plunge_quench()
				KEY_O:
					if sim.station == "quench" and quench_t < 0.0:
						quench_oil = not quench_oil
						ws.set_quench_medium(quench_oil)
						hud.say("Quenching in %s: %s Crack risk right now: %d%%." % ["oil" if quench_oil else "water", "gentler, slightly softer result." if quench_oil else "fastest and hardest, but harsh on the steel.", int(sim.quench_risk("oil" if quench_oil else "water") * 100.0)])
				KEY_E:
					if sim.station == "quench":
						hud.say(sim.do_temper(temper_options[temper_idx]))
						if sim.tempered:
							temper_t = 0.0
							AudioSynth.play_legendary_chime()
				KEY_BRACKETLEFT:
					temper_idx = maxi(0, temper_idx - 1)
				KEY_BRACKETRIGHT:
					temper_idx = mini(temper_options.size() - 1, temper_idx + 1)
				KEY_C:
					if sim.station == "grind":
						sim.cool_blade()
						ws.disturb_water(0.6)
						hud.say("Dunked in the trough: edge cooled.")
				KEY_T:
					if sim.station == "grind":
						_perform_cut_test()
				KEY_B:
					blueprint_idx = (blueprint_idx + 1) % blueprint_keys.size()
					_reset_billet()
				KEY_H:
					if sim.station == "handle" and sim.handle_step < 2:
						sim.grip_idx = (sim.grip_idx + 1) % SteelPresets.GRIPS.size()
						_rebuild_hilt(); _update_handle_prompt()
				KEY_G:
					if sim.station == "handle" and sim.handle_step < 2:
						sim.guard_idx_style = (sim.guard_idx_style + 1) % SteelPresets.GUARDS.size()
						_rebuild_hilt(); _update_handle_prompt()
				KEY_P:
					if sim.station == "handle" and sim.handle_step < 4:
						sim.pommel_idx = (sim.pommel_idx + 1) % SteelPresets.POMMELS.size()
						_rebuild_hilt(); _update_handle_prompt()
				KEY_M:
					if sim.station == "handle" and sim.handle_step < 4:
						wood_idx = (wood_idx + 1) % wood_keys.size()
						guard_idx = (guard_idx + 1) % guard_keys.size()
						_rebuild_hilt(); _update_handle_prompt()
					elif sim.station != "handle":
						steel_idx = (steel_idx + 1) % steel_keys.size()
						_reset_billet()
				KEY_TAB:
					blade_mesh.show_blueprint_guide = not blade_mesh.show_blueprint_guide
				KEY_BACKSPACE:
					_reset_billet()
	if event is InputEventMouseMotion and sim.station == "display" and disp_drag:
		disp_angle += (event as InputEventMouseMotion).relative.x * 0.012
		disp_pitch = clampf(disp_pitch + (event as InputEventMouseMotion).relative.y * 0.003, -0.3, 0.5)
	if event is InputEventMouseButton:
		var mb_ev: InputEventMouseButton = event as InputEventMouseButton
		if sim.station == "display":
			if mb_ev.button_index == MOUSE_BUTTON_LEFT:
				disp_drag = mb_ev.pressed
			elif mb_ev.pressed and mb_ev.button_index == MOUSE_BUTTON_WHEEL_UP:
				disp_zoom = clampf(disp_zoom - 0.1, 0.45, 1.6)
			elif mb_ev.pressed and mb_ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				disp_zoom = clampf(disp_zoom + 0.1, 0.45, 1.6)
			return
		if mb_ev.button_index == MOUSE_BUTTON_WHEEL_UP or mb_ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if mb_ev.pressed and sim.station == "anvil":
				hammer_mode = (hammer_mode + 1) % 3
				_update_hammer_mode_badge()
		elif mb_ev.button_index == MOUSE_BUTTON_RIGHT and mb_ev.pressed:
			if sim.station == "anvil" and not sim.ruined and not is_folding:
				sim.flip_billet()
				flip_angle += PI
		elif mb_ev.button_index == MOUSE_BUTTON_LEFT and sim.station == "anvil" and not sim.ruined and not is_folding:
			if mb_ev.pressed:
				if swing_phase == 0:
					charging_hammer = true
					hammer_charge = 0.25
			elif charging_hammer:
				release_hammer()

func release_hammer() -> void:
	charging_hammer = false
	var total_len: float = sim.get_total_length()
	var x_mm: float = ((hit_xz.x - billet_holder.position.x) / MPM) + total_len * 0.5
	var z_mm: float = (hit_xz.z - billet_holder.position.z) / MPM
	pending = {"x": x_mm, "z": z_mm, "p": hammer_charge, "m": hammer_mode}
	swing_phase = 1
	swing_t = 0.0
	swing_from = hammer_pitch
	hammer_charge = 0.0

# ------------------------------------------------------------------ handle assembly
func _update_handle_prompt() -> void:
	var w_name: String = str(SteelPresets.HANDLE_WOODS[wood_keys[wood_idx]]["name"])
	var g_name: String = str(SteelPresets.GUARD_METALS[guard_keys[guard_idx]]["name"])
	var style: String = "%s, %s, %s" % [SteelPresets.GRIPS[sim.grip_idx]["name"], SteelPresets.GUARDS[sim.guard_idx_style]["name"], SteelPresets.POMMELS[sim.pommel_idx]["name"]]
	if sim.handle_step == 0:
		hud.say("Handle design: %s in %s with %s. [H] grip [G] guard [P] pommel [M] materials. [SPACE] fits the guard." % [style, w_name, g_name])
	elif sim.handle_step == 1:
		hud.say("Guard fitted. Press [SPACE] to mount the raw %s block on the tang." % w_name)
	elif sim.handle_step == 2:
		hud.say("Hold [LMB] to rasp the block down into the grip (%d%% shaped)." % int(sim.handle_shape_ratio * 100.0))
	elif sim.handle_step == 3:
		hud.say("Press [SPACE] to peen the tang over the pommel and lock everything tight.")
	else:
		hud.say("Handle complete! Press [7] to see your finished piece.")

func _advance_handle_assembly() -> void:
	if sim.handle_step == 0:
		sim.handle_step = 1
		AudioSynth.play_handle_fit(false)
	elif sim.handle_step == 1:
		sim.handle_step = 2
		AudioSynth.play_handle_fit(false)
	elif sim.handle_step == 3:
		sim.handle_step = 4
		AudioSynth.play_handle_fit(true)
		AudioSynth.play_legendary_chime()
		shake_trauma = 0.5
		_sync_handle_meshes()
		_update_handle_prompt()
		finished = true
		await get_tree().create_timer(1.6).timeout
		if sim.station == "handle":
			_go_station("display")
		return
	_sync_handle_meshes()
	_update_handle_prompt()

# ------------------------------------------------------------------ actions
func _perform_cut_test() -> void:
	var avg_polish: float = sim.get_average_polish()
	var avg_edge: float = sim.get_average_edge_mm()
	var max_crack: float = 0.0
	for c: float in sim.segment_cracks:
		max_crack = maxf(max_crack, c)
	AudioSynth.play_anvil_strike(300.0, 0.9, "GOOD", 0)
	shake_trauma = 0.65
	if sim.quenched and not sim.tempered and sim.hrc_hardness > 60.0:
		AudioSynth.play_crack_snap()
		hud.say("CUT TEST FAILED: the untempered blade is glass-hard and chipped. Temper after quenching.")
	elif max_crack > 0.65:
		AudioSynth.play_crack_snap()
		hud.say("CUT TEST FAILED: the blade snapped along a forging fracture.")
	elif not sim.quenched or sim.hrc_hardness < 48.0:
		hud.say("CUT TEST FAILED: soft edge (%.1f HRC) rolled over on the bamboo." % sim.hrc_hardness)
	elif avg_polish < 0.45 or avg_edge > 1.05:
		hud.say("Blunt edge (%.2f mm): keep grinding until the inspector turns cyan." % avg_edge)
	else:
		bamboo.position += Vector3(0.12, -0.2, 0.08)
		bamboo.rotation.z = deg_to_rad(-38.0)
		hud.say("CLEAN CUT! %.1f HRC, edge %.2f mm. Now fit a handle [6]." % [sim.hrc_hardness, avg_edge])

func _animate_fold_and_contract() -> void:
	is_folding = true
	var weld_ok: bool = sim.flux_timer > 0.0 and sim.temp_surface > 1060.0 and sim.temp_core > 1000.0
	hud.say("Folding the billet in half...")
	var tw: Tween = create_tween()
	tw.tween_property(blade_mesh, "fold_bend_amount", 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	sim.apply_fold_contraction(weld_ok)
	blade_mesh.fold_bend_amount = 0.0
	AudioSynth.play_fold_thud()
	shake_trauma = 0.85
	punch = 1.0
	ws.anvil_sparks.global_position = Vector3(0.0, ANVIL_Y + 0.02, 0.0)
	ws.anvil_sparks.restart()
	ws.anvil_sparks.emitting = true
	is_folding = false
	hud.say("Folded to %.0f mm, %d layers. %s It is thick and loose now: hammer it hot until the compaction bar is full." % [sim.get_total_length(), int(pow(2, sim.layers - 1)), "Clean forge-weld." if weld_ok else "COLD WELD: you needed flux [F] and 1080°C+."])

func _plunge_quench() -> void:
	if sim.ruined or quench_t >= 0.0:
		return
	quench_t = 0.0
	_plunged = false
	AudioSynth.play_quench_hiss()
	var med: String = "oil" if quench_oil else "water"
	var q: Dictionary = sim.do_quench(med)
	shake_trauma = 0.3
	if not bool(q["cracked"]):
		if float(q["reached"]) < 0.5:
			hud.say("Quenched too cold (below critical temperature): only partly hardened, %.1f HRC. Reheat and try again." % float(q["hrc"]))
		else:
			hud.say("Quenched in %s: %.1f HRC (brittle), warp %.1f mm. Temper it now with [E] before it cracks on its own." % [med, float(q["hrc"]), float(q["warp"])])

func _on_strike_resolved(res: Dictionary) -> void:
	var te: float = float(res["te"])
	var power: float = float(res["power"])
	var grade: String = str(res["grade"])
	var combo: int = int(res["combo"])
	var deform: float = float(res["deform"])
	AudioSynth.play_anvil_strike(te, power, grade, combo)
	var gcol: Color = Color(0.4, 1.0, 0.65) if grade == "GREAT" else (Color(1.0, 0.82, 0.3) if grade == "GOOD" else Color(0.9, 0.5, 0.4))
	hud.popup(grade, gcol, Vector2(520, 260))
	if grade == "MISS":
		shake_trauma = 0.25
		hud.say("CLANG! Aim the ring directly over the glowing steel.")
		return
	var total_len: float = sim.get_total_length()
	var wx: float = billet_holder.position.x + (float(res["x_mm"]) - total_len * 0.5) * MPM
	var wz: float = billet_holder.position.z + float(res["z_mm"]) * MPM
	ws.anvil_sparks.global_position = Vector3(wx, ANVIL_Y + 0.02, wz)
	ws.anvil_sparks.amount_ratio = clampf(0.35 + power * 0.65 + (0.3 if te > 900.0 else 0.0), 0.2, 1.0)
	ws.anvil_sparks.restart()
	ws.anvil_sparks.emitting = true
	shake_trauma = clampf(0.32 + power * 0.55, 0.0, 1.0)
	punch = 0.4 + power * 0.6
	var cold: String = " Too cold! Reheat first." if te < sim.forge_min_c else ""
	hud.say("%s hit! Flow x%d | moved %.1f mm | length %.0f mm | compaction %d%%.%s" % [grade, combo, deform, total_len, int(sim.get_average_compact() * 100.0), cold])
	if grade == "GREAT":
		Engine.time_scale = 0.05
		await get_tree().create_timer(0.032, true, false, true).timeout
		Engine.time_scale = base_time_scale

func _on_catastrophic_failure(reason: String) -> void:
	AudioSynth.play_crack_snap()
	shake_trauma = 0.8
	hud.say("BLADE RUINED: " + reason + " [Backspace to restart]")
