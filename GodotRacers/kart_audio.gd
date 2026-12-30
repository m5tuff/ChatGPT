extends Node
## Seamless samples keep synthesis off the web audio thread.
var motor := AudioStreamPlayer.new()
var tires := AudioStreamPlayer.new()
var spin_sound := AudioStreamPlayer.new()
var suspension := AudioStreamPlayer.new()
var rpm := 0.0
var scrub := 0.0

func _ready():
	add_child(suspension)
	add_child(spin_sound)
	spin_sound.stream = preload("res://spin.wav")
	suspension.volume_db = -15
	setup(motor, preload("res://motor.wav"))
	setup(tires, preload("res://tire.wav"))

func setup(player: AudioStreamPlayer, sample: AudioStreamWAV):
	add_child(player)
	player.stream = sample
	player.volume_db = -80
	player.max_polyphony = 1

func active(enabled: bool):
	for player in [motor, tires]:
		if enabled and not player.playing:
			player.play()
		elif not enabled and player.playing:
			player.stop()
	if not enabled:
		suspension.stop()
		spin_sound.stop()
		rpm = 0
		scrub = 0

func drive(dt: float, speed: float, throttle: bool, charging: bool, boosting: bool, slide: float, time: float, experimental := false):
	var load_factor := minf(absf(speed) / 40.0, 1.0)
	var target := 0.72 * load_factor + (0.25 if throttle else 0.0)
	if charging:
		target = 0.94 + 0.055 * sin(time * 31.0)
	elif boosting:
		target = 1.0
	rpm = lerpf(rpm, target, 1.0 - exp(-dt * (10.0 if charging else 5.0)))
	motor.pitch_scale = 0.53 + 1.85 * rpm
	motor.volume_db = -28 + 6 * rpm + (5 if throttle or boosting else 0)
	scrub = lerpf(scrub, slide, 1.0 - exp(-dt * 14.0))
	if experimental: motor.volume_db += linear_to_db(0.5)
	tires.volume_db = linear_to_db(maxf(0.0001, scrub * 0.32))
	tires.pitch_scale = 0.84 + 0.27 * load_factor + sin(time * 19.0) * 0.03

func bounce(takeoff: bool):
	suspension.stream = preload("res://hop.wav") if takeoff else preload("res://land.wav")
	suspension.play()

func spin_out(human: bool):
	# Simultaneous failures share one cue. Prioritize the player's spin.
	if not human and spin_sound.playing: return
	spin_sound.volume_db = -6 if human else -13
	spin_sound.pitch_scale = 1.0 if human else 0.9
	spin_sound.play()
