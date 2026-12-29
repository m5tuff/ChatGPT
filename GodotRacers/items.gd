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
var consumed := false
var aim := CENTER
var locked := -1
var lock_time := 0.0

class Slot:
	var kind := 0
	var ammo := 0
	var remaining := 0.0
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
	for car in game.cars:
		var slot := Slot.new()
		slot.hand = Art.hand()
		car.add_child(slot.hand)
		slot.hand.hide()
		slot.piston = MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.24
		cylinder.bottom_radius = 0.29
		cylinder.height = 1
		var chrome := StandardMaterial3D.new()
		chrome.albedo_color = Color("98c1df")
		chrome.metallic = 0.72
		cylinder.material = chrome
		slot.piston.mesh = cylinder
		car.add_child(slot.piston)
		slot.piston.hide()
		slots.append(slot)

func prewarm(batch):
	for mesh in [Art.pickup(),Art.ball(),Art.rocket(),Art.hand(),slots[0].piston.duplicate()]:
		batch.add_child(mesh)
		mesh.show()

func reset(trial:bool):
	for s in shots: s.node.queue_free()
	shots.clear()
	cooldowns.clear()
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
	consumed = false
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
	if kind == ROCKET:
		game.racers[i].drift = false
		game.racers[i].slip = 0
		game.racers[i].charge = 0
		if i == 0:
			aim = CENTER
			clear_lock()
	if kind == TURBO: game.racers[i].boost = 10

func collect(dt:float):
	for box in cooldowns.keys():
		cooldowns[box] -= dt
		if cooldowns[box] <= 0:
			box.show()
			cooldowns.erase(box)
	for j in rows.size():
		var row := rows[j]
		if row.position.distance_squared_to(game.cam.position) < 22500:
			for box in row.get_children():
				box.rotation.y += dt*1.65
				box.position.y = 1.12+0.14*sin(game.elapsed*3+box.position.x)
		for i in 4:
			var r = game.racers[i]
			var slot: Slot = slots[i]
			if slot.kind or slot.pending or r.damage or slot.slap or r.rear: continue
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
				nearest.hide()
				cooldowns[nearest] = 2.5
				slot.pending = slot.draw_item()
				slot.roll = ROLL

func auto_drive() -> bool:
	return slots[0].kind == ROCKET or game.player.rear > 0

func steering() -> float:
	var r = game.player
	var target: Vector3 = game.track.sample((r.progress_m+11)/game.track.length)
	var vector: Vector3 = (target-game.cars[0].position).slide(Vector3.UP).normalized()
	return clampf(-r.heading.signed_angle_to(vector,Vector3.UP)*6,-1,1)

func _input(event):
	if game.state != "race" or game.trial or slots[0].kind != ROCKET: return
	if event is InputEventMouseMotion:
		aim = event.position.clamp(Vector2.ZERO,CENTER*2)

func control(dt:float,down:bool):
	var r = game.player
	var slot: Slot = slots[0]
	var pressed := down and not held
	held = down
	if not down: consumed = false
	if r.damage > 0: return
	if pressed and slot.kind in [BALL,ROCKET,HAND]: consumed = true
	if slot.kind == ROCKET:
		if pressed: trigger = true
		if down: consumed = true
		if r.rear < 1:
			clear_lock()
			return
		if down and trigger:
			var candidate := in_sight()
			if candidate != locked: clear_lock()
			locked = candidate
			if locked >= 0: lock_time = minf(2,lock_time+dt)
		if trigger and not down:
			trigger = false
			fire(0,locked if lock_time >= 1.99999 else -1)
			clear_lock()
	elif pressed and slot.kind in [BALL,HAND]:
		fire(0,-1)

func in_sight() -> int:
	var best := Hud.RADIUS
	var result := -1
	for i in range(1,4):
		var pos: Vector3 = game.cars[i].position+Vector3.UP
		if game.racers[i].damage or game.cam.is_position_behind(pos): continue
		if (pos-game.cars[0].position).dot(game.player.heading) >= 0: continue
		var delta: Vector2 = game.cam.unproject_position(pos)-aim
		if delta.length() <= best:
			best = delta.length()
			result = i
	return result

func fire(i:int,target:int):
	var slot: Slot = slots[i]
	if slot.delay > 0 or slot.ammo == 0: return
	var r = game.racers[i]
	if slot.kind == HAND:
		slot.slap = 0.54
		r.boost = maxf(r.boost,0.36)
		slot.delay = 0.62
	else:
		var s := Shot.new()
		s.source = i
		s.target = target
		s.ball = slot.kind == BALL
		s.node = Art.ball() if s.ball else Art.rocket()
		add_child(s.node)
		var dir: Vector3 = r.heading if s.ball else -r.heading
		s.node.position = r.car.position+dir*2.1+Vector3.UP*1.2
		if s.ball:
			s.velocity = dir*44+Vector3.UP*6.8
		else:
			if i == 0:
				var ray: Vector3 = game.cam.project_ray_normal(aim)
				# Converge on the cursor at kart height when aiming down.
				var depth := clampf((s.node.position.y-game.cam.position.y)/minf(ray.y,-0.001),10,120)
				dir = (game.cam.position+ray*depth-s.node.position).normalized()
			s.velocity = dir*56
			slot.delay = 0.0
		s.node.reset_physics_interpolation()
		shots.append(s)
	slot.ammo -= 1
	if not slot.ammo: slot.kind = EMPTY

func hit(i:int):
	var r = game.racers[i]
	if r.damage > 0: return
	r.hit()
	slots[i].kind = EMPTY
	slots[i].slap = 0
	slots[i].pending = 0
	if i == 0:
		trigger = false
		clear_lock()
	if game.ui.sound: game.engine.spin_out(i==0)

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
		r.rear = move_toward(r.rear,1 if slot.kind == ROCKET else 0,dt*1.8)
		if slot.kind in [HAND,TURBO]:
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
			if along >= 0 or r.rear < 1 or across > absf(along)*0.14: continue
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
		slot.delay = 2 if target < 0 else 0.9

func animate_hand(i:int,slot:Slot,dt:float):
	slot.hand.show()
	slot.piston.show()
	slot.slap = maxf(0,slot.slap-dt)
	var phase := 1-slot.slap/0.54
	var reach := sin(phase*PI)
	# Fold up beyond the driver's right shoulder, then swing flat over the lane.
	var rest := Vector3(3.0,2.1,-2.5)
	slot.hand.position = rest.lerp(Vector3(0,1.05,-6),reach)+Vector3.UP*sin(phase*TAU)*1.3
	slot.hand.rotation = Vector3((1-reach)*0.78,0,(1-reach)*-0.8)
	slot.hand.scale = Vector3.ONE*lerpf(0.38,1,reach)
	var wrist: Vector3 = slot.hand.transform*Vector3(0,0,3.55)
	var root := Vector3(0.45,0.65,-0.98)
	slot.piston.position = (root+wrist)*0.5
	slot.piston.basis = Basis(Quaternion(Vector3.UP,(wrist-root).normalized()))
	slot.piston.scale.y = root.distance_to(wrist)
	if phase < 0.43 or phase > 0.65: return
	for j in 4:
		if j == i: continue
		var local: Vector3 = game.cars[i].to_local(game.cars[j].position)
		if absf(local.x) < 4.25 and absf(local.y) < 2.5 and local.z < 0 and local.z > -10:
			hit(j)

func advance(s:Shot,dt:float) -> bool:
	s.age += dt
	if s.deflate > 0:
		s.deflate -= dt
		s.node.scale = Vector3(1.0,0.15,1.0)*maxf(0.01,s.deflate/0.36)
		s.node.position.y -= dt*1.5
		return s.deflate <= 0
	if s.age > 7: return true
	var p := s.node.position
	if s.ball:
		s.velocity.y -= 19*dt
		s.node.rotate_x(-dt*5)
	else:
		if s.target >= 0:
			var dest: Vector3 = game.cars[s.target].position+Vector3.UP
			s.velocity = (dest-p).normalized()*56
		if s.velocity.length_squared() > 0: s.node.look_at(p+s.velocity)
	var next := p+s.velocity*dt
	for i in 4:
		if i == s.source or game.racers[i].damage: continue
		var center: Vector3 = game.cars[i].position+Vector3.UP
		var closest := Geometry3D.get_closest_point_to_segment(center,p,next)
		if closest.distance_to(center) < (1.92 if s.ball else 1.18):
			hit(i)
			return true
	# Match the same sampled collision surface and rails used by kart physics.
	var t: float = game.track.closest_meters(next)/game.track.length
	var floor_point: Vector3 = game.track.sample(t)
	var tangent: Vector3 = game.forward(t)
	var right := tangent.cross(Vector3.UP).normalized()
	var lateral := (next-floor_point).dot(right)
	var limit: float = game.track.half_width(t)-1
	if s.ball:
		if next.y < floor_point.y+1:
			next.y = floor_point.y+1
			s.velocity.y = maxf(5.5,absf(s.velocity.y)*0.88)
		if absf(lateral) > limit:
			var normal := right*signf(lateral)
			next -= normal*(absf(lateral)-limit+0.01)
			if s.velocity.dot(normal)>0:
				s.velocity = s.velocity.bounce(normal)*0.95
				s.strikes += 1
				if s.strikes == 3: s.deflate = 0.36
	elif s.target < 0 and (next.y < floor_point.y or absf(lateral)>limit+1 or next.y>floor_point.y+12):
		return true
	s.node.position = next
	return false
