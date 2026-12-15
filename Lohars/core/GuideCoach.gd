class_name GuideCoach
extends RefCounted
## Builds the on-screen step checklist for the current station.
## Each step: [state, text]. state: 0 = todo, 1 = done, 2 = warning/problem, 3 = info

static func _band(sim: BilletSim3D) -> Vector2:
	return Vector2(sim.forge_min_c + 100.0, sim.forge_max_c - 100.0)

static func build(sim: BilletSim3D, ctx: Dictionary) -> Dictionary:
	var st: String = sim.station
	var steps: Array = []
	var title: String = ""
	var nxt: String = ""
	var te: float = sim.get_effective_temp()
	var band: Vector2 = _band(sim)
	if sim.ruined:
		return {"title": "BLADE RUINED", "steps": [[2, sim.ruin_reason]], "next": "Press Backspace to start a new blade."}
	match st:
		"smelt":
			title = "STEP 1 · MAKE THE INGOT"
			var molten: bool = sim.crucible_temp >= sim.melt_temp_c
			steps.append([1 if molten else 0, "Tap SPACE to pump the bellows: crucible %d / %d °C" % [int(sim.crucible_temp), int(sim.melt_temp_c)]])
			steps.append([1 if sim.ingot_cast_complete else 0, "When it glows, hold the left mouse button to pour"])
			nxt = "Ingot cast. Press 1 to heat it." if sim.ingot_cast_complete else ("Now hold LMB to pour." if molten else "Keep pumping with SPACE.")
		"hearth":
			title = "STEP 2 · HEAT THE METAL"
			var ok: bool = te >= band.x
			var hot: bool = te > sim.forge_max_c - 40.0
			steps.append([2 if hot else (1 if ok else 0), "Heat to bright orange: %d to %d °C (now %d °C)" % [int(band.x), int(band.y), int(te)]])
			steps.append([3, "SPACE = bellows (more air, more heat)"])
			steps.append([3, "F = flux, stops scale and burning"])
			if hot:
				steps.append([2, "Too hot! White sparks mean it is burning. Stop pumping."])
			nxt = "Burning risk: let it cool a little." if hot else ("Glowing orange. Press 2 and forge it." if ok else "Keep pumping until the bar is orange.")
		"anvil":
			title = "STEP 3 · FORGE THE BLADE"
			var pr: float = sim.get_forge_progress()
			var tl: float = sim.target_length()
			var warm: bool = te >= sim.forge_min_c
			steps.append([1 if warm else 2, ("Metal is glowing: %d °C" % int(te)) if warm else ("Too cold (%d °C)! Press 1 and reheat" % int(te))])
			steps.append([1 if (pr >= 0.97 and sim.next_hit_segment() < 0) else 0, "Hammer the gold marker: blade formed %d%%" % int(pr * 100.0)])
			steps.append([3, "Hold LMB, release in the green band = GREAT hit"])
			steps.append([3, "Green outline = the sword you are making (%d / %d mm)" % [int(sim.get_total_length()), int(tl)]])
			if sim.get_average_compact() < 0.9:
				steps.append([2, "Folded metal is loose: keep hammering it hot (%d%% solid)" % int(sim.get_average_compact() * 100.0)])
			nxt = "Fully formed! Press 3 to file the outline clean." if (pr >= 0.97 and sim.next_hit_segment() < 0) else ("Too cold: press 1 and reheat." if not warm else "Follow the gold marker along the blade.")
		"shape":
			title = "STEP 4 · CLEAN THE OUTLINE"
			var wp: float = 0.0
			for v: float in sim.prog_w:
				wp += minf(1.0, v)
			wp /= float(BilletSim3D.N)
			steps.append([1 if wp >= 0.97 else 0, "Hold LMB and sweep the file along the blade: %d%% on the line" % int(wp * 100.0)])
			steps.append([3, "Green strip = on the outline. Stop when it is green."])
			if sim.get_mean_overfile() > 0.5:
				steps.append([2, "Careful: you are filing below the line"])
			nxt = "Outline is clean. Press 1, heat to the critical temperature, then 4." if wp >= 0.97 else "Sweep the file where the strip is not green."
		"quench":
			title = "STEP 5 · HARDEN AND TEMPER"
			var ac: float = sim.get_critical_ac_temp()
			var tq: float = (sim.temp_surface + sim.temp_core) * 0.5
			var in_win: bool = tq >= ac + 10.0 and tq <= ac + 110.0
			if not sim.quenched:
				steps.append([1 if in_win else 2, "Blade at %d °C. Quench between %d and %d °C" % [int(tq), int(ac + 10.0), int(ac + 110.0)]])
				steps.append([1 if bool(ctx.get("oil", false)) else 0, "Oil (key O) is gentle and safe: crack risk %d%%" % int(float(ctx.get("risk", 0.0)) * 100.0)])
				steps.append([0, "Press Q to quench"])
				nxt = "Too cold: go to 1, reheat to orange-red, come back with 4." if tq < ac + 10.0 else ("Too hot: wait a moment." if tq > ac + 110.0 else "Right heat. Press Q.")
			else:
				steps.append([1, "Hardened: %d HRC (brittle until tempered)" % int(sim.hrc_hardness)])
				steps.append([1 if sim.tempered else 0, "Press E to temper (200 °C is a good default)"])
				nxt = "Tempered. Press 5 to grind the edge." if sim.tempered else "Press E now, or it stays brittle."
		"grind":
			title = "STEP 6 · GRIND THE EDGE"
			var edge: float = sim.get_average_edge_mm()
			steps.append([1 if edge <= 1.2 else 0, "Hold LMB and sweep along the blade: edge %.1f mm" % edge])
			steps.append([1 if sim.get_average_polish() >= 0.6 else 0, "Polish %d%% (aim for 60%%+)" % int(sim.get_average_polish() * 100.0)])
			steps.append([2 if sim.grind_heat > 0.7 else 3, "Press C to cool when edge heat is high"])
			nxt = "Edge is sharp. Press 6 to fit the handle." if (edge <= 1.2 and sim.get_average_polish() >= 0.6) else "Keep sweeping, cool with C."
		"handle":
			title = "STEP 7 · FIT THE HANDLE"
			var hs: int = sim.handle_step
			steps.append([1 if hs >= 1 else 0, "Choose parts with H / G / P / M, then SPACE: guard"])
			steps.append([1 if hs >= 2 else 0, "SPACE: slide the grip on"])
			steps.append([1 if hs >= 3 else 0, "Hold LMB to rasp the grip smooth"])
			steps.append([1 if hs >= 4 else 0, "SPACE: fit the pommel"])
			nxt = "Done! Press 7 to see your sword." if hs >= 4 else "Follow the prompts at the bottom."
		"display":
			title = "YOUR SWORD"
			steps.append([3, "Drag LMB to turn it, wheel to zoom"])
			nxt = "Backspace starts a new blade."
	return {"title": title, "steps": steps, "next": nxt}
