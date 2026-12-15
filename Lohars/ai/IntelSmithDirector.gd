
class_name IntelSmithDirector
extends Node

const TrainingLoggerScript = preload("res://ai/SmithTrainingLogger.gd")

var udp: PacketPeerUDP = PacketPeerUDP.new()
var connected: bool = false
var backend_label: String = "On-Device Neural Fallback (Web)"
var training_logger: Variant = null

var _was_quenched: bool = false
var _was_tempered: bool = false

var latest_prediction: Dictionary = {
	"crack_risk": 0.08,
	"hrc_potential": 58.0,
	"advice": "Tap [SPACE] at Crucible [0] to melt raw ore, then hold [LMB] to pour your ingot!"
}

const ADVICE_MAP: Dictionary = {
	0: "High thermal stress! Return to Hearth [1] to soak evenly or press [F] for Borax flux.",
	1: "Shape and heat look good: file the outline [3], quench [4], grind [5], then fit the handle [6].",
	2: "Release [LMB] inside the green band on the Rhythm Bar (it shifts after each strike!).",
	3: "Use [SCROLL WHEEL] to switch Flat Spread / Bevel Edge / Profile Taper to sculpt the green outline."
}


func _ready() -> void:
	training_logger = TrainingLoggerScript.new()

	if OS.get_name() != "Web":
		var err: int = udp.connect_to_host("127.0.0.1", 8765)
		connected = (err == OK)


func query_telemetry(sim: BilletSim3D) -> Dictionary:
	var avg_t: float = 0.0
	var asym: float = 0.0

	for i: int in range(BilletSim3D.N):
		avg_t += sim.thickness[i]
		asym += absf(sim.width_left[i] - sim.width_right[i]) / maxf(
			1.0,
			sim.width_left[i] + sim.width_right[i]
		)

	avg_t /= float(BilletSim3D.N)
	asym /= float(BilletSim3D.N)

	var var_t: float = 0.0

	for i: int in range(BilletSim3D.N):
		var_t += pow(sim.thickness[i] - avg_t, 2.0)

	var_t = sqrt(
		var_t / float(BilletSim3D.N)
	) / maxf(1.0, avg_t)

	var features: Array[float] = [
		clampf(sim.temp_surface / 1300.0, 0.0, 1.0),
		clampf(absf(sim.temp_surface - sim.temp_core) / 250.0, 0.0, 1.0),
		clampf(sim.carbon / 1.5, 0.0, 1.0),
		clampf(avg_t / 12.0, 0.0, 1.0),
		clampf(var_t, 0.0, 1.0),
		clampf(asym, 0.0, 1.0),
		clampf(
			float(sim.cold_hits) / maxf(
				1.0,
				float(sim.total_hits)
			),
			0.0,
			1.0
		),
		clampf(absf(sim.side_bias) / 12.0, 0.0, 1.0)
	]

	# Stage 1: capture telemetry and real forging outcomes.
	if training_logger != null:
		if not sim.quenched:
			training_logger.capture_pre_quench_state(
				sim,
				features
			)

		if sim.quenched and not _was_quenched:
			training_logger.record_quench_outcome(sim)

		if sim.tempered and not _was_tempered:
			training_logger.record_temper_outcome(sim)

		training_logger.record_telemetry(
			sim,
			features
		)

	_was_quenched = sim.quenched
	_was_tempered = sim.tempered

	# Existing UDP connection to the Python AI backend.
	if connected and OS.get_name() != "Web":
		var msg: String = JSON.stringify({
			"features": features
		})

		udp.put_packet(msg.to_utf8_buffer())

		while udp.get_available_packet_count() > 0:
			var raw: String = udp.get_packet().get_string_from_utf8()
			var parsed: Variant = JSON.parse_string(raw)

			if typeof(parsed) == TYPE_DICTIONARY:
				var pdict: Dictionary = parsed as Dictionary

				backend_label = str(
					pdict.get("device", "Intel OpenVINO")
				)

				latest_prediction["crack_risk"] = float(
					pdict.get("crack_risk", 0.08)
				)

				latest_prediction["hrc_potential"] = float(
					pdict.get("hrc_potential", 58.0)
				)

				var code: int = int(
					pdict.get("coach_code", 0)
				)

				latest_prediction["advice"] = str(
					ADVICE_MAP.get(code, ADVICE_MAP[0])
				)

	else:
		# Existing fallback prediction. This is not a trained model.
		var risk: float = clampf(
			features[1] * 0.45
			+ features[4] * 0.35
			+ features[6] * 0.6,
			0.02,
			0.98
		)

		latest_prediction["crack_risk"] = snappedf(
			risk,
			0.01
		)

		latest_prediction["hrc_potential"] = snappedf(
			28.0 + features[2] * 38.0,
			0.5
		)

		var code: int = 0 if risk > 0.45 else (
			2 if sim.station == "anvil" and sim.flow_combo < 2 else (
				3 if sim.station == "anvil" else 1
			)
		)

		latest_prediction["advice"] = str(
			ADVICE_MAP[code]
		)

	return latest_prediction


func get_training_log_path() -> String:
	if training_logger == null:
		return ""

	return training_logger.get_log_path()
