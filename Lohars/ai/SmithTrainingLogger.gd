
class_name SmithTrainingLogger
extends RefCounted

const DATA_DIRECTORY: String = "user://ai_training"
const LOG_PATH: String = DATA_DIRECTORY + "/forge_training.csv"
const TELEMETRY_INTERVAL_MS: int = 1000

const CSV_COLUMNS = [
	"session_id",
	"timestamp_utc",
	"event",
	"station",
	"steel_key",
	"blueprint_key",
	"surface_temp_c",
	"core_temp_c",
	"carbon_fraction",
	"average_thickness_mm",
	"thickness_variation_norm",
	"asymmetry_norm",
	"cold_hit_ratio",
	"side_bias_norm",
	"feature_0_surface_temp_norm",
	"feature_1_temp_gradient_norm",
	"feature_2_carbon_norm",
	"feature_3_average_thickness_norm",
	"feature_4_thickness_variation_norm",
	"feature_5_asymmetry_norm",
	"feature_6_cold_hit_ratio",
	"feature_7_side_bias_norm",
	"total_hits",
	"cold_hits",
	"layers",
	"normalized_count",
	"quench_medium",
	"label_cracked",
	"label_hrc_after_quench",
	"temper_temp_c",
	"label_final_hrc",
	"warp_mm",
	"quench_risk"
]

var session_id: String = ""
var last_telemetry_time_ms: int = -1
var last_pre_quench_sample: Dictionary = {}
var last_quench_hrc: float = -1.0
var last_quench_cracked: int = -1
var rows_written: int = 0


func _init() -> void:
	_start_session()
	_ensure_log_directory()


func _start_session() -> void:
	session_id = "%s_%s" % [
		str(Time.get_unix_time_from_system()),
		str(Time.get_ticks_usec())
	]

	last_telemetry_time_ms = -1
	last_pre_quench_sample.clear()
	last_quench_hrc = -1.0
	last_quench_cracked = -1


func capture_pre_quench_state(
	sim: BilletSim3D,
	features: Array[float]
) -> void:

	if sim.quenched or features.size() != 8:
		return

	last_pre_quench_sample = _build_row(
		sim,
		features,
		"pre_quench_snapshot"
	)


func record_telemetry(
	sim: BilletSim3D,
	features: Array[float]
) -> void:

	if features.size() != 8 or not sim.ingot_cast_complete:
		return

	var now_ms: int = Time.get_ticks_msec()

	if (
		last_telemetry_time_ms >= 0
		and now_ms - last_telemetry_time_ms < TELEMETRY_INTERVAL_MS
	):
		return

	last_telemetry_time_ms = now_ms

	_append_row(
		_build_row(sim, features, "telemetry")
	)


func record_quench_outcome(sim: BilletSim3D) -> void:
	if last_pre_quench_sample.is_empty():
		push_warning(
			"SmithTrainingLogger: No pre-quench sample was captured; quench outcome was not logged."
		)
		return

	var row: Dictionary = last_pre_quench_sample.duplicate(true)
	var cracked: int = 1 if sim.ruined else 0

	row["timestamp_utc"] = Time.get_datetime_string_from_system(true)
	row["event"] = "quench_outcome"
	row["quench_medium"] = sim.quench_medium
	row["label_cracked"] = cracked
	row["label_hrc_after_quench"] = sim.hrc_hardness
	row["warp_mm"] = sim.warp_mm
	row["quench_risk"] = sim.quench_risk_last

	last_quench_hrc = sim.hrc_hardness
	last_quench_cracked = cracked

	_append_row(row)


func record_temper_outcome(sim: BilletSim3D) -> void:
	if last_pre_quench_sample.is_empty() or not sim.tempered:
		return

	var row: Dictionary = last_pre_quench_sample.duplicate(true)

	row["timestamp_utc"] = Time.get_datetime_string_from_system(true)
	row["event"] = "temper_outcome"
	row["quench_medium"] = sim.quench_medium
	row["label_cracked"] = last_quench_cracked
	row["label_hrc_after_quench"] = last_quench_hrc
	row["temper_temp_c"] = sim.temper_c
	row["label_final_hrc"] = sim.hrc_hardness
	row["warp_mm"] = sim.warp_mm
	row["quench_risk"] = sim.quench_risk_last

	_append_row(row)


func get_log_path() -> String:
	return ProjectSettings.globalize_path(LOG_PATH)


func _build_row(
	sim: BilletSim3D,
	features: Array[float],
	event_name: String
) -> Dictionary:

	var row: Dictionary = {}

	for column: String in CSV_COLUMNS:
		row[column] = ""

	var average_thickness: float = 0.0
	var asymmetry: float = 0.0

	for i: int in range(BilletSim3D.N):
		average_thickness += sim.thickness[i]

		asymmetry += absf(
			sim.width_left[i] - sim.width_right[i]
		) / maxf(
			1.0,
			sim.width_left[i] + sim.width_right[i]
		)

	average_thickness /= float(BilletSim3D.N)
	asymmetry /= float(BilletSim3D.N)

	var thickness_variation: float = 0.0

	for i: int in range(BilletSim3D.N):
		thickness_variation += pow(
			sim.thickness[i] - average_thickness,
			2.0
		)

	thickness_variation = sqrt(
		thickness_variation / float(BilletSim3D.N)
	) / maxf(1.0, average_thickness)

	var cold_hit_ratio: float = clampf(
		float(sim.cold_hits) / maxf(
			1.0,
			float(sim.total_hits)
		),
		0.0,
		1.0
	)

	row["session_id"] = session_id
	row["timestamp_utc"] = Time.get_datetime_string_from_system(true)
	row["event"] = event_name
	row["station"] = sim.station
	row["steel_key"] = sim.steel_key
	row["blueprint_key"] = sim.blueprint_key

	row["surface_temp_c"] = sim.temp_surface
	row["core_temp_c"] = sim.temp_core
	row["carbon_fraction"] = sim.carbon
	row["average_thickness_mm"] = average_thickness
	row["thickness_variation_norm"] = thickness_variation
	row["asymmetry_norm"] = asymmetry
	row["cold_hit_ratio"] = cold_hit_ratio
	row["side_bias_norm"] = clampf(
		absf(sim.side_bias) / 12.0,
		0.0,
		1.0
	)

	row["feature_0_surface_temp_norm"] = features[0]
	row["feature_1_temp_gradient_norm"] = features[1]
	row["feature_2_carbon_norm"] = features[2]
	row["feature_3_average_thickness_norm"] = features[3]
	row["feature_4_thickness_variation_norm"] = features[4]
	row["feature_5_asymmetry_norm"] = features[5]
	row["feature_6_cold_hit_ratio"] = features[6]
	row["feature_7_side_bias_norm"] = features[7]

	row["total_hits"] = sim.total_hits
	row["cold_hits"] = sim.cold_hits
	row["layers"] = sim.layers
	row["normalized_count"] = sim.normalized_count

	return row


func _ensure_log_directory() -> void:
	var absolute_directory: String = ProjectSettings.globalize_path(
		DATA_DIRECTORY
	)

	var error: Error = DirAccess.make_dir_recursive_absolute(
		absolute_directory
	)

	if error != OK and error != ERR_ALREADY_EXISTS:
		push_error(
			"SmithTrainingLogger: Could not create training data directory: "
			+ absolute_directory
		)


func _append_row(row: Dictionary) -> void:
	_ensure_log_directory()

	var file: FileAccess = null

	if FileAccess.file_exists(LOG_PATH):
		file = FileAccess.open(
			LOG_PATH,
			FileAccess.READ_WRITE
		)
	else:
		file = FileAccess.open(
			LOG_PATH,
			FileAccess.WRITE
		)

	if file == null:
		push_error(
			"SmithTrainingLogger: Could not open training CSV. Error: %s"
			% error_string(FileAccess.get_open_error())
		)
		return

	if file.get_length() == 0:
		file.store_csv_line(PackedStringArray(CSV_COLUMNS))
	else:
		file.seek_end()

	var values: PackedStringArray = PackedStringArray()

	for column: String in CSV_COLUMNS:
		values.append(str(row.get(column, "")))

	if not file.store_csv_line(values):
		push_error(
			"SmithTrainingLogger: Failed to write a CSV row."
		)
	else:
		rows_written += 1

	file.flush()
	file.close()
