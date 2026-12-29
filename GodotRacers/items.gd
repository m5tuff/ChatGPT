extends Node3D
const Art := preload("res://item_art.gd")
const Hud := preload("res://item_hud.gd")
enum { EMPTY, BALL, ROCKET, TURBO, HAND }
# Approach to the vault, park gateway, shopping straight, observation pier.
const ROLL := 1.15
const ROWS := [412,657,1065,1548]
const CENTER := Vector2(640,360)
var game
var hud := Hud.new()
var rows: Array[Node3D] = []
var cooldowns := {}
var shots := []
var slots := []
var held := false
var trigger := false
var aiming := false
var yaw := 0.0
var rear_view := false
var sweep := 0.0
var elevation_target := -1
var hidden_boxes: Array[Node3D] = []
var aim := CENTER
var locked := -1
var lock_time := 0.0

class Slot:
	var kind := 0
	var ammo := 0
	var remaining := 0.0
	var turbo_active := false
	var delay := 0.0
	var slap := 0.0
	var bag := []
	var last := 0
	var pending := 0
	var roll := 0.0

	func draw_item() -> int:
		if bag.is_empty():
			bag = [BALL,ROCKET,TURBO,HAND]
			bag.shuffle()
			if bag.back() == last:
				var index := randi_range(0,2)
				bag[-1] = bag[index]
				bag[index] = last
		last = bag.pop_back()
		return last

	var grab_target := -1
	var grip := 0.0
	var reach_to := Vector3(0,0,-6)
	var strike_mask := 0
	var hand: Node3D
	var piston: MeshInstance3D
	var target := -1
	var tracking := 0.0

class Shot:
	var node: Node3D
	var source: int
	var target := -1
	var velocity: Vector3
	var ball := false
	var age := 0.0
	var strikes := 0
	var deflate := 0.0
	var physics: RefCounted

func setup(parent):
	game = parent
	game.ui.hud.add_child(hud)
	for index in ROWS:
		var t: float = float(index)/game.track.sample_count
		var row := Node3D.new()
		add_child(row)
		rows.append(row)
		row.position = game.track.sample(t)
		row.look_at(row.position+game.forward(t).slide(Vector3.UP))
		var spacing: float = game.track.half_width(t)*0.4
		for i in range(-2,3):
			var box: Node3D = Art.pickup()
			row.add_child(box)
			box.position = Vector3(i*spacing,1,0)
		row.hide()
	for location in game.track.park_prizes():
		var prize := Art.pickup()
		add_child(prize)
		prize.position = location + Vector3.UP
		hidden_boxes.append(prize)
		prize.hide()
	for car in game.cars:
		var slot := Slot.new()
		slot.hand = Art.hand()
		car.add_child(slot.hand)
		slot.hand.hide()
		slot.piston = Art.piston()
		car.add_child(slot.piston)
		slot.piston.hide()
		slots.append(slot)

func prewarm(batch):
	preload("res://beach_ball.gd").prewarm(batch)
	for mesh in [Art.pickup(),Art.ball(),Art.rocket(),Art.hand(),slots[0].piston.duplicate()]:
		batch.add_child(mesh)
		mesh.show()

func reset(trial:bool):
	for s in shots: s.node.queue_free()
	shots.clear()
	cooldowns.clear()
	for box in hidden_boxes: box.visible = not trial
	for row in rows:
		row.visible = not trial
		for box in row.get_children(): box.show()
	for slot in slots:
		slot.kind = EMPTY
		slot.slap = 0
		slot.hand.hide()
		slot.piston.hide()
		slot.bag.clear()
		slot.last = 0
		slot.roll = 0
		slot.pending = 0
	held = false
	trigger = false
	aiming = false
	yaw = 0
	aim = CENTER
	clear_lock()
	hud.display(0,0,0,CENTER,0,0)

func clear_lock():
	locked = -1
	lock_time = 0

func grant(i:int,kind:int):
	var slot: Slot = slots[i]
	slot.kind = kind
	slot.ammo = [0,1,3,0,5][kind]
	slot.remaining = [0.0,0.0,0.0,10.0,20.0][kind]
	slot.delay = 0.45 if i else 0.0
	slot.target = -1
	slot.tracking = 0
	slot.turbo_active = kind == TURBO and i != 0
	if slot.turbo_active: game.racers[i].boost = 10

func take(slot:Slot,box:Node3D):
	box.hide()
	cooldowns[box] = 2.5
	slot.pending = slot.draw_item()
	slot.roll = ROLL

func collect(dt:float):
	for box in cooldowns.keys():
		cooldowns[box] -= dt
		if cooldowns[box] <= 0:
			box.show()
			cooldowns.erase(box)
	for box in hidden_boxes:
		if not box.visible: continue
		box.rotation.y += dt*1.65
		for i in 4:
			var slot: Slot = slots[i]
			if slot.kind or slot.pending or slot.slap or game.racers[i].damage or game.racers[i].lost: continue
			if box.position.distance_squared_to(game.cars[i].position+Vector3.UP) < 3.24:
				take(slot,box)
				break
	for j in rows.size():
		var row := rows[j]
		if row.position.distance_squared_to(game.cam.position) < 22500:
			for box in row.get_children():
				box.rotation.y += dt*1.65
				box.position.y = 1.12+0.14*sin(game.elapsed*3+box.position.x)
		for i in 4:
			var r = game.racers[i]
			var slot: Slot = slots[i]
			if slot.kind or slot.pending or r.damage or r.lost or slot.slap: continue
			var index: float = r.progress_m/game.track.length*game.track.sample_count
			if absf(fposmod(index,game.track.sample_count)-ROWS[j]) > 1.15: continue
			var nearest: Node3D
			var best := 1.49
			for box in row.get_children():
				var gap := absf(box.position.x-r.lateral)
				if box.visible and gap < best:
					best = gap
					nearest = box
			if nearest:
				take(slot,nearest)

func auto_drive() -> bool:
	return aiming

func steering() -> float:
	var r = game.player
	var ahead: float = (r.progress_m+11)/game.track.length
	var lane: float = game.track.campus_lane(ahead,0)
	var target: Vector3 = game.track.sample(ahead)+game.forward(ahead).cross(Vector3.UP).normalized()*lane*(-1 if r.lateral<0 else 1)
	var vector: Vector3 = (target-game.cars[0].position).slide(Vector3.UP).normalized()
	if game.track.on_bridge(r.car.position):
		vector = game.track.bridge_direction(r.car.position).slide(Vector3.UP).normalized()
	return clampf(-r.heading.signed_angle_to(vector,Vector3.UP)*6,-1,1)

func control(dt:float,down:bool,horizontal:=0.0,view:=0.0):
	var r = game.player
	var slot: Slot = slots[0]
	var pressed := down and not held
	held = down
	if r.damage > 0 or r.lost > 0: return
	if not aiming:
		yaw = move_toward(wrapf(yaw,-PI,PI),0,dt*6.5)
		if not pressed: return
		match slot.kind:
			ROCKET:
				aiming = true
				rear_view = view < 0
				sweep = 0
				yaw = PI if rear_view else 0
				aim = CENTER
				elevation_target = -1
				clear_lock()
			TURBO:
				if not slot.turbo_active:
					slot.turbo_active = true
					r.boost = slot.remaining
			HAND,BALL: fire(0,-1)
		return
	# W and S select a hemisphere. Releasing both keeps the current view.
	if view != 0 and rear_view != (view < 0):
		rear_view = view < 0
		sweep = 0
		clear_lock()
	sweep = clampf(sweep-horizontal*dt*2.7,-PI/2,PI/2)
	yaw = (PI if rear_view else 0.0)+sweep
	if pressed: trigger = true
	elevation_target = in_sight()
	var y := CENTER.y
	if elevation_target >= 0:
		var pos: Vector3 = game.cars[elevation_target].position+Vector3.UP
		y = clampf(game.cam.unproject_position(pos).y,72,648)
	aim.y = lerpf(aim.y,y,1-exp(-dt*18))
	if down and trigger and lock_time < 2:
		if elevation_target != locked: clear_lock()
		locked = elevation_target
		if locked >= 0:
			lock_time = minf(2,lock_time+dt)
			if lock_time >= 1.99999: lock_time = 2
	if trigger and not down:
		trigger = false
		fire(0,locked if lock_time >= 2 else -1)
		clear_lock()
		if not slot.ammo: aiming = false

func in_sight() -> int:
	var best := Hud.RADIUS
	var result := -1
	for i in range(1,4):
		var pos: Vector3 = game.cars[i].position+Vector3.UP
		if game.racers[i].damage or game.racers[i].lost or game.cam.is_position_behind(pos): continue
		if (pos-game.cars[0].position).dot(game.player.heading.rotated(Vector3.UP,yaw)) <= 0: continue
		var screen: Vector2 = game.cam.unproject_position(pos)
		if screen.y < 12 or screen.y > 708: continue
		var distance := absf(screen.x-CENTER.x)
		if distance <= best:
			best = distance
			result = i
	return result

func fire(i:int,target:int):
	var slot: Slot = slots[i]
	if slot.delay > 0 or slot.ammo == 0: return
	var r = game.racers[i]
	if slot.kind == HAND:
		begin_slap(i,slot)
		r.dash()
		slot.delay = 1.5
	else:
		var s := Shot.new()
		s.source = i
		s.target = target
		s.ball = slot.kind == BALL
		s.node = Art.ball() if s.ball else Art.rocket()
		add_child(s.node)
		var dir: Vector3 = r.heading
		if not s.ball:
			dir = dir.rotated(Vector3.UP,yaw) if i == 0 else -dir
		s.node.position = r.car.position+dir*2.1+Vector3.UP*1.2
		if s.ball:
			s.velocity = dir*44+Vector3.UP*6.8
		else:
			if i == 0:
				# Match elevation without changing the horizontal firing line.
				var slope: Vector3 = game.slope_heading(game.player)
				var pitch := asin(slope.y)*cos(yaw)
				if elevation_target >= 0:
					var delta: Vector3 = game.cars[elevation_target].position+Vector3.UP-s.node.position
					pitch = atan2(delta.y,maxf(1,delta.slide(Vector3.UP).length()))
				dir = dir.rotated(dir.cross(Vector3.UP),pitch)
			s.velocity = dir*56
			slot.delay = 0.0
		s.node.reset_physics_interpolation()
		shots.append(s)
	slot.ammo -= 1
	if not slot.ammo: slot.kind = EMPTY

func hit(i:int):
	var r = game.racers[i]
	if r.damage or r.lost: return
	r.hit()
	cancel(i)
	if game.ui.sound: game.engine.spin_out(i==0)

func cancel(i:int):
	slots[i].kind = EMPTY
	slots[i].slap = 0
	slots[i].pending = 0
	if i == 0:
		trigger = false
		aiming = false
		clear_lock()

func tick(dt:float):
	collect(dt)
	for i in 4:
		var r = game.racers[i]
		var slot: Slot = slots[i]
		if slot.pending:
			slot.roll -= dt
			if slot.roll <= 0.00001:
				grant(i,slot.pending)
				slot.pending = 0
		slot.delay = maxf(0,slot.delay-dt)
		if slot.delay < 0.00001: slot.delay = 0
		if slot.kind == HAND or (slot.kind == TURBO and slot.turbo_active):
			slot.remaining -= dt
			if slot.kind == TURBO: r.boost = maxf(r.boost,slot.remaining)
			if slot.remaining <= 0.00001: slot.kind = EMPTY
		if i and slot.delay <= 0 and slot.ammo > 0 and slot.kind != EMPTY:
			rival_use(i,slot,dt)
		if slot.kind == HAND or slot.slap > 0:
			animate_hand(i,slot,dt)
		elif slot.hand.visible:
			slot.hand.hide()
			slot.piston.hide()
	for j in range(shots.size()-1,-1,-1):
		if advance(shots[j],dt):
			shots[j].node.queue_free()
			shots.remove_at(j)
	var player: Slot = slots[0]
	if player.pending:
		hud.spin(player.pending,1-player.roll/ROLL)
		return
	hud.aiming = aiming
	hud.rear = rear_view
	hud.active_turbo = player.turbo_active
	hud.cooldown = player.delay
	hud.display(player.kind,player.ammo,player.remaining,aim,lock_time,game.player.damage)

func rival_use(i:int,slot:Slot,dt:float):
	var r = game.racers[i]
	var target := -1
	var closest := 68.0
	for j in 4:
		if i == j or game.racers[j].damage: continue
		var delta: Vector3 = game.cars[j].position-r.car.position
		var along := delta.dot(r.heading)
		var across := absf(delta.dot(r.heading.cross(Vector3.UP)))
		if slot.kind == ROCKET:
			if along >= 0 or across > absf(along)*0.14: continue
		elif along < 0 or across > (4.0 if slot.kind == HAND else 1.8): continue
		if delta.length() < closest:
			closest = delta.length()
			target = j
	if slot.kind == ROCKET:
		slot.remaining += dt
		if target != slot.target: slot.tracking = 0
		slot.target = target
		if target >= 0: slot.tracking += dt
		if slot.tracking >= 2 or slot.remaining >= 3.5:
			fire(i,target if slot.tracking >= 2 else -1)
			slot.tracking = 0
			slot.remaining = 0
			slot.delay = 0.5
	elif slot.kind == HAND or target >= 0:
		fire(i,-1)
		slot.delay = maxf(slot.delay,2 if target < 0 else 0.9)

func hand_reaches(i:int,j:int) -> bool:
	if j == i or game.racers[j].damage or game.racers[j].lost: return false
	var local: Vector3 = game.cars[i].to_local(game.cars[j].position)
	return absf(local.x) < 4.25 and absf(local.y) < 2.5 and local.z < 0 and local.z > -10

func begin_slap(i:int,slot:Slot):
	slot.slap = 0.54
	# Remember targets at the button press. The dash may carry us past a
	# close opponent in the few frames it takes for the hand to touch down.
	slot.strike_mask = 0
	for j in 4:
		if hand_reaches(i,j): slot.strike_mask |= 1 << j

func animate_hand(i:int,slot:Slot,dt:float):
	var hand := slot.hand
	var fresh := not hand.visible
	if fresh:
		slot.grab_target = -1
		slot.grip = 0
		slot.reach_to = Vector3(0,0,-6)
	hand.show()
	slot.piston.show()
	var car: Node3D = game.cars[i]
	if slot.slap <= 0:
		# Retain a nearby target through overtakes to avoid flicker in a pack.
		var nearest := INF
		var previous := slot.grab_target
		slot.grab_target = -1
		for j in 4:
			if not hand_reaches(i,j): continue
			var distance := car.position.distance_to(game.cars[j].position)
			if j == previous: distance -= 1.5
			if distance < nearest:
				nearest = distance
				slot.grab_target = j
	elif slot.strike_mask and not (slot.grab_target >= 0 and slot.strike_mask & (1 << slot.grab_target)):
		for j in 4:
			if slot.strike_mask & (1 << j):
				slot.grab_target = j
				break
	slot.slap = maxf(0,slot.slap-dt)
	var phase := 1-slot.slap/0.54
	var swing := smoothstep(0,0.18,phase)*(1-smoothstep(0.3,1,phase))
	var tracking := slot.grab_target >= 0 and (slot.slap <= 0 or phase < 0.25)
	if tracking:
		var offset := car.to_local(game.cars[slot.grab_target].position)
		offset.z = minf(-2.5,offset.z)
		slot.reach_to = slot.reach_to.lerp(offset,1-exp(-dt*38))
	slot.grip = move_toward(slot.grip,1 if tracking else 0,dt*7)
	var grip := smoothstep(0,1,slot.grip)
	# Keep the open palm anchored and turn only the wrist until the strike.
	var rest := Vector3(3.0,2.1,-2.5)
	var limit := deg_to_rad(20)
	var bearing := clampf(atan2(-slot.reach_to.x,-slot.reach_to.z),-limit,limit)
	var slap_at := Vector3(0,1.05,-6).lerp(slot.reach_to+Vector3.UP*1.05,grip)
	hand.position = rest.lerp(slap_at,swing)
	hand.rotation = Vector3(0.78,bearing*grip,-0.8)*(1-swing)
	hand.scale = Vector3.ONE*lerpf(0.38,1,swing)
	var wrist: Vector3 = hand.transform*Vector3(0,0,3.55)
	var root := Vector3(0.45,0.65,-0.98)
	slot.piston.position = (root+wrist)*0.5
	slot.piston.basis = Basis(Quaternion(Vector3.UP,(wrist-root).normalized()))
	slot.piston.scale.y = root.distance_to(wrist)
	if fresh:
		hand.reset_physics_interpolation()
		slot.piston.reset_physics_interpolation()
	if phase < 0.15 or phase > 0.28: return
	for j in 4:
		if slot.strike_mask & (1 << j) or hand_reaches(i,j): hit(j)
	slot.strike_mask = 0

func advance(s:Shot,dt:float) -> bool:
	s.age += dt
	if s.ball:
		if not s.physics: s.physics = preload("res://beach_ball.gd").new()
		return s.physics.advance(s,dt,self)
	if s.age > 7: return true
	var p := s.node.position
	if s.target >= 0:
		if game.racers[s.target].lost: return true
		var dest: Vector3 = game.cars[s.target].position+Vector3.UP
		s.velocity = (dest-p).normalized()*56
	if s.velocity.length_squared() > 0: s.node.look_at(p+s.velocity)
	var next := p+s.velocity*dt
	for i in 4:
		if i == s.source or game.racers[i].damage or game.racers[i].lost: continue
		var center: Vector3 = game.cars[i].position+Vector3.UP
		var closest := Geometry3D.get_closest_point_to_segment(center,p,next)
		if closest.distance_to(center) < 1.18:
			hit(i)
			return true
	if s.target < 0:
		var t: float = game.track.closest_meters(next)/game.track.length
		var floor_point: Vector3 = game.track.sample(t)
		var tangent: Vector3 = game.forward(t)
		var right := tangent.cross(Vector3.UP).normalized()
		var lateral := (next-floor_point).dot(right)
		if next.y < game.track.surface_y(next,t) or next.y>floor_point.y+12: return true
		if not game.track.on_bridge(next) and (lateral < -game.track.half_width(t) or lateral > game.track.right_width(t)): return true
	s.node.position = next
	return false
