extends Node
const TITLES := ["Beacon Island", "Pinecrest Mills", "Bay Walk", "Sunset Pier", "Sunberry Grid"]
const REGIONS := [0, 1, 2, 0, 0]
const SECONDS := 3.0
var cue := AudioStreamPlayer.new()
var beds: Array[AudioStreamPlayer] = []
var time := 0.0
var beach := false
const BEACH_TITLES := ["Palm Rapids", "Shipwreck Reef", "Starting Grid"]

func titles() -> Array:
	return BEACH_TITLES if beach else TITLES

const Breeze = preload("res://breeze.gd")
var leaves: Breeze.Flyover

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
		if beach: weight = float(i == 0)
		bed.volume_linear = lerpf(bed.volume_linear, 0.085*weight, 1-exp(-delta*3))

func shot(camera: Camera3D, track, ui):
	var index := mini(titles().size()-1, int(time/SECONDS))
	var u := clampf(time/SECONDS-index,0,1)
	var eye: Vector3
	var focus: Vector3
	if beach:
		var t: float = [0.4,0.683,0.0][index]
		var along: Vector3 = (track.sample(t+0.006)-track.sample(t-0.006)).normalized()
		var right := along.cross(Vector3.UP).normalized()
		var center: Vector3 = track.sample(t)
		camera.fov = [56,52,47][index]
		if index == 2:
			eye = center+along*lerpf(18,9,u)+right*2+Vector3.UP*lerpf(5,2.4,u)
			focus = center-along*5+Vector3.UP*1.35
		else:
			var height := 34.0 if index == 0 else 5.0
			eye = center-along*lerpf(33,16,u)+right*(height if index==0 else -height)+Vector3.UP*height
			focus = track.sample(t+0.024)+Vector3.UP*(2 if index == 0 else 5)
		camera.position = eye
		camera.look_at(focus)
		ui.tour_title.text = "0%d   /   %s" % [index+1, BEACH_TITLES[index]]
		return
	match index:
		0:
			eye = Vector3(69,24,150).lerp(Vector3(85,19,151),u)
			focus = Vector3(149,6,179)
		1:
			eye = Vector3(92,33,-50).lerp(Vector3(104,28,-61),u)
			focus = Vector3(121,lerpf(25,22,u),-111)
		2:
			# Stay above the right carriageway and clear the median canopy.
			var t: float = (732+9*u)/track.sample_count
			var right: Vector3 = (track.sample(t+0.001)-track.sample(t-0.001)).cross(Vector3.UP).normalized()
			eye = track.sample(t)+right*5.2+Vector3.UP*lerpf(8.6,7.6,u)
			focus = track.sample(790.0/track.sample_count)+Vector3.UP*8.0
		3:
			# Follow the racing line toward the grid with the wheel on the right.
			eye = Vector3(-329,33,154).lerp(Vector3(-307,27,156),u)
			focus = Vector3(-248,11,182)
		_:
			eye = Vector3(21,4.35,168.35).lerp(Vector3(11,2,169),u)
			focus = Vector3(-2,2.77,171.42)
	camera.fov = [49,52,53,48,45][index]
	camera.position = eye
	camera.look_at(focus)
	if leaves: leaves.sweep(track, index, u*SECONDS)
	ui.tour_title.text = "0%d   /   %s" % [index+1, TITLES[index]]
