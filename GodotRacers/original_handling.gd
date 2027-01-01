extends RefCounted
## Planar adaptation of GodotKart's Racer.gd. Scale distances and speeds
## together so the 14-unit kart keeps its timing on the 26-unit circuit.
const SCALE := 26.0 / 14.0
const TOP := 14.0 * SCALE
const TURN := PI / 3.0
const GRIP := 30.0 * SCALE
const HOP := 2.0 * 2.5 / 20.0
const PEAK := 2.5 * 2.5 / (2.0 * 20.0) * SCALE
var grade := 0.0
var sideways := 0.0
var window := 0.0
var drift_time := 0.0
var drift_input := 0.0
var previous_offset := 0.0

func reset():
	grade = 0.0
	sideways = 0
	window = 0
	drift_time = 0
	drift_input = 0
	previous_offset = 0

func advance(r, game, dt: float, gas: bool, brake: bool, held: bool):
	# Sand is the accessible soft shoulder here. Keep the wooden deck fast.
	var track = game.track
	var t: float = r.progress_m/track.length
	var index: float = fposmod(t,1.0)*track.sample_count
	var rough: bool = index >= 1382 and index < 1542 and r.lateral > maxf(12.3,track.right_width(t)) and not track.on_bridge(r.car.position)
	var up: Vector3 = track.surface_up(r.car.position,t) if game.wall_ride else Vector3.UP
	drive_surface(r,dt,gas,brake,held,up,rough,game.engine.bounce if r.human and game.ui.sound else Callable(),game.beep.bind(1300) if r.human else Callable())

func drive_surface(r, dt: float, gas: bool, brake: bool, held: bool, up: Vector3, rough: bool, bounce: Callable, reward: Callable):
	var old_offset: float = r.slip
	var velocity: Vector3 = r.heading*r.speed + r.heading.cross(up)*sideways
	var steering: float = r.steer
	if r.drift:
		steering = r.drift_side * maxf(0.2, steering*r.drift_side)
	var turn_rate := TURN * (1.2 if r.boost > 0 else 1.0) * (1.2 if r.drift and r.air <= 0 else 1.0)
	var yaw := steering * turn_rate * dt if velocity.length_squared() > 0.000001 or r.air > 0 else 0.0
	# Original offset feedback at 60 Hz, independent of physics tick rate.
	yaw += (old_offset - previous_offset) * (25.0/60.0)
	previous_offset = old_offset
	_slide(r,dt,held,bounce,reward)
	# The visual chassis faces into the bend. Its travel axis trails by slip.
	r.heading = r.heading.rotated(up, r.slip-old_offset-yaw).normalized()
	r.speed = velocity.dot(r.heading)
	sideways = velocity.dot(r.heading.cross(up))
	# Rotate freely in flight without redirecting momentum until touchdown.
	if r.air > 0: return
	sideways = move_toward(sideways, 0.0, GRIP*dt)
	if rough and (gas or r.boost > 0 or (brake and r.speed < 0)):
		r.speed /= pow(1.06,60.0*dt)
	if r.dash_left > 0:
		r.speed = r.DASH_SPEED
	elif brake and not gas:
		r.boost = 0
		if r.speed > 0.01:
			r.speed = move_toward(r.speed, 0.0, 20.0*SCALE*dt)
		else:
			r.speed = move_toward(r.speed, -3.0*SCALE, 3.0*SCALE*dt)
	elif gas or r.boost > 0:
		var boosted: bool = r.boost > 0
		r.speed = move_toward(r.speed, TOP*(1.4 if boosted else 1.0), (10.0 if boosted else 5.0)*SCALE*dt)
	else:
		r.speed = move_toward(r.speed, 0.0, (24.0 if rough else 3.0)*SCALE*dt)

func _slide(r, dt: float, held: bool, bounce: Callable, reward: Callable):
	if held and not r.space_down and r.air <= 0:
		r.air = HOP
		window = 0.5
		if bounce.is_valid(): bounce.call(true)
	r.space_down = held
	if r.air > 0:
		r.air -= dt
		if r.air < 0.00001:
			r.air = 0
			r.car.land_glitter()
			if bounce.is_valid(): bounce.call(false)
	var fast: bool = r.speed >= TOP * 0.4 * (1.4 if r.boost > 0 else 1.0)
	if window > 0 and held and fast and r.steer != 0 and not r.drift:
		r.drift = true
		r.drift_side = signf(r.steer)
		drift_input = 1.0
	window = maxf(0, window-dt) if held else 0.0
	if r.drift and (not held or not fast):
		if fast and r.boost <= 0 and drift_time > 1.5:
			r.boost = 2.0 if drift_time > 4.0 else 0.8
			if reward.is_valid(): reward.call()
		r.drift = false
		drift_time = 0
		r.charge = 0
	var target := 0.0
	if r.drift:
		drift_input = move_toward(drift_input, clampf(r.steer*r.drift_side,5.0/180.0,1.0),4.0*dt)
		target = r.drift_side * deg_to_rad(30.0) * (1.0+drift_input)
		drift_time += dt
		# Map the original spark and reward timings to the shared HUD.
		if drift_time <= 0.6:
			r.charge = 0.319*drift_time/0.6
		elif drift_time <= 1.5:
			r.charge = remap(drift_time,0.6,1.5,0.32,0.659)
		else:
			r.charge = minf(1.0,remap(drift_time,1.5,4.0,0.66,1.0))
	r.slip = lerpf(r.slip,target,minf(1.0,PI*dt))

# The circuit exposes sampled elevations instead of physics colliders.
# Blend the current and predicted slopes, following the original 10% at 60 Hz.
func follow_ground(r, game, dt: float):
	var track = game.track
	var t: float = r.progress_m/track.length
	var along: Vector3 = game.forward(t)
	var future: float = t + r.speed*r.heading.dot(along)*dt/track.length
	var slope := 0.0
	var index: float = fposmod(t,1.0)*track.sample_count
	if index >= 1382 and index <= 1664:
		var center: Vector3 = r.car.position + r.heading*r.speed*dt*0.5
		var step: float = r.heading.dot(along)/track.length
		slope = (track.surface_y(center+r.heading,t+step)-track.surface_y(center-r.heading,t-step))*0.5
	else:
		var tangent: Vector3 = along.slerp(game.forward(future),0.5)
		slope = tangent.y*r.heading.dot(tangent)/tangent.slide(Vector3.UP).length()
	grade = lerpf(grade,slope,1.0-pow(0.9,dt*60.0))
