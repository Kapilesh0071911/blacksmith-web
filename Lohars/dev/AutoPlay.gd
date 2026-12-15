extends Node
## Scripted playthroughs for screenshots/regression. Env LOHAR_AUTOPLAY = good | bad | handle | display
## good: a player who follows every on-screen step.  bad: a player who ignores the guide.
var game: Node
var f: int = 0
var ph: int = 0
var ph_f: int = 0
var tick: int = 0

func _set_phase(p: int) -> void:
	ph = p
	ph_f = 0

func _physics_process(_d: float) -> void:
	f += 1
	ph_f += 1
	var g: Node = game
	var sim: BilletSim3D = g.sim
	var mode: String = OS.get_environment("LOHAR_AUTOPLAY")
	if mode == "handle" or mode == "display":
		_quick(mode, g, sim)
		return
	var good: bool = (mode != "bad")
	match ph:
		0:
			if f == 2:
				sim.crucible_temp = 1500.0
				g.ws.pump_bellows()
			if f == 8:
				g._pour_auto = true
			if f == 50:
				g._go_station("hearth")
				sim.temp_surface = 1020.0 if good else 1250.0
				sim.temp_core = 1000.0 if good else 1230.0
				sim.furnace_temp = 1100.0 if good else 1300.0
			if f == 70:
				g._pour_auto = false
				g._go_station("anvil")
				g.base_time_scale = 2.0
				Engine.time_scale = 2.0
				_set_phase(1)
		1:
			# --- anvil ---
			if good:
				sim.temp_surface = maxf(sim.temp_surface, 1000.0); sim.temp_core = maxf(sim.temp_core, 980.0)
			else:
				sim.temp_surface = minf(sim.temp_surface, 520.0); sim.temp_core = minf(sim.temp_core, 500.0)
			var seg: int = sim.next_hit_segment()
			var seglen: float = sim.get_total_length() / 48.0
			if tick == 0:
				tick = 1
			if ph_f % 14 == 1:
				var tx: float = g.billet_holder.position.x + ((float(maxi(seg, 0)) + 0.5) * seglen - sim.get_total_length() * 0.5) * g.MPM
				g.hit_xz = Vector3(clampf(tx, -0.25, 0.3) if good else -0.05 + 0.03 * float((ph_f / 14) % 5), 0.9116, 0.0)
				g.charging_hammer = true; g.hammer_charge = 0.3
			if ph_f % 14 == 9 and g.charging_hammer:
				g.hammer_charge = 0.85
				g.release_hammer()
				if good:
					for k: int in range(5):
						sim.rhythm_cursor = sim.sweet_spot_center
						var xx: float = (float(maxi(seg, 0)) + 0.5) * seglen
						sim.strike_3d(xx, 0.0, 0.85, 0)
			if (good and seg < 0 and ph_f > 30) or ph_f > (260 if good else 120):
				g.charging_hammer = false
				g.charging_hammer = false
				_set_phase(2)
		2:
			if ph_f == 2:
				g._go_station("shape")
				g._grind_auto = true
				g.file_hit = Vector3(1.1, 0.86, 0.02)
			if g.sim.station == "shape":
				g.file_hit = Vector3(0.95 + 0.7 * fposmod(float(ph_f) / 40.0, 1.0), 0.86, 0.03 if (ph_f / 20) % 2 == 0 else -0.03)
			var done: bool = g._next_file_segment() < 0
			if (good and done and ph_f > 8) or ph_f > (260 if good else 40):
				g._grind_auto = false
				_set_phase(3)
		3:
			if ph_f == 2:
				sim.ingot_cast_complete = true
				g._go_station("hearth")
				sim.temp_surface = 800.0 if good else 1000.0; sim.temp_core = 800.0 if good else 980.0
			if ph_f == 6 and good:
				g.hud.say(sim.normalize())
			if ph_f == 20:
				g._go_station("quench")
				sim.temp_surface = 790.0 if good else 1000.0; sim.temp_core = 790.0 if good else 980.0
			if ph_f == 50:
				g.quench_oil = good
				g.ws.set_quench_medium(good)
				g._plunge_quench()
			if ph_f == 150 and good:
				sim.ruined = false
				g.hud.say(sim.do_temper(200.0)); g.temper_t = 0.0
			if ph_f == 180:
				sim.ruined = sim.ruined and not good
				g._go_station("grind")
				g._grind_auto = true
			if ph_f == 300:
				g._grind_auto = false
				g._go_station("handle")
				sim.handle_step = 0
				sim.grip_idx = 3; sim.guard_idx_style = 2; sim.pommel_idx = 2
				g._rebuild_hilt()
			if ph_f == 306: g._advance_handle_assembly()
			if ph_f == 312: g._advance_handle_assembly(); g._grind_auto = true
			if ph_f == 380:
				g._grind_auto = false
				sim.handle_shape_ratio = 1.0 if good else 0.2; sim.handle_step = 3; g._sync_handle_meshes()
			if ph_f == 386: g._advance_handle_assembly()
			if ph_f == 400: g._go_station("display")
			if ph_f == 460: get_tree().quit()

func _quick(mode: String, g: Node, sim: BilletSim3D) -> void:
	if f == 2:
		sim.temp_surface = 30.0; sim.temp_core = 30.0
		for i: int in range(BilletSim3D.N):
			sim.prog_t[i] = 1.0; sim.prog_w[i] = 1.0
			sim.polish_level[i] = 0.9
			sim.edge_cut[i] = 3.5
		sim.refresh_geometry()
		sim.quenched = true; sim.tempered = true; sim.hrc_hardness = 58.0
		sim.grip_idx = 1; sim.guard_idx_style = 2; sim.pommel_idx = 2
		g.wood_idx = 1; g.guard_idx = 0
		g._rebuild_hilt()
		g._go_station("handle")
	if mode == "handle":
		if f == 6: sim.handle_step = 1; g._sync_handle_meshes()
		if f == 10: sim.handle_step = 2; sim.handle_shape_ratio = 0.2; g._sync_handle_meshes()
		if f == 20: sim.handle_shape_ratio = 0.7; g._sync_handle_meshes()
	else:
		if f == 6: sim.handle_step = 4; sim.handle_shape_ratio = 1.0; g._sync_handle_meshes(); g._go_station("display")
