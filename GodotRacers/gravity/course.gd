extends RefCounted
## Analytic contact surfaces. Distances are in metres, Y is the tower axis.
enum Zone { GLOBE, TOWER, RING, FLIGHT }
const R := 46.0
const BEND := 12.0
const ELBOW := R+BEND
const ARC := PI*BEND/2
const TOP := 88.0
const END := ARC+TOP-ELBOW
const HALF := 6.0
const MAJOR := 16.0
const TUBE := 8.0
const CENTER := Vector3(0,TOP,-BEND-MAJOR-TUBE)
const LIP := 1.06
const RUN := 8.0
const WIDTH := 4.5
var obstacles: Array[Vector4]
const GLOBE_G := 25.0
const RING_G := 15.0
var wall_exit := false
var flight_time := 0.0
var velocity := Vector3.ZERO
var release_up := Vector3.UP
var zone := Zone.GLOBE
var point := Vector3.ZERO
var up := Vector3.UP

# A quarter circle tangent to the north pole leads into a vertical climb.
# Curve the cross section to meet the exact radii at both ends.
static func ramp(x: float, s: float) -> Vector3:
	var h := maxf(0,s-ARC)
	var radius := lerpf(R,MAJOR+TUBE,smoothstep(0,TOP-ELBOW,h))
	var offset := radius-sqrt(radius*radius-x*x)
	var angle := minf(s/BEND,PI/2)
	return Vector3(x,ELBOW+h-(BEND+offset)*cos(angle),-(BEND+offset)*sin(angle))

static func normal(x: float, s: float) -> Vector3:
	var forward := ramp(x,s+0.01)-ramp(x,s-0.01)
	var across := ramp(x+0.01,s)-ramp(x-0.01,s)
	return across.cross(forward).normalized()

func reset():
	zone = Zone.GLOBE
	point = Vector3.UP.rotated(Vector3.RIGHT,0.56)*R
	up = point.normalized()

static func jump_point(x: float, s: float) -> Vector3:
	var h := 2.5*pow(clampf(s/RUN,0,1),2)
	return Vector3(x,sqrt(R*R-x*x)+h,0).rotated(Vector3.RIGHT,LIP+(s-RUN)/R)

static func approach(p: Vector3) -> float:
	return RUN+(atan2(p.z,p.y)-LIP)*R

func launch(v: Vector3):
	wall_exit = zone == Zone.TOWER
	zone = Zone.FLIGHT
	flight_time = 0
	velocity = v
	release_up = up

static func ring_axis(p: Vector3) -> Vector3:
	var radial := (p-CENTER).slide(Vector3.UP)
	if radial.length_squared()<0.000001: radial = Vector3.BACK
	return CENTER+radial.normalized()*MAJOR

func fall(dt: float):
	flight_time += dt
	var radial := point.normalized()
	var tube := point-ring_axis(point)
	# Weaker local field can dominate because globe gravity decays with altitude.
	var nearness := 1.0-smoothstep(1.0,12.0,tube.length()-TUBE)
	var outward := radial*GLOBE_G*pow(R/point.length(),2)+tube.normalized()*RING_G*nearness
	var blend := smoothstep(0.18,0.84,flight_time) if wall_exit else 1.0
	var acceleration := (release_up*GLOBE_G).lerp(outward,blend)
	if acceleration.length_squared()>0.01:
		up = up.slerp(acceleration.normalized(),minf(1,dt*14)).normalized()
	velocity -= acceleration*dt
	point += velocity*dt
	var axis := ring_axis(point)
	if point.distance_to(axis)<=TUBE:
		zone = Zone.RING
		up = (point-axis).normalized()
		point = axis+up*TUBE
	elif point.length() <= R:
		zone = Zone.GLOBE
		up = point.normalized()
		point = up*R

func contact(p: Vector3, v: Vector3):
	if zone == Zone.TOWER and absf(p.x) > HALF:
		point = p
		launch(v)
		return

	# Only cross at the tangent seams, never through the back of the ramp.
	if zone == Zone.GLOBE and point.z >= 0 and p.z < 0 and p.y > R-1 and absf(p.x) < HALF:
		zone = Zone.TOWER
	elif zone == Zone.RING and point.y >= TOP and p.y < TOP and p.z > -BEND-1 and absf(p.x) < HALF:
		zone = Zone.TOWER
	if zone == Zone.TOWER:
		if p.z > 0: zone = Zone.GLOBE
		elif p.y > TOP: zone = Zone.RING
	match zone:
		Zone.GLOBE:
			var s := approach(p)
			if absf(p.x)<WIDTH and s>=0 and s<RUN:
				point = jump_point(p.x,s)
				var along := jump_point(p.x,s+0.005)-jump_point(p.x,s-0.005)
				up = along.cross(jump_point(p.x+0.01,s)-point).normalized()
				return
			if point.length()>R+0.05:
				launch(v)
				return
			# Slide around trunks, the cabin and the tower footprint.
			if p.y>35 and p.z<0 and p.z>-24 and absf(p.x)<7:
				if p.z < -17 and p.z+24 < 7-absf(p.x):
					p.z = -24
				else:
					p.x = 7 if p.x>=0 else -7
			for ob in obstacles:
				var base := Vector3(ob.x,ob.y,ob.z)
				if p.distance_squared_to(base)<ob.w*ob.w:
					p = base+(p-base).normalized()*ob.w
			up = p.normalized()
			point = up*R
		Zone.TOWER:
			var s := ARC+p.y-ELBOW if p.y >= ELBOW else BEND*atan2(-p.z,ELBOW-p.y)
			var x := p.x
			point = ramp(x,s)
			up = normal(x,s)
		Zone.RING:
			# Closest point of the ring's centreline, including inside the hole.
			var axis := ring_axis(p)
			up = (p-axis).normalized()
			point = axis+TUBE*up
