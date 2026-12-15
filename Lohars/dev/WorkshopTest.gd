extends Node3D
var ws: Workshop
var cam: Camera3D
func _ready() -> void:
	ws = Workshop.new()
	add_child(ws)
	ws.build()
	cam = Camera3D.new(); cam.fov = 55.0; cam.current = true
	add_child(cam)
	var v: Array = [Vector3(1.8, 1.9, 3.4), Vector3(1.8, 1.0, 0.0)]
	var st: String = OS.get_environment("ST")
	if st == "display": v = [Vector3(6.1, 1.5, 1.4), Vector3(6.1, 0.9, 0)]
	if st == "shape": v = [Vector3(1.2, 1.4, 0.8), Vector3(1.2, 0.85, 0)]
	if st == "left": v = [Vector3(-0.5, 1.9, 3.4), Vector3(-2.0, 1.0, 0.0)]
	cam.position = v[0]; cam.look_at(v[1])
	ws.display_spot.light_energy = 6.0
func _process(d: float) -> void:
	ws.update(d, 1100.0, 0.5, 80.0, 1300.0, 1500.0, 0.0, false, false)
