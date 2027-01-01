extends Node
const TITLES := ["Beacon Island", "Pinecrest Mills", "Bay Walk", "Sunset Pier", "Sunberry Grid"]
const REGIONS := [0, 1, 2, 0, 0]
const SECONDS := 3.0
var cue := AudioStreamPlayer.new()
var beds: Array[AudioStreamPlayer] = []
var time := 0.0
var beach := false
const BEACH_TITLES := ["Castaway Cove", "Palm Rapids", "Shipwreck Reef", "Octopus Alley", "Starting Grid"]

# Shot Studio first frames, in world space. Keep the lens fixed during each move.
const BEACH_FOV := [47.0, 31.200002670288086, 41.0, 51.0, 41.79999542236328]
const BEACH_OPENINGS := [
	Transform3D(
		Vector3(0.9431865215301514, 0.0, 0.3322637975215912),
		Vector3(0.07324828952550888, 0.9753977656364441, -0.20792755484580994),
		Vector3(-0.324089378118515, 0.2204522043466568, 0.9199820160865784),
		Vector3(-159.94564819335938, -7.177786827087402, 364.5482482910156)),
	Transform3D(
		Vector3(0.464678555727005, 0.0, -0.8854794502258301),
		Vector3(-0.1255798041820526, 0.989892303943634, -0.06590129435062408),
		Vector3(0.8765292763710022, 0.1418212503194809, 0.4599817395210266),
		Vector3(-20.036287307739258, 17.004852294921875, 176.4006805419922)),
	Transform3D(
		Vector3(0.9883525371551514, 0.0, 0.1521816849708557),
		Vector3(0.019844092428684235, 0.9914618134498596, -0.12887857854366302),
		Vector3(-0.15088233351707458, 0.13039737939834595, 0.9799137711524963),
		Vector3(-233.00860595703125, -20.84612464904785, 286.52435302734375)),
	Transform3D(
		Vector3(-0.26576924324035645, 0.0, 0.9640367031097412),
		Vector3(-0.1544305682182312, 0.9870859384536743, -0.042573995888233185),
		Vector3(-0.9515870809555054, -0.1601915806531906, -0.2623370885848999),
		Vector3(-248.67623901367188, -26.401525497436523, 159.6095733642578)),
	Transform3D(
		Vector3(0.9694686532020569, 0.0, -0.24521532654762268),
		Vector3(-0.0057495771907269955, 0.9997251033782959, -0.02273118495941162),
		Vector3(0.2451479136943817, 0.023447055369615555, 0.9692021608352661),
		Vector3(6.088560581207275, 4.550472259521484, -34.550777435302734)),
]
# Camera-local travel in metres and distance to the initial point of interest.
const BEACH_TRAVEL := [Vector3(6, 2, -11), Vector3(-9, 0, -12), Vector3(4, -1, -8), Vector3(-3, 0, -3), Vector3(-3, -0.5, -3)]
const BEACH_DEPTH := [85, 125, 65, 36, 24]

var legacy := ""
const CITY := ["Central Avenue","Mountain Pass","The Underpass","Old Town","Starting Grid"]
const CHESS := ["Opening Move","The Chessboard","Wall Ride","Hedge Bend","Starting Grid"]

func titles() -> Array:
	if legacy == "city": return CITY
	if legacy == "chess": return CHESS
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
		if legacy != "": weight = float(i == (1 if legacy=="chess" else 2))
		bed.volume_linear = lerpf(bed.volume_linear, 0.085*weight, 1-exp(-delta*3))

func shot(camera: Camera3D, track):
	var index := mini(titles().size()-1, int(time/SECONDS))
	var u := clampf(time/SECONDS-index,0,1)
	var eye: Vector3
	var focus: Vector3
	if legacy!="":
		var city := legacy=="city"
		var targets := [52,247,371,663,0] if city else [72,202,450,879,0]
		var t:float = float(targets[index])/track.sample_count
		var point:Vector3 = track.sample(t)
		var heading:Vector3 = (track.sample(t+.007)-track.sample(t-.007)).slide(Vector3.UP).normalized()
		var right := heading.cross(Vector3.UP)
		camera.near = .05
		camera.far = 4000
		camera.fov = 52
		eye = point-heading*(42-13*u)+Vector3.UP*(19-4*u)+right*(8-11*u)
		focus = point+heading*10
		if index==2 and city:
			eye = track.sample((355.+u*17)/track.sample_count)+Vector3.UP*3.2
			focus = track.sample((378.+u*17)/track.sample_count)+Vector3.UP*1.7
		if index==3 and not city:
			eye = track.sample((815.+u*17)/track.sample_count)+Vector3.UP*12
			focus = track.sample((849.+u*17)/track.sample_count)+Vector3.UP*2
		if index==2 and not city:
			eye = point+Vector3(-32+36*u,-17,-90)
			focus = point-Vector3.UP*24
		if index==4:
			eye = point+heading*(12-3*u)+Vector3.UP*4+right*(3-5*u)
			focus = point-heading*8+Vector3.UP
		camera.position=eye
		camera.look_at(focus)
		return
	if beach:
		var start: Transform3D = BEACH_OPENINGS[index]
		camera.transform = start
		camera.fov = BEACH_FOV[index]
		camera.near = 0.05
		camera.far = 4000.0
		if u > 0.0:
			camera.position += start.basis * BEACH_TRAVEL[index] * u
			camera.look_at(start.origin - start.basis.z * BEACH_DEPTH[index])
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
