extends RefCounted

const Art := preload("res://item_art.gd")
const RANGE := 80.0
const SLAP_RADIUS := 4.5
enum { IDLE, WIND, EXTEND, PULL, SLAP, RETURN }
var phase := IDLE
var charge := 0.0
var age := 0.0
var reach := 0.0
var anchor := Vector3.INF
var direction := Vector3.ZERO
var tip := Vector3.ZERO
var hand := Art.hand()
var cable := Art.piston()
var struck := 0

func _init(parent:Node3D):
	parent.add_child(hand)
	parent.add_child(cable)
	stop()

func stop():
	phase = IDLE
	charge = 0
	hand.hide()
	cable.hide()

func wind(dt:float):
	if phase == IDLE:
		phase = WIND
		age = 0
		struck = 0
		anchor = Vector3.INF
	if phase == WIND: charge = minf(1,charge+dt)

func release(game,r):
	direction = r.heading
	tip = r.car.position+Vector3.UP*1.25
	reach = maxf(4.0, RANGE*charge)
	# Taps always finish in a ground strike.
	if charge >= 0.15:
		anchor = game.track.grapple_point(tip,game.slope_heading(r),reach)
		if anchor != Vector3.INF: reach = tip.distance_to(anchor)
	phase = EXTEND
	age = 0

func strike(kit,i:int,a:Vector3,b:Vector3,radius:float):
	for j in 4:
		if i == j or struck & (1<<j): continue
		var p:Vector3 = kit.game.cars[j].position+Vector3.UP
		var closest := Geometry3D.get_closest_point_to_segment(p,a,b) if a != b else a
		if p.distance_to(closest) <= radius:
			kit.hit(j)
			struck |= 1<<j

func advance(kit,i:int,dt:float):
	var game = kit.game
	var r = game.racers[i]
	var car:Vector3 = r.car.position
	var root:Vector3 = car+r.heading+Vector3.UP*0.7
	var pos:Vector3
	var scale_factor := 0.44
	var curl := 0.0
	var pitch := 0.0
	age += dt
	match phase:
		WIND:
			direction = r.heading
			pos = root+direction*(2.5-charge)+direction.cross(Vector3.UP)*1.95
			pos.y += 0.9+charge*0.6+0.07*sin(age*45)
			curl = charge
			pitch = 0.68
		EXTEND:
			var u := minf(1,age/(0.05+reach/114))
			var target := anchor
			if target == Vector3.INF:
				target = car+direction*reach
				var t:float = game.track.closest_meters(target)/game.track.length
				target.y = game.track.surface_y(target,t)+1.2
			pos = (car+Vector3.UP*1.25).lerp(target,u)
			var wall:Vector3 = game.track.obstruction(tip,pos)
			if wall != Vector3.INF and anchor == Vector3.INF:
				pos = wall
				if charge>=0.15 and wall.y>game.track.surface_y(wall,game.track.closest_meters(wall)/game.track.length)+0.2:
					anchor = wall
				u = 1
			strike(kit,i,tip,pos,1.95)
			tip = pos
			if u >= 1:
				age = 0
				if anchor != Vector3.INF and (anchor-car).dot(direction)>0:
					phase = PULL
					r.dash()
				else:
					phase = SLAP
		PULL:
			pos = anchor
			curl = minf(1,age*18)
			if age >= 0.5 or (anchor-car).dot(direction)<2:
				tip = pos
				phase = RETURN
				age = 0
		SLAP:
			# Carry the arc with the kart so a fast tap lands ahead even at race speed.
			var u := minf(age/0.22,1)
			var base:Vector3 = car+direction*reach
			var edge:Vector3 = game.track.obstruction(car+Vector3.UP*1.2,base+Vector3.UP*1.2)
			if edge != Vector3.INF: base = edge
			base.y = game.track.surface_y(base,game.track.closest_meters(base)/game.track.length)+0.87
			pos = base+Vector3.UP*(sin(PI*u)*4.1)
			pitch = sin(PI*u)*0.95
			scale_factor = lerpf(0.44,1,u)
			if u >= 1:
				strike(kit,i,pos,pos,SLAP_RADIUS)
				kit.burst(pos)
				tip = pos
				phase = RETURN
				age = 0
		RETURN:
			var u := minf(1,age/0.16)
			pos = tip.lerp(root,u)
			scale_factor = lerpf(0.44 if anchor != Vector3.INF else 1.0,0.08,u)
			if u >= 1:
				stop()
				return
		_: return
	var fresh := not hand.visible
	hand.show()
	cable.show()
	hand.position = pos
	hand.basis = Basis.looking_at(direction,Vector3.UP)*Basis(Vector3.RIGHT,pitch)
	hand.scale = Vector3.ONE*scale_factor
	Art.flex(hand,curl)
	var wrist:Vector3 = hand.transform*Vector3(0,0,3.55)
	var span:Vector3 = wrist-root
	cable.position = (root+wrist)*0.5
	if span.length_squared()>0.0001:
		cable.basis = Basis(Quaternion(Vector3.UP,span.normalized()))
		cable.scale = Vector3(0.48,span.length(),0.48)
	if fresh:
		hand.reset_physics_interpolation()
		cable.reset_physics_interpolation()
