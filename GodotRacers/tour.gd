extends Node
const TITLES := ["Beacon Island", "Pinecrest Mills", "Bay Walk", "Sunset Pier", "Sunberry Grid"]
const REGIONS := [0, 1, 2, 0, 0]
const SECONDS := 4.0
var cue := AudioStreamPlayer.new()
var beds: Array[AudioStreamPlayer] = []
var time := 0.0

func _ready():
	cue.stream = preload("res://soundtrack/tour.ogg")
	cue.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE if OS.has_feature("web") else AudioServer.PLAYBACK_TYPE_STREAM
	cue.volume_db = -7.5
	add_child(cue)
	for sample in [preload("res://shore.ogg"), preload("res://grove.ogg"), preload("res://avenue.ogg")]:
		var bed := AudioStreamPlayer.new()
		sample.loop = true
		bed.stream = sample
		bed.playback_type = cue.playback_type
		bed.volume_db = -80
		add_child(bed)
		beds.append(bed)

func mix_region(delta: float, p: float, intro: bool, audible: bool):
	var sea := 1.0 - smoothstep(128, 200, p) + 0.56*smoothstep(1290, 1420, p)+0.44*smoothstep(1680,1780,p)
	var city := smoothstep(620, 684, p) - 0.56*smoothstep(1290,1420,p)-0.44*smoothstep(1680,1780,p)
	var weights := [sea, 1.0-sea-city, city]
	for i in beds.size():
		var bed := beds[i]
		if not audible:
			bed.stop()
			bed.volume_db = -80
			continue
		if not bed.playing: bed.play()
		var weight: float = weights[i]
		if intro: weight = float(REGIONS[mini(REGIONS.size()-1,int(time/SECONDS))] == i)
		bed.volume_linear = lerpf(bed.volume_linear, 0.085*weight, 1-exp(-delta*3))

func shot(camera: Camera3D, track, ui):
	var index := mini(TITLES.size()-1, int(time/SECONDS))
	var u := clampf(time/SECONDS-index,0,1)
	var eye: Vector3
	var focus: Vector3
	match index:
		0:
			eye = Vector3(66,24,150).lerp(Vector3(89,18,151),u)
			focus = Vector3(149,7,187)
		1:
			eye = Vector3(84,46,-46).lerp(Vector3(105,40,-54),u)
			focus = Vector3(117,22,-104)
		2:
			eye = track.sample((752+16*u)/track.sample_count)+Vector3.UP*5
			focus = track.sample(790.0/track.sample_count)+Vector3.UP*6
		3:
			# Pan seaward of the boardwalk, facing the wheel and skyline.
			eye = Vector3(-216,44,236).lerp(Vector3(-240,36,248),u)
			focus = Vector3(-262,14,198)
		_:
			eye = Vector3(19,5,164).lerp(Vector3(11,2,168),u)
			focus = Vector3(-2,3.8,170)
	camera.fov = [49,52,54,48,48][index]
	camera.position = eye
	camera.look_at(focus)
	ui.tour_title.text = "0%d   /   %s" % [index+1, TITLES[index]]
