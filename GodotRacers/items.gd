extends Node3D
const Art := preload("res://item_art.gd")
const Hud := preload("res://item_hud.gd")
enum { EMPTY, BALL, ROCKET, TURBO, HAND }
# Approach to the vault, park gateway, shopping straight, observation pier.
const ROLL := 1.15
const ROWS := [412,657,1065,1548]
const Arm = preload("res://grapple.gd")
const Effects = preload("res://beach_ball.gd")
const LOCK_SECONDS := 2.0
const LOCK_RANGE := 55.0
var bursts := []
var game
var hud: Hud
var rows: Array[Node3D] = []
var cooldowns := {}
var shots := []
var slots := []
var held := false
var trigger := false
var hidden_boxes: Array[Node3D] = []
class Slot:
	var kind := 0
	var ammo := 0
	var arm: Arm
	var turbo := 0.0
	var delay := 0.0
	var wait_time := 0.0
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

var banked := false

func up_at(point:Vector3) -> Vector3:
	return game.track.road_up(point) if banked else Vector3.UP

func floor_at(point:Vector3) -> Vector3:
	if banked: return game.track.road_floor(point)
	return Vector3(point.x,game.track.ground_y(point),point.z)

func center_of(car) -> Vector3:
	return car.position+(car.basis.y if banked else Vector3.UP)

func setup(parent, locations = null):
	game = parent
	banked = game.track.has_method("road_up")
	hud = Hud.new()
	hud.phone = game.ui.phone
	game.ui.hud.add_child(hud)
	if locations == null:
		_setup_rows()
		locations = game.track.park_prizes()
	for location in locations:
		var prize := Art.pickup()
		add_child(prize)
		prize.position = location + up_at(location)
		hidden_boxes.append(prize)
		prize.hide()
	for car in game.cars:
		var slot := Slot.new()
		slot.arm = Arm.new(self)
		slots.append(slot)

func _setup_rows():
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

func prewarm(batch):
	preload("res://beach_ball.gd").prewarm(batch)
	for mesh in [Art.pickup(),Art.ball(),Art.rocket(),Art.hand(),Art.piston()]:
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
	for effect in bursts: effect.queue_free()
	bursts.clear()
	for i in slots.size():
		cancel(i)
		slots[i].bag.clear()
		slots[i].last = 0
	held = false
	hud.charge = -1
	hud.aiming = false
	hud.display(0,0,0,Vector2.ZERO,0,0)

func activate_turbo(i:int):
	var slot:Slot = slots[i]
	slot.kind = EMPTY
	slot.turbo = 10.0
	game.racers[i].boost = slot.turbo

func grant(i:int,kind:int):
	var slot: Slot = slots[i]
	slot.kind = kind
	slot.ammo = 3 if kind == ROCKET else 1
	slot.delay = 0.45 if i else 0.0
	slot.target = -1
	slot.tracking = 0
	slot.wait_time = 0
	if i and kind == TURBO: activate_turbo(i)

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
		for i in slots.size():
			var slot: Slot = slots[i]
			if slot.kind or slot.pending or game.racers[i].damage or game.racers[i].lost: continue
			if box.position.distance_squared_to(center_of(game.cars[i])) < 3.24:
				take(slot,box)
				break
	for j in rows.size():
		var row := rows[j]
		if row.position.distance_squared_to(game.cam.position) < 22500:
			for box in row.get_children():
				box.rotation.y += dt*1.65
				box.position.y = 1.12+0.14*sin(game.elapsed*3+box.position.x)
		for i in slots.size():
			var r = game.racers[i]
			var slot: Slot = slots[i]
			if slot.kind or slot.pending or r.damage or r.lost: continue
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

func control(dt:float,down:bool):
	var r = game.player
	var slot: Slot = slots[0]
	var pressed := down and not held
	held = down
	if r.damage > 0 or r.lost > 0: return
	if slot.arm.phase == Arm.WIND:
		if down: slot.arm.wind(dt)
		else: slot.arm.release(game,r)
		return
	if trigger:
		track_target(0,slot,dt if down else 0.0)
		if not down:
			fire(0,slot.target if slot.tracking >= LOCK_SECONDS else -1)
			trigger = false
		return
	if not pressed: return
	match slot.kind:
		ROCKET:
			trigger = true
			track_target(0,slot,dt)
		TURBO: activate_turbo(0)
		HAND:
			if slot.arm.phase == Arm.IDLE:
				slot.kind = EMPTY
				slot.arm.wind(dt)
		BALL: fire(0,-1)

func visible_target(i:int,j:int) -> bool:
	if j == i or j < 0: return false
	var other = game.racers[j]
	if other.lost or other.damage: return false
	var r = game.racers[i]
	var delta:Vector3 = other.car.position-r.car.position
	if delta.length_squared()>LOCK_RANGE*LOCK_RANGE or delta.normalized().dot(r.heading)<0.82:
		return false
	return game.track.obstruction(center_of(r.car),center_of(other.car)) == Vector3.INF

func track_target(i:int,slot:Slot,dt:float):
	# A complete lock must remain valid right up to the release edge.
	if not visible_target(i,slot.target):
		slot.tracking = 0
		slot.target = -1
		var best := INF
		for j in slots.size():
			if not visible_target(i,j): continue
			var distance:float = game.cars[i].position.distance_squared_to(game.cars[j].position)
			if distance < best:
				best = distance
				slot.target = j
	if slot.target >= 0:
		slot.tracking = minf(LOCK_SECONDS,slot.tracking+dt)
		if slot.tracking > LOCK_SECONDS-0.00001: slot.tracking = LOCK_SECONDS

func fire(i:int,target:int):
	var slot: Slot = slots[i]
	if slot.delay > 0 or slot.ammo == 0 or slot.kind not in [BALL,ROCKET]: return
	var r = game.racers[i]
	var s := Shot.new()
	s.source = i
	s.target = target
	s.ball = slot.kind == BALL
	s.node = Art.ball() if s.ball else Art.rocket()
	add_child(s.node)
	var up := up_at(r.car.position)
	s.node.position = r.car.position+up*1.2
	if s.ball:
		s.node.position += r.heading*2.1
		s.velocity = r.heading*44+up*6.8
	else:
		# Start at the kart so the sweep also catches point-blank hits.
		s.velocity = game.slope_heading(r)*56
	s.node.reset_physics_interpolation()
	shots.append(s)
	slot.ammo -= 1
	slot.tracking = 0
	slot.target = -1
	if not slot.ammo: slot.kind = EMPTY

func hit(i:int):
	var r = game.racers[i]
	if r.damage or r.lost: return
	r.hit()
	cancel(i)
	if game.ui.sound: game.engine.spin_out(i==0)

func cancel(i:int):
	var slot:Slot = slots[i]
	slot.kind = EMPTY
	slot.ammo = 0
	slot.turbo = 0
	slot.arm.stop()
	slot.pending = 0
	slot.roll = 0
	slot.target = -1
	slot.tracking = 0
	if i == 0: trigger = false

func burst(point:Vector3):
	var effect := Effects.Burst.new()
	Effects.prewarm(effect)
	add_child(effect)
	effect.position = point
	effect.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	bursts.append(effect)

func tick(dt:float):
	collect(dt)
	for i in slots.size():
		var r = game.racers[i]
		var slot: Slot = slots[i]
		if slot.pending:
			slot.roll -= dt
			if slot.roll <= 0.00001:
				grant(i,slot.pending)
				slot.pending = 0
		slot.delay = maxf(0,slot.delay-dt)
		if slot.delay < 0.00001: slot.delay = 0
		if r.lost or r.damage:
			cancel(i)
			continue
		if slot.turbo > 0:
			slot.turbo = maxf(0,slot.turbo-dt)
			r.boost = maxf(r.boost,slot.turbo)
		if i and slot.delay <= 0 and slot.kind != EMPTY:
			rival_use(i,slot,dt)
		if i and slot.arm.phase == Arm.WIND:
			slot.arm.wind(dt)
			if slot.arm.charge >= 0.99999: slot.arm.release(game,r)
		slot.arm.advance(self,i,dt)
	for effect in bursts.duplicate():
		effect.age += dt
		effect.render(game.cam)
		if not effect.visible:
			bursts.erase(effect)
			effect.queue_free()
	for j in range(shots.size()-1,-1,-1):
		if advance(shots[j],dt):
			shots[j].node.queue_free()
			shots.remove_at(j)
	var player: Slot = slots[0]
	hud.charge = player.arm.charge if player.arm.phase == Arm.WIND else -1.0
	if player.pending:
		hud.spin(player.pending,1-player.roll/ROLL)
		return
	hud.aiming = trigger and player.target >= 0
	var aim := Vector2.ZERO
	if hud.aiming:
		aim = game.cam.unproject_position(center_of(game.cars[player.target]))
	hud.display(player.kind,player.ammo,player.turbo,aim,player.tracking,game.player.damage)

func rival_use(i:int,slot:Slot,dt:float):
	match slot.kind:
		ROCKET:
			slot.wait_time += dt
			track_target(i,slot,dt)
			if slot.tracking >= LOCK_SECONDS or slot.wait_time >= 3.5:
				fire(i,slot.target if slot.tracking >= LOCK_SECONDS else -1)
				slot.wait_time = 0
				slot.delay = 0.5
		HAND:
			if slot.arm.phase == Arm.IDLE:
				slot.kind = EMPTY
				slot.arm.wind(0)
		BALL:
			for j in slots.size():
				if not visible_target(i,j): continue
				var delta:Vector3 = game.cars[j].position-game.cars[i].position
				if absf(delta.dot(game.racers[i].heading.cross(up_at(game.cars[i].position)))) < 1.8:
					fire(i,-1)
					return

func advance(s:Shot,dt:float) -> bool:
	s.age += dt
	if s.ball:
		if not s.physics: s.physics = preload("res://beach_ball.gd").new()
		return s.physics.advance(s,dt,self)
	if s.age > 7: return true
	var p := s.node.position
	if s.target >= 0:
		if game.racers[s.target].lost or game.racers[s.target].damage:
			s.target = -1
		else:
			var dest: Vector3 = center_of(game.cars[s.target])
			s.velocity = (dest-p).normalized()*56
	if s.velocity.length_squared() > 0: s.node.look_at(p+s.velocity)
	var next := p+s.velocity*dt
	var wall:Vector3 = game.track.obstruction(p,next)
	var distance := p.distance_to(wall) if wall != Vector3.INF else INF
	var victim := -1
	for i in slots.size():
		if i == s.source or game.racers[i].damage or game.racers[i].lost: continue
		var center: Vector3 = center_of(game.cars[i])
		var nearest := Geometry3D.get_closest_point_to_segment(center,p,next)
		if nearest.distance_to(center) >= 1.18: continue
		var contact := maxf(0,(center-p).dot(s.velocity.normalized())-sqrt(maxf(0,1.18*1.18-nearest.distance_squared_to(center))))
		if contact < distance:
			victim = i
			distance = contact
	if victim >= 0:
		hit(victim)
		burst(p+s.velocity.normalized()*distance)
		return true
	if wall != Vector3.INF:
		burst(wall)
		return true
	s.node.position = next
	return false
