extends RefCounted
## GodotKart chase rig. Follow the travel frame independently of chassis yaw.
const DISTANCE := 4.95
const HEIGHT := DISTANCE * 0.5
const AIM := DISTANCE * 0.4 / 1.1
const FOV := 65.0
const PORTRAIT_FOV := 85.0
var origin := Vector3.ZERO
var forward := Vector3.ZERO
var previous_up := Vector3.UP
var orbit := Vector2.ZERO
var spin := 0.0

func follow(cam: Camera3D, dt: float, pos: Vector3, heading: Vector3, up: Vector3, finished := false):
	var reset := forward == Vector3.ZERO or dt >= 1.0 or dt == 0
	if reset:
		origin = pos
		forward = heading
		orbit = Vector2.ZERO
		spin = 0
	else:
		# Match 0.4 position / 0.06 rotation weights at 60 Hz. Transport the
		# frame first so even fast loops have no roll lag or world-up flips.
		origin = origin.lerp(pos,1-pow(0.6,60*dt))
		forward = (Quaternion(previous_up,up)*forward).slide(up).normalized()
		forward = forward.rotated(up,forward.signed_angle_to(heading,up)*(1-pow(0.94,60*dt)))
	previous_up = up
	var input := Vector2(Input.get_axis("camera_right","camera_left"),Input.get_axis("camera_down","camera_up"))
	orbit = orbit.lerp(input*Vector2(PI/2,0.32),1-exp(-10*dt))
	if finished: spin += 0.5*dt
	var dir := forward.rotated(up,orbit.x+spin)
	if Input.is_action_pressed("camera_back"): dir = -dir
	var base := PORTRAIT_FOV if cam.fov>=80 else FOV
	var distance := DISTANCE/clampf(cam.fov/base,1.0,1.1)
	# Scale the old 1.1 back, 0.55 high, 0.4 aim point to the new model.
	var offset := (up*HEIGHT-dir*distance).rotated(dir.cross(up),-orbit.y)
	cam.position = origin+offset
	cam.look_at(origin+up*AIM,up)
