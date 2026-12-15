extends Node
## Continuous procedural ambience: fire roar and crackle, plus a faint wind outside.
var forge: Node
var player: AudioStreamPlayer
var pb: AudioStreamGeneratorPlayback
var brown: float = 0.0
var wind: float = 0.0
var crackle: float = 0.0
const RATE: float = 22050.0

func _ready() -> void:
	player = AudioStreamPlayer.new()
	var g: AudioStreamGenerator = AudioStreamGenerator.new()
	g.mix_rate = RATE
	g.buffer_length = 0.3
	player.stream = g
	player.volume_db = -14.0
	add_child(player)
	player.play()
	pb = player.get_stream_playback() as AudioStreamGeneratorPlayback

func _process(_d: float) -> void:
	if pb == null or forge == null:
		return
	var sim: BilletSim3D = forge.get("sim")
	var heat: float = clampf((sim.furnace_temp - 200.0) / 1200.0, 0.0, 1.0) if sim != null else 0.3
	var n: int = pb.get_frames_available()
	for i: int in range(n):
		brown = clampf(brown + (randf() * 2.0 - 1.0) * 0.06, -1.0, 1.0) * 0.995
		wind = lerpf(wind, (randf() * 2.0 - 1.0), 0.01)
		if randf() < 0.0009 + heat * 0.002:
			crackle = 0.55 + randf() * 0.4
		crackle *= 0.985
		var s: float = brown * (0.10 + heat * 0.3) + wind * 0.05 + (randf() * 2.0 - 1.0) * crackle * 0.22
		pb.push_frame(Vector2(s, s))
