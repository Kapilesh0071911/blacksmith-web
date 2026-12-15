extends Node
var game: Node
var f: int = 0
func _physics_process(_d: float) -> void:
	f += 1
	if f == 14:
		for n: Node in game.find_children("*", "MeshInstance3D", true, false):
			var m: MeshInstance3D = n as MeshInstance3D
			var p: Vector3 = m.global_position
			if m.visible and absf(p.x - 6.35) < 0.25 and p.y > 0.88 and p.y < 1.05 and absf(p.z) < 0.3:
				print("PROBE ", m.get_path(), " ", m.mesh, " ", p)
