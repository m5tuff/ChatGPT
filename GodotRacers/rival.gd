extends RefCounted
const Racer := preload("res://racer.gd")
## Pure pursuit controller. Only the shared racer simulation moves the kart.
# Sample throttle timing once per grid. Racer judges the hold at GO.
var press_at := randf_range(-2.4, -0.4)
var steering_error := 0.0
var releases := 0

func drive(game, i: int, before: float, dt: float):
	var r = game.racers[i+1]
	var length_m: float = game.track.length
	var ahead: float = (r.progress_m+9.0+i*0.7)/length_m
	var tangent: Vector3 = game.forward(ahead)
	var exit_dir: Vector3 = game.forward(ahead+18.0/length_m)
	var up: Vector3 = game.track.surface_up(r.car.position,r.progress_m/length_m) if game.wall_ride else Vector3.UP
	var bend := -tangent.signed_angle_to(exit_dir,up)
	var lane:float = game.track.campus_lane(ahead,[1.9,-1.9,0.0][i])
	lane += clampf(bend*2,-1.1,1.1)
	var aim: Vector3 = game.track.sample(ahead)+tangent.cross(Vector3.UP).normalized()*lane
	if game.wall_ride: aim = game.track.contact(ahead,lane)
	var direction: Vector3 = (aim-r.car.position).slide(up).normalized()
	var steer := clampf(-r.heading.signed_angle_to(direction,up)*6,-1,1)
	var earned: bool = r.original.drift_time > 1.5 if r.original else Racer.tier(r.charge) > 0
	var hold: bool = r.air>0 or r.drift
	if hold:
		hold = steer*r.drift_side >= -0.08 and (not earned or bend*r.drift_side > 0.12)
	elif not r.space_down:
		hold = r.speed>16 and absf(steer)>0.09 and bend*steer>0 and absf(bend)>0.30+i*0.09
	var gas: bool = before >= press_at and not (absf(bend)>0.78 and r.speed>23)
	# Accumulate short taps so we only issue keyboard-equivalent inputs.
	steering_error += steer
	var key := clampf(roundf(steering_error), -1, 1)
	steering_error -= key
	if hold and not r.space_down and key == 0: hold = false
	var releasing: bool = not hold and earned and r.boost <= 0
	r.drive(game,before,dt,key,gas,false,hold)
	if releasing and r.boost > 0: releases += 1
