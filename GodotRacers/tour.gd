extends Node
const TITLES := ["Beacon Island", "Pinecrest Mills", "Bay Walk", "Sunset Pier", "Sunberry Grid"]
const REGIONS := [0, 1, 2, 0, 0]
const SECONDS := 3.0
var cue := AudioStreamPlayer.new()
var beds: Array[AudioStreamPlayer] = []
var time := 0.0
var beach := false
const BEACH_TITLES := ["Castaway Cove", "Palm Rapids", "Shipwreck Reef", "Octopus Alley", "Starting Grid"]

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
		match index:
			0:
				# Follow the submerged bend past the coral beds and the wreck.
				var height: float = track.sea_level + 6.0
				eye = Vector3(-115,height,344).lerp(Vector3(-94,height,325),u)
				focus = Vector3(-130,-12,239)
			1:
				eye = Vector3(-95,17,159).lerp(Vector3(-109,12,143),u)
				focus = Vector3(-151,9,92)
			2:
				# Descend to the break in the hull above the racing line.
				eye = Vector3(-209,-24,248).lerp(Vector3(-220,-28,236),u)
				focus = Vector3(-232,-27,203)
			3:
				eye = Vector3(-217,-24,134).lerp(Vector3(-211,-22,141),u)
				focus = Vector3(-211,-21.6,163)
			_:
				eye = Vector3(-4.7,3.55,-36.8).lerp(Vector3(-1.3,2.4,-40.4),u)
				focus = Vector3(0.6,1.98,-54)
		camera.fov = [51,42,41,51,31][index]
		camera.position = eye
		camera.look_at(focus)
		if index == 0:
			camera.position -= camera.basis.x * 6.0
			camera.rotate_y(deg_to_rad(-5.0))
			camera.rotate_object_local(Vector3.RIGHT,deg_to_rad(-10.0))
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
