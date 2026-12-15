extends SceneTree
## Headless check: godot --headless --path . -s dev/SimTest.gd
func _init() -> void:
	for bp: String in ["knife", "dagger", "sword"]:
		for mode: String in ["good", "sloppy", "cold", "overhammer"]:
			var sim: BilletSim3D = BilletSim3D.new()
			sim.configure("steel", bp)
			sim.station = "anvil"
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.seed = 7
			var hits: int = 0
			var maxhits: int = 400 if mode == "overhammer" else 160
			while hits < maxhits:
				if mode != "cold":
					sim.temp_surface = 1000.0; sim.temp_core = 980.0
				else:
					sim.temp_surface = 500.0; sim.temp_core = 500.0
				sim.rhythm_cursor = sim.sweet_spot_center
				var j: int = sim.next_hit_segment()
				if mode == "good" and j < 0:
					break
				var x: float = 0.0
				if mode == "good":
					x = (float(j) + 0.5) * sim.get_total_length() / 48.0
				else:
					x = rng.randf_range(0.0, sim.get_total_length())
				sim.strike_3d(x, rng.randf_range(-3, 3), 0.8, 0)
				hits += 1
			print("%s %s: hits=%d len=%.0f/%.0f shape=%.0f%% prog=%.2f max_crack=%.2f next=%d" % [bp, mode, hits, sim.get_total_length(), sim.target_length(), sim.get_shape_accuracy_pct(), sim.get_forge_progress(), _mx(sim.segment_cracks), sim.next_hit_segment()])
	# fold test
	var sim2: BilletSim3D = BilletSim3D.new()
	sim2.configure("steel", "sword")
	sim2.station = "anvil"
	for r: int in range(2):
		for i: int in range(200):
			sim2.temp_surface = 1000.0; sim2.temp_core = 980.0
			sim2.rhythm_cursor = sim2.sweet_spot_center
			var j2: int = sim2.next_hit_segment()
			if j2 < 0:
				break
			sim2.strike_3d((float(j2) + 0.5) * sim2.get_total_length() / 48.0, 0.0, 0.85, 0)
		print("before fold %d: len=%.0f compact=%.2f shape=%.0f" % [r, sim2.get_total_length(), sim2.get_average_compact(), sim2.get_shape_accuracy_pct()])
		sim2.apply_fold_contraction(true)
		print("after fold: len=%.0f compact=%.2f shape=%.0f thick0=%.1f" % [sim2.get_total_length(), sim2.get_average_compact(), sim2.get_shape_accuracy_pct(), sim2.thickness[10]])
	for i: int in range(300):
		sim2.temp_surface = 1000.0; sim2.temp_core = 980.0
		sim2.rhythm_cursor = sim2.sweet_spot_center
		var j3: int = sim2.next_hit_segment()
		sim2.strike_3d(((float(maxi(j3, 0)) + 0.5) * sim2.get_total_length() / 48.0), 0.0, 0.85, 0)
	print("re-forged: len=%.0f compact=%.2f shape=%.0f layers=%d" % [sim2.get_total_length(), sim2.get_average_compact(), sim2.get_shape_accuracy_pct(), sim2.layers])
	quit()

func _mx(a: PackedFloat32Array) -> float:
	var m: float = 0.0
	for v: float in a:
		m = maxf(m, v)
	return m
