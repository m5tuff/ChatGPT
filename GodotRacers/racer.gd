extends RefCounted
const CRUISE := 26.0
const BOOST_SPEED := 38.0
var progress_m := 0.0
var lateral := 0.0
var heading := Vector3.FORWARD
var speed := 0.0
var charge := 0.0
var boost := 0.0
const HOP := 0.25
const DRIFT_RATE := 0.465
const DRIFT_REWARDS := [0.0, 0.9, 1.3, 1.7]
var launch_start := 0.0
var rubber_down := false
const SPIN_TIME := 0.5
var spin := 0.0
var spin_duration := SPIN_TIME
var air := 0.0
var space_down := false
var drift_side := 0.0
var slip := 0.0
var drift := false
const Original = preload("res://original_handling.gd")
var original: Original

func set_experimental(enabled: bool):
	if enabled == (original != null): return
	original = Original.new() if enabled else null
	# Keep the current hop, speed and boost. Don't award a drift on switching.
	drift = false
	slip = 0
	charge = 0
	drift_side = 0

const RESPAWN := 0.5
var lost := 0.0
var damage := 0.0
var impact_speed := 0.0
const DASH_SPEED := 48.0
var dash_left := 0.0

func dash():
	dash_left = 0.5
	speed = DASH_SPEED
	boost = maxf(boost,dash_left)


func hit():
	if damage > 0: return
	if original: original.reset()
	damage = 2.0
	dash_left = 0
	speed *= 0.5
	impact_speed = speed
	boost = 0
	charge = 0
	drift = false
	slip = 0
	air = 0
	steer = 0
	car.reset_bonk()

var wall_cooldown := 0.0
var steer := 0.0
var car: Node3D
var human: bool

func _init(game=null, index: int=0, meters: float=0, lane: float=0):
	if game == null: return
	set_experimental(game.ui.experimental.button_pressed)
	car = game.cars[index]
	human = index == 0
	progress_m = meters
	lateral = lane
	game.place(car, meters, lane, 0)
	heading = game.forward(meters/game.track.length).slide(Vector3.UP).normalized()

func update_launch(game, before: float, gas: bool):
	if before >= 0: return
	if not gas:
		launch_start = 0.0
	elif launch_start == 0.0:
		launch_start = -before
	if game.elapsed < 0: return
	# Ignore accumulated tick error at the original strict upper boundary.
	if original and is_equal_approx(launch_start,2.2): launch_start = 2.2
	if launch_start > (2.2 if original else 2.00001):
		spin_duration = 1.0 if original else SPIN_TIME
		spin = spin_duration
		if game.ui.sound: game.engine.spin_out(human)
	elif launch_start > 1.00001 and (not original or launch_start < 2.2):
		if original:
			boost = launch_start
		else:
			boost = 1.45
			speed = 19.0

static func tier(value: float) -> int:
	if value >= 1.0: return 3
	if value >= 0.66: return 2
	if value >= 0.32: return 1
	return 0

func update_slide(game, dt: float, held: bool):
	if held and not space_down and air <= 0 and speed > 0.1:
		air = HOP
		if human and game.ui.sound: game.engine.bounce(true)
		drift_side = signf(steer)
	space_down = held
	if air > 0:
		if drift_side == 0: drift_side = signf(steer)
		air -= dt
		if air < 0.00001:
			air = 0
			car.land_glitter()
			if human and game.ui.sound: game.engine.bounce(false)
			drift = held and drift_side != 0 and speed > 0.1
	if drift and (not held or speed <= 0.1):
		drift = false
		var stage := tier(charge)
		if stage > 0:
			boost = maxf(boost, DRIFT_REWARDS[stage])
			if human: game.beep(1300)
		charge = 0
	var target := 0.0
	if drift:
		charge = minf(1, charge + dt * DRIFT_RATE)
		target = drift_side * (0.39 + 0.25 * steer * drift_side)
	slip = lerpf(slip, target, 1.0 - exp(-6.0 * dt))


func drive(game, before: float, dt: float, turn: float, gas: bool, brake: bool, slide: bool):
	var track = game.track
	if lost > 0:
		space_down = slide
		lost = maxf(0,lost-dt)
		if lost < 0.00001:
			lost = 0
			# progress_m already contains the closest road projection, unwrapped
			# for the current lap. Never return to a checkpoint on a prior lap.
			lateral = 0
			heading = game.forward(progress_m/track.length) if game.wall_ride else game.forward(progress_m/track.length).slide(Vector3.UP).normalized()
			game.place(car,progress_m,0,0)
			car.reset_physics_interpolation()
		return
	if damage > 0:
		speed = impact_speed * maxf(0,damage-1.0)
		if speed != 0: move(game,dt,progress_m/track.length)
		damage = maxf(0,damage-dt)
		speed = impact_speed * maxf(0,damage-1.0)
		space_down = slide
		if damage < 0.00001:
			damage = 0
			heading = game.forward(progress_m/track.length) if game.wall_ride else game.forward(progress_m/track.length).slide(Vector3.UP).normalized()
			car.land_glitter()
		return
	steer = turn
	update_launch(game, before, gas)
	if game.elapsed >= 0:
		wall_cooldown = maxf(0,wall_cooldown-dt)
		boost = maxf(0,boost-dt)
		if spin > 0:
			spin = maxf(0, spin - dt)
			if spin < 0.00001: spin = 0
			speed = 0
			return
		var t:float = progress_m/track.length
		if original:
			original.advance(self,game,dt,gas,brake,slide)
		else:
			drive_classic(game,dt,gas,brake,slide,lateral > -track.half_width(t)+1.0 and lateral < track.right_width(t)-1.0,track.surface_up(car.position,t) if game.wall_ride else Vector3.UP)
		move(game,dt,t)
		if original and lost <= 0 and not game.wall_ride: original.follow_ground(self,game,dt)
		if dash_left > 0:
			dash_left -= dt
			if dash_left < 0.00001:
				dash_left = 0
				speed = minf(speed,BOOST_SPEED if boost > 0.00001 else CRUISE)

func move(game,dt:float,t:float):
	var track = game.track
	if game.wall_ride:
		move_on_ribbon(track,dt,t)
		return
	var velocity := heading * speed
	if original: velocity += heading.cross(Vector3.UP)*original.sideways
	var next: Vector3 = car.position + velocity * dt
	var length_m:float = track.length
	var offset:float = track.progress_near(next,progress_m)
	var fraction := offset / length_m
	var safe: Vector3 = track.constrain(next,fraction,0.85)
	var normal := next-safe
	if normal.length_squared() > 0.0000001:
		if damage <= 0:
			var side := 1.0 if normal.dot(game.forward(fraction).cross(Vector3.UP)) >= 0 else -1.0
			glance(normal.normalized()*side,side,dt)
			if original: original.sideways = 0
		next = safe
		offset = track.progress_near(next,progress_m)
		fraction = offset/length_m
	# Unwrap only after the actual contact point is known.
	# The nearest shoreline can jump between bends across the bay.
	var branch: float = track.bridge_fraction(next)
	if branch >= 0: offset = branch*length_m
	progress_m += wrapf(offset - progress_m, -length_m/2, length_m/2)
	var right: Vector3 = game.forward(fraction).cross(Vector3.UP).normalized()
	next.y = track.surface_y(next,fraction)
	lateral = (next - track.sample(fraction)).dot(right)
	car.position = next
	if air <= 0 and track.is_water(next,fraction):
		if original: original.reset()
		lost = RESPAWN
		speed = 0
		steer = 0
		boost = 0
		dash_left = 0
		damage = 0
		charge = 0
		drift = false
		slip = 0
		wall_cooldown = 0
		car.reset_bonk()
		return
	if damage > 0: return
	for index in track.pads.size():
		var pad: float = track.pads[index]
		var center:float = (floor(t)+pad)*track.length
		if t*track.length < center and progress_m>=center and track.pad_hit(index,lateral):
			boost = maxf(boost,1.4)
			if human: game.beep(1050)

# Parallel transport across the rotating road normal. Steering stays relative
# to the kart even when the path points vertically up or down the chess wall.
func move_on_ribbon(track,dt:float,t:float):
	var up: Vector3 = track.surface_up(car.position,t)
	var velocity := heading*speed
	if original: velocity += heading.cross(up)*original.sideways
	var next := car.position+velocity*dt
	var offset: float = track.progress_near(next,progress_m)
	var fraction: float = offset/track.length
	var normal: Vector3 = track.surface_up(next,fraction)
	heading = (Quaternion(up,normal)*heading).slide(normal).normalized()
	var right: Vector3 = track.right_at(fraction)
	var lane: float = (next-track.sample(fraction)).dot(right)
	lateral = track.safe_lane(fraction,lane,.85)
	if absf(lateral-lane)>.001 and damage<=0:
		if track.key=="canyon":
			right = track.barrier_right(fraction,signf(lane-lateral))
		glance(right,signf(lane-lateral),dt,normal)
		if original: original.sideways = 0
	progress_m += wrapf(offset-progress_m,-track.length*.5,track.length*.5)
	car.position = track.contact(fraction,lateral)

func glance(right: Vector3, side: float, dt: float, up:=Vector3.UP):
	# A wall only corrects outward motion. Stop steering as soon as the
	# wheels clear the edge. Respect reverse gear and wrong-way driving.
	var outward := right*side
	if heading.dot(outward)*speed <= 0: return
	var along := up.cross(right)
	if wall_cooldown <= 0:
		speed *= 0.92
		car.bonk(side if heading.dot(along) >= 0 else -side)
	wall_cooldown = 0.45
	if heading.dot(along) < -0.001: along = -along
	var target := (along-outward*signf(speed)*tan(deg_to_rad(5))).normalized()
	var angle := heading.signed_angle_to(target,up)
	var turn := minf(absf(angle),dt*4.8)
	if absf(angle)-turn < deg_to_rad(5): turn = absf(angle)
	heading = heading.rotated(up,signf(angle)*turn).normalized()


func drive_classic(game,dt:float,gas:bool,brake:bool,slide:bool,away_from_edge := true, up := Vector3.UP):
	update_slide(game, dt, slide)
	var goal := BOOST_SPEED if boost>0 else (CRUISE if gas else 0.0)
	if dash_left > 0:
		goal = DASH_SPEED
	elif brake:
		# Stop before engaging reverse. Cancel boost so releasing the
		# brake cannot launch the kart forward again.
		boost = 0.0
		goal = 0.0 if speed>0 or gas else -7.0
	speed = move_toward(speed,goal,dt*(38 if brake or boost>0 else (14 if gas else 8)))
	# Steering changes world heading. The spline measures progress and wall clearance only.
	var turn_rate := (clampf(speed * 0.14, -1.85, 1.85) if away_from_edge else signf(speed) * 1.85)
	var steering := steer
	if drift and steer * drift_side < 0:
		# Countersteering opens the arc without switching drift sides.
		steering = drift_side * 0.18
	heading = heading.rotated(up, -steering * turn_rate * dt).normalized()
