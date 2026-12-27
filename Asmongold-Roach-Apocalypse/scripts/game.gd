extends Node2D
## Asmongold's room is overrun. Hold the line.

const DungeonLayout = preload("res://scripts/world/dungeon_layout.gd")
const DungeonLight = preload("res://scripts/visuals/dungeon_light.gd")
const AtlasVisuals = preload("res://scripts/visuals/atlas_visuals.gd")

const Hud = preload("res://scripts/visuals/hud.gd")
const Radio = preload("res://scripts/visuals/radio.gd")
const SURVIVORS := [Vector2i(9,33), Vector2i(47,32), Vector2i(11,6)]
const WEAPONS := ["pistol", "laser", "shotgun", "grenade"]
var radio := Radio.new()
var rescued: Array[int] = []
var arsenal: Array[String] = ["pistol"]
var weapon := "pistol"
var bounces := 0
var pierce := 0
var blast_bonus := 0.0
var dash_guard := 0.24
var stride := 1.0
var icons := {}
var held := Sprite2D.new()

const WORLD := Vector2(1920, 1472)
const PLAYER_SPEED := 285.0
const BULLET_SPEED := 760.0
const MAX_PARTICLES := 260
const TILE := 32
const MAP_ORIGIN := Vector2(0, 96)
const MAP_COLS := 60
const MAP_ROWS := 40

var player := Vector2(208, 1200)
var player_hp := 100.0
var max_hp := 100.0
var fire_rate := 0.19
var damage := 26.0
var bullet_speed := BULLET_SPEED
var dash_cooldown := 0.0
var dash_time := 0.0
var invuln := 0.0
var shoot_clock := 0.0
var wave := 0
var kills := 0
var score := 0
var boss_spawned := false
var game_over := false
var paused := false
var upgrade_open := false
var shake := 0.0
var shake_offset := Vector2.ZERO
var enemies: Array[Dictionary] = []
var bullets: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var upgrades: Array[Dictionary] = []
var wave_clock := 0.0
var spawn_left := 0
var spawn_clock := 0.0
var boss_hp := 0.0
var boss_max_hp := 0.0
var audio_player: AudioStreamPlayer
var rng := RandomNumberGenerator.new()
var room_decor: Array[Dictionary] = []
var spawn_cells: Array = []
var walkable_cells: Dictionary = {}
var astar := AStarGrid2D.new()
var player_sprite: AnimatedSprite2D
var sprite_atlas: Texture2D
var environment_atlas: Texture2D
var enemy_atlas: Texture2D
var camera: Camera2D
var room_texture: ImageTexture
var hud_layer: CanvasLayer
var hud_label: Label
var hp_bar: ProgressBar
var overlay_label: Label
var upgrade_layer: CanvasLayer
var upgrade_choices: Array[Dictionary] = []
var extra_shots := 0
var armor := 0.0
var pickup_range := 27.0
var crit_chance := 0.04

func _ready() -> void:
	rng.randomize()
	sprite_atlas = load("res://assets/player_atlas.png") as Texture2D
	environment_atlas = load("res://assets/environment_atlas.png") as Texture2D
	enemy_atlas = load("res://assets/enemy_atlas.png") as Texture2D
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_make_room()
	_make_player_sprite()
	_setup_camera()
	for key in WEAPONS: icons[key] = Hud.weapon_icon(key)
	Hud.build(self)
	radio.setup(self)
	hud_layer.add_child(radio)
	add_child(held)
	held.z_index = 9
	held.texture = icons[weapon]
	audio_player = AudioStreamPlayer.new()
	add_child(audio_player)
	_start_wave()
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not game_over and not upgrade_open:
		paused = not paused
		queue_redraw()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R and game_over:
			_restart()
		elif upgrade_open and event.keycode in [KEY_1, KEY_2, KEY_3]:
			_choose_upgrade(event.keycode - KEY_1)
		elif not (paused or upgrade_open or game_over):
			if event.keycode == KEY_E:
				_rescue()
			elif event.keycode == KEY_Q:
				_equip(arsenal[(arsenal.find(weapon) + 1) % arsenal.size()])
			elif event.keycode >= KEY_1 and event.keycode <= KEY_4:
				var chosen: String = WEAPONS[event.keycode - KEY_1]
				if chosen in arsenal: _equip(chosen)

func _equip(key: String) -> void:
	if not key in arsenal: arsenal.append(key)
	weapon = key
	held.texture = icons[key]
	radio.say("ARMORY   /   " + key.to_upper(), "Q  Cycle weapons     •     1  Pistol     2  Laser     3  Shotgun     4  Grenade launcher", 3.0)

func _beacon(i: int) -> Vector2:
	return MAP_ORIGIN + Vector2(SURVIVORS[i]) * TILE + Vector2(16, 16)

func nearby() -> int:
	for i in range(SURVIVORS.size()):
		if not i in rescued and player.distance_to(_beacon(i)) < 76.0 and _trace_wall(player, _beacon(i) - player).z == 1.0:
			return i
	return -1

func _rescue() -> void:
	var i := nearby()
	if i < 0: return
	rescued.append(i)
	match i:
		0:
			max_hp += 25.0
			player_hp += 25.0
		1: bounces += 1
		2: damage *= 1.2
	radio.say(Radio.NAMES[i], Radio.LINES[i], 8.0)
	_burst(_beacon(i), Color("#ffd671"), 24, 115)
	_sound(830, 0.3, 0.16)

func _process(delta: float) -> void:
	if game_over or paused or upgrade_open:
		if player_sprite.is_playing():
			player_sprite.pause()
		_update_hud_ui()
		queue_redraw()
		return
	if not player_sprite.is_playing():
		player_sprite.play()
	var dt := minf(delta, 0.05)
	dash_cooldown = maxf(0.0, dash_cooldown - dt)
	dash_time = maxf(0.0, dash_time - dt)
	invuln = maxf(0.0, invuln - dt)
	shoot_clock -= dt
	shake = maxf(0.0, shake - dt * 25.0)
	shake_offset = Vector2(rng.randf_range(-shake, shake), rng.randf_range(-shake, shake))
	_move_player(dt)
	_check_throne_entry()
	if player_sprite != null:
		player_sprite.position = player + shake_offset
		player_sprite.flip_h = (get_global_mouse_position().x - player.x) < 0.0
	if camera != null:
		camera.position = player
	var aim := (get_global_mouse_position() - player).normalized()
	held.position = player_sprite.position + aim * 21.0 + Vector2(0, 5)
	held.rotation = aim.angle()
	held.flip_v = aim.x < 0
	_aim_and_shoot(dt)
	_update_bullets(dt)
	if not game_over: _update_enemies(dt)
	_update_particles(dt)
	_update_pickups(dt)
	if not game_over: _update_wave(dt)
	_update_hud_ui()
	queue_redraw()

func _move_player(dt: float) -> void:
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	# WASD is supported directly, as are the arrow keys.
	if Input.is_key_pressed(KEY_A): direction.x -= 1.0
	if Input.is_key_pressed(KEY_D): direction.x += 1.0
	if Input.is_key_pressed(KEY_W): direction.y -= 1.0
	if Input.is_key_pressed(KEY_S): direction.y += 1.0
	direction = direction.normalized()
	if Input.is_key_pressed(KEY_SPACE) and dash_cooldown <= 0.0 and direction.length() > 0.1:
		dash_time = 0.17
		dash_cooldown = 1.15
		invuln = dash_guard
		_burst(player, Color(0.25, 0.85, 1.0), 22, 210.0)
		_sound(520.0, 0.11, 0.18)
	var speed := PLAYER_SPEED * stride * (2.9 if dash_time > 0.0 else 1.0)
	var movement := direction * speed * dt
	var next_x := player + Vector2(movement.x, 0)
	var next_y := player + Vector2(0, movement.y)
	if _can_stand(next_x): player.x = next_x.x
	if _can_stand(next_y): player.y = next_y.y
	if player_sprite != null:
		player_sprite.animation = "walk" if direction.length() > 0.1 else "idle"
		player_sprite.speed_scale = 1.0 if direction.length() > 0.1 else 0.55

func _aim_and_shoot(_dt: float) -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and shoot_clock <= 0.0:
		var aim := (get_global_mouse_position() - player).normalized()
		_fire_weapon(Vector2.RIGHT if aim.is_zero_approx() else aim)


func _fire_weapon(aim: Vector2) -> void:
	var count := extra_shots + 1
	var speed := bullet_speed
	var power := damage
	var interval := fire_rate
	var tone := 760.0
	var recoil := 0.0
	var spread := 0.13
	match weapon:
		"laser":
			speed *= 2.8
			power *= 0.65
			interval *= 0.55
			tone = 1260.0
		"shotgun":
			count += 5
			spread = 0.095
			power *= 0.58
			interval *= 2.3
			tone = 185.0
			recoil = 4.0
		"grenade":
			speed *= 0.68
			power *= 3.8
			interval *= 3.2
			tone = 110.0
			recoil = 0.0
	shoot_clock = interval
	shake = maxf(shake, recoil)
	for shot in range(count):
		var direction := aim.rotated((shot - (count - 1) * 0.5) * spread)
		# Start at the player so even the muzzle offset cannot skip a nearby wall.
		bullets.append({
			"pos": player, "vel": direction * speed, "weapon": weapon,
			"life": 0.85 if weapon == "grenade" else 1.4,
			"damage": power * (1.7 if rng.randf() < crit_chance else 1.0),
			"blast": 100.0 + blast_bonus if weapon == "grenade" else 0.0,
			"bounces": bounces, "pierce": pierce + (3 if weapon == "laser" else 0),
			"hits": []
		})
	_sound(tone, 0.045, 0.055)


# Traverse every crossed tile boundary. XY encodes the blocking axes,
# Z the fraction of travel before impact. A zero normal means a clear path.
func _trace_wall(start: Vector2, motion: Vector2) -> Vector3:
	var cell := _cell_for(start)
	var step := Vector2i(motion.sign())
	var corner := MAP_ORIGIN + Vector2(cell) * TILE
	var tx := INF
	var ty := INF
	if step.x != 0:
		tx = (corner.x + (TILE if step.x > 0 else 0) - start.x) / motion.x
	if step.y != 0:
		ty = (corner.y + (TILE if step.y > 0 else 0) - start.y) / motion.y
	while minf(tx, ty) <= 1.0:
		var t := minf(tx, ty)
		var dx := step.x if tx == t else 0
		var dy := step.y if ty == t else 0
		var wall_x := dx != 0 and not walkable_cells.has(cell + Vector2i(dx, 0))
		var wall_y := dy != 0 and not walkable_cells.has(cell + Vector2i(0, dy))
		if wall_x or wall_y:
			return Vector3(-dx if wall_x else 0, -dy if wall_y else 0, t)
		cell += Vector2i(dx, dy)
		if dx != 0 and dy != 0 and not walkable_cells.has(cell):
			return Vector3(-dx, -dy, t)
		if dx != 0:
			tx += TILE / absf(motion.x)
		if dy != 0:
			ty += TILE / absf(motion.y)
	return Vector3(0, 0, 1)


func _update_bullets(dt: float) -> void:
	for i in range(bullets.size() - 1, -1, -1):
		if _advance_round(bullets[i], dt):
			bullets.remove_at(i)


func _advance_round(b: Dictionary, dt: float) -> bool:
	var remaining := minf(dt, b.life)
	b.life -= dt
	var hits: Array = b.get("hits", [])
	while remaining > 0.0:
		var motion: Vector2 = b.vel * remaining
		var wall := _trace_wall(b.pos, motion)
		var distance := motion.length() * wall.z
		var direction := motion.normalized()
		var target := -1
		# Select the nearest circle entry, independent of enemy insertion order.
		for j in range(enemies.size() - 1, -1, -1):
			var e := enemies[j]
			var offset: Vector2 = e.pos - b.pos
			var radius: float = e.radius + 7.0
			var along := direction.dot(offset)
			var chord := radius * radius - offset.length_squared() + along * along
			if chord < 0.0 or along < -radius or along > distance + radius:
				continue
			var half_length := sqrt(chord)
			var entry := maxf(0.0, along - half_length)
			if along + half_length < 0.0 or entry > distance or hits.has(e):
				continue
			if not walkable_cells.has(_cell_for(e.pos)) or _trace_wall(b.pos, offset).z < 1.0:
				continue
			distance = entry
			target = j
		if target >= 0:
			if b.get("blast", 0.0) > 0.0:
				b.pos += direction * distance
				_detonate(b)
				return true
			hits.append(enemies[target])
			_damage_enemy(target, b.damage)
			if b.get("pierce", 0) <= 0:
				return true
			b.pierce -= 1
			continue
		b.pos += motion * wall.z
		if wall.x == 0.0 and wall.y == 0.0:
			break
		b.pos += Vector2(wall.x, wall.y) * 0.01
		_burst(b.pos, Color("#ffb456"), 4, 90.0)
		if b.get("bounces", 0) <= 0:
			if b.get("blast", 0.0) > 0.0:
				_detonate(b)
			return true
		b.bounces -= 1
		b.vel *= Vector2(-1 if wall.x else 1, -1 if wall.y else 1)
		remaining *= 1.0 - wall.z
	if b.life <= 0.0 and b.get("blast", 0.0) > 0.0:
		_detonate(b)
	return b.life <= 0.0


func _damage_enemy(index: int, amount: float) -> void:
	var e := enemies[index]
	e.hp -= amount
	_burst(e.pos, Color("#ffb838"), 5, 95.0)
	if e.hp <= 0.0:
		_kill_enemy(index)


func _detonate(b: Dictionary) -> void:
	_burst(b.pos, Color("#ff7733"), 36, 290.0)
	shake = maxf(shake, 10.0)
	_sound(78.0, 0.2, 0.16)
	for i in range(enemies.size() - 1, -1, -1):
		var e := enemies[i]
		var offset: Vector2 = e.pos - b.pos
		if offset.length() <= b.blast + e.radius and _trace_wall(b.pos, offset).z == 1.0:
			_damage_enemy(i, b.damage)


func _kill_enemy(index: int) -> void:
	var e: Dictionary = enemies[index]
	enemies.remove_at(index)
	kills += 1
	score += 100 if not e.boss else 1500
	_burst(e.pos, Color(0.38, 0.78, 0.18), 22 if not e.boss else 65, 180.0)
	shake = maxf(shake, 1.5 if not e.boss else 10.0)
	if e.boss:
		_sound(90.0, 0.7, 0.24)
		game_over = true
		return
	if rng.randf() < 0.12:
		pickups.append({"pos": e.pos, "type": "heal" if rng.randf() < 0.55 else "rapid", "life": 10.0})

	if e.get("minion", false):
		return
	if kills == 1 or (arsenal.size() == 1 and not pickups.any(func(p: Dictionary) -> bool: return p.type == "weapon")) or rng.randf() < 0.075:
		var drops := ["laser", "shotgun", "grenade"]
		for owned in arsenal:
			drops.erase(owned)
		if drops.is_empty():
			return
		var location: Vector2 = e.pos
		if not _can_stand(location):
			location = player
		pickups.append({"pos": location, "type": "weapon", "weapon": drops[rng.randi_range(0, drops.size() - 1)], "life": 16.0})


func _update_enemies(dt: float) -> void:
	for i in range(enemies.size()):
		var e: Dictionary = enemies[i]
		var previous: Vector2 = e.pos
		var speed: float = e.speed
		var dir: Vector2 = (player - e.pos).normalized()
		if speed > 0.0:
			e["path_timer"] = float(e.get("path_timer", 0.0)) - dt
			if float(e["path_timer"]) <= 0.0:
				e["path_dir"] = _enemy_direction(e.pos, player)
				e["path_timer"] = minf(0.25, 16.0 / speed)
			dir = e.get("path_dir", dir)
		if e.boss:
			speed = 70.0
			boss_hp = e.hp
			e.attack -= dt
			if e.attack <= 0.0:
				e.attack = 1.45
				for n in range(10):
					var a := TAU * float(n) / 10.0
					var hatch: Vector2 = e.pos + Vector2(cos(a), sin(a)) * 55.0
					if not _can_stand(hatch): continue
					enemies.append({"pos": hatch, "hp": 1.0, "max_hp": 1.0, "speed": 0.0, "radius": 7.0, "boss": false, "attack": 0.0, "minion": true})
				_burst(e.pos, Color(0.9, 0.3, 0.08), 14, 110.0)
		var next: Vector2 = previous + dir * speed * dt
		if walkable_cells.has(_cell_for(next)):
			e.pos = next
		else:
			e.path_timer = 0.0
		if e.pos.distance_to(player) < e.radius + 17.0 and invuln <= 0.0:
			player_hp -= (14.0 if not e.boss else 28.0) * (1.0 - armor)
			invuln = 0.55
			shake = 5.0
			_burst(player, Color(1.0, 0.16, 0.12), 14, 150.0)
			_sound(130.0, 0.13, 0.2)
			if player_hp <= 0.0:
				player_hp = 0.0
				game_over = true
		enemies[i] = e

func _update_particles(dt: float) -> void:
	for i in range(particles.size() - 1, -1, -1):
		var p: Dictionary = particles[i]
		p.pos += p.vel * dt
		p.vel *= 0.94
		p.life -= dt
		if p.life <= 0.0: particles.remove_at(i)
		else: particles[i] = p

func _update_pickups(dt: float) -> void:
	for i in range(pickups.size() - 1, -1, -1):
		var p: Dictionary = pickups[i]
		p.life -= dt
		if p.pos.distance_to(player) < pickup_range:
			if p.type == "weapon": _equip(p.weapon)
			elif p.type == "heal": player_hp = minf(max_hp, player_hp + 28.0)
			else: fire_rate = maxf(0.07, fire_rate * 0.78)
			_burst(p.pos, Color(0.3, 1.0, 0.55), 18, 120.0)
			_sound(980.0, 0.16, 0.15)
			p.life = 0.0
		if p.life <= 0.0: pickups.remove_at(i)
		else: pickups[i] = p

func _update_wave(dt: float) -> void:
	if spawn_left > 0:
		spawn_clock -= dt
		if spawn_clock <= 0.0:
			spawn_clock = maxf(0.23, 0.78 - wave * 0.025)
			_spawn_roach()
			spawn_left -= 1
	elif enemies.is_empty() and not boss_spawned:
		wave_clock += dt
		if wave_clock > 1.2:
			if wave < Radio.WAVES.size():
				_open_upgrades()

func _start_wave() -> void:
	wave += 1
	radio.say("THE DROWNED BELL   /   %02d" % wave, Radio.WAVES[wave - 1])
	spawn_left = 5 + wave * 3
	spawn_clock = 0.4
	wave_clock = 0.0

func _spawn_roach() -> void:
	var pos := _random_spawn_position()
	var hp := 26.0 + wave * 6.0
	enemies.append({"pos": pos, "hp": hp, "max_hp": hp, "speed": rng.randf_range(72, 112) + wave * 5.0, "radius": rng.randf_range(13, 19), "boss": false, "attack": 0.0, "minion": false})

func _check_throne_entry() -> void:
	# The throne chamber is the final destination; crossing its threshold starts the boss encounter.
	if boss_spawned:
		return
	var cell := _cell_for(player)
	if cell.x >= 40 and cell.x <= 58 and cell.y >= 3 and cell.y <= 22:
		boss_spawned = true
		_spawn_boss()

func _spawn_boss() -> void:
	boss_max_hp = 1700.0
	boss_hp = boss_max_hp
	var boss_pos := Vector2(49 * TILE + 16, MAP_ORIGIN.y + 13 * TILE + 16)
	enemies.append({"pos": boss_pos, "hp": boss_hp, "max_hp": boss_max_hp, "speed": 70.0, "radius": 55.0, "boss": true, "attack": 2.0, "minion": false})
	_burst(boss_pos, Color(0.9, 0.18, 0.06), 65, 230.0)
	shake = 7.0
	_sound(75.0, 0.85, 0.3)

func _open_upgrades() -> void:
	upgrade_open = true
	upgrades = [
		{"name": "BIG IRON", "desc": "+45% bullet damage", "kind": "damage"},
		{"name": "RAPID FIRE", "desc": "25% shorter fire delay", "kind": "rate"},
		{"name": "SUSTAIN", "desc": "+35 max health and heal", "kind": "health"},
		{"name": "HOT LEAD", "desc": "+20% bullet speed", "kind": "speed"},
		{"name": "DASH TECH", "desc": "+0.1s immunity every dash", "kind": "dash"},
		{"name": "DOUBLE TAP", "desc": "+1 extra projectile per shot", "kind": "multishot"},
		{"name": "THICK SKIN", "desc": "Take 18% less contact damage", "kind": "armor"},
		{"name": "VACUUM", "desc": "Collect drops from farther away", "kind": "magnet"},
		{"name": "RICOCHET", "desc": "Bounce off one more wall", "kind": "bounce"},
		{"name": "SHRAPNEL", "desc": "+40 blast radius and +15% damage", "kind": "blast"},
		{"name": "PIERCING", "desc": "Pass through one more enemy", "kind": "pierce"},
		{"name": "LIGHT FEET", "desc": "+15% movement speed", "kind": "speed_move"},
		{"name": "DEAD EYE", "desc": "More frequent devastating hits", "kind": "crit"}
	]
	upgrade_choices.clear()
	var pool := upgrades.duplicate()
	pool.shuffle()
	if extra_shots >= 4: pool.erase(upgrades[5])
	if armor >= 0.65: pool.erase(upgrades[6])
	if fire_rate <= 0.07: pool.erase(upgrades[1])
	if wave == 1:
		pool.erase(upgrades[8])
		pool.push_front(upgrades[8])
	for i in range(3): upgrade_choices.append(pool[i])
	_build_upgrade_buttons()
	_sound(660.0, 0.22, 0.18)

func _choose_upgrade(index: int) -> void:
	if not upgrade_open or index < 0 or index >= upgrade_choices.size(): return
	match upgrade_choices[index].kind:
		"bounce": bounces += 1
		"blast":
			blast_bonus += 40
			damage *= 1.15
		"pierce": pierce += 1
		"speed_move": stride *= 1.15
		"damage": damage *= 1.45
		"rate": fire_rate = maxf(0.07, fire_rate * 0.75)
		"health":
			max_hp += 35.0
			player_hp = minf(max_hp, player_hp + 55.0)
		"speed": bullet_speed *= 1.2
		"dash":
			dash_guard += 0.10
			dash_cooldown = 0.0
			invuln = maxf(invuln, 0.45)
		"multishot": extra_shots = mini(extra_shots + 1, 4)
		"armor": armor = minf(0.65, armor + 0.18)
		"magnet": pickup_range += 42.0
		"crit":
			crit_chance = minf(0.5, crit_chance + 0.08)
			damage *= 1.12
	upgrade_open = false
	if upgrade_layer != null:
		upgrade_layer.queue_free()
		upgrade_layer = null
	_start_wave()

func _restart() -> void:
	rescued.clear()
	arsenal.assign(["pistol"])
	_equip("pistol")
	bounces = 0
	pierce = 0
	blast_bonus = 0.0
	dash_guard = 0.24
	stride = 1.0
	player = Vector2(208, 1200)
	if player_sprite != null: player_sprite.position = player
	player_hp = 100.0
	max_hp = 100.0
	fire_rate = 0.19
	damage = 26.0
	bullet_speed = BULLET_SPEED
	extra_shots = 0
	armor = 0.0
	pickup_range = 27.0
	crit_chance = 0.04
	dash_cooldown = 0.0
	dash_time = 0.0
	invuln = 0.0
	shoot_clock = 0.0
	shake = 0.0
	shake_offset = Vector2.ZERO
	boss_hp = 0.0
	boss_max_hp = 0.0
	if camera != null:
		camera.position = player
		camera.reset_smoothing()
	if audio_player != null:
		audio_player.stop()
	wave = 0
	kills = 0
	score = 0
	boss_spawned = false
	game_over = false
	paused = false
	upgrade_open = false
	if upgrade_layer != null:
		upgrade_layer.queue_free()
		upgrade_layer = null
	enemies.clear()
	bullets.clear()
	particles.clear()
	pickups.clear()
	_start_wave()

func _burst(at: Vector2, color: Color, count: int, force: float) -> void:
	for n in range(count):
		if particles.size() >= MAX_PARTICLES: break
		var angle := rng.randf_range(0.0, TAU)
		var velocity := Vector2(cos(angle), sin(angle)) * rng.randf_range(force * 0.25, force)
		particles.append({"pos": at, "vel": velocity, "life": rng.randf_range(0.18, 0.62), "max_life": 0.62, "size": rng.randf_range(2.0, 5.5), "color": color})

func _sound(freq: float, duration: float, volume: float) -> void:
	if audio_player == null: return
	var rate := 22050
	var count := int(rate * duration)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in range(count):
		var envelope := pow(1.0 - float(i) / count, 2.0)
		var sample := sin(TAU * freq * float(i) / rate) * envelope * volume
		var value := int(clampi(int(sample * 32767.0), -32768, 32767))
		bytes[i * 2] = value & 255
		bytes[i * 2 + 1] = (value >> 8) & 255
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = bytes
	audio_player.stream = stream
	audio_player.play()

func _make_room() -> void:
	walkable_cells.clear()
	room_decor.clear()
	DungeonLayout.carve_dungeon(walkable_cells)
	astar.region = Rect2i(0, 0, MAP_COLS, MAP_ROWS)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.cell_size = Vector2(TILE, TILE)
	astar.offset = MAP_ORIGIN
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	astar.update()
	for y in range(MAP_ROWS):
		for x in range(MAP_COLS):
			if not walkable_cells.has(Vector2i(x, y)):
				astar.set_point_solid(Vector2i(x, y), true)
	# Bake the static floor once; don't issue thousands of draw calls every frame.
	var floor_image := Image.create(int(WORLD.x), int(WORLD.y), false, Image.FORMAT_RGBA8)
	floor_image.fill(Color("#17191b"))
	DungeonLight.apply(floor_image, walkable_cells)
	room_texture = ImageTexture.create_from_image(floor_image)
	spawn_cells = walkable_cells.keys()
	for i in range(180):
		var cell: Vector2i = spawn_cells[rng.randi_range(0, spawn_cells.size() - 1)]
		room_decor.append({"pos": MAP_ORIGIN + Vector2(cell) * TILE + Vector2(16, 16), "r": rng.randf_range(1.0, 3.0)})

func _cell_for(pos: Vector2) -> Vector2i:
	var cell := Vector2i(floori((pos.x - MAP_ORIGIN.x) / TILE), floori((pos.y - MAP_ORIGIN.y) / TILE))
	return Vector2i(clampi(cell.x, 0, MAP_COLS - 1), clampi(cell.y, 0, MAP_ROWS - 1))

func _can_stand(pos: Vector2) -> bool:
	if not Rect2(MAP_ORIGIN, Vector2(MAP_COLS, MAP_ROWS) * TILE).grow(-10).has_point(pos):
		return false
	for offset in [Vector2(-10, -10), Vector2(10, -10), Vector2(-10, 10), Vector2(10, 10)]:
		if not walkable_cells.has(_cell_for(pos + offset)):
			return false
	return true

func _random_spawn_position() -> Vector2:
	for attempt in range(40):
		var cell: Vector2i = spawn_cells[rng.randi_range(0, spawn_cells.size() - 1)]
		var candidate := MAP_ORIGIN + Vector2(cell) * TILE + Vector2(16, 16)
		if 300.0 < candidate.distance_to(player) and candidate.distance_to(player) < 730.0:
			return candidate
	for cell in spawn_cells:
		var fallback := MAP_ORIGIN + Vector2(cell) * TILE + Vector2(16, 16)
		if fallback.distance_to(player) > 300: return fallback
	return player

func _enemy_direction(from: Vector2, target: Vector2) -> Vector2:
	var path := astar.get_id_path(_cell_for(from), _cell_for(target))
	if path.size() > 1:
		var next_point := MAP_ORIGIN + Vector2(path[1]) * TILE + Vector2(16, 16)
		return (next_point - from).normalized()
	return (target - from).normalized()

func _make_player_sprite() -> void:
	player_sprite = AtlasVisuals.create_player_sprite(sprite_atlas, player)
	add_child(player_sprite)
	player_sprite.play("idle")

func _build_upgrade_buttons() -> void:
	Hud.cards(self)

func _draw() -> void:
	draw_set_transform(shake_offset)
	_draw_room()
	for p in pickups: _draw_pickup(p)
	for i in range(SURVIVORS.size()):
		if i in rescued: continue
		var point := _beacon(i)
		draw_circle(point + Vector2(0, 19), 17, Color("#110e24a0"))
		draw_texture_rect(radio.icons[i],Rect2(point - Vector2(17,21),Vector2(34,42)),false)
		draw_string(ThemeDB.fallback_font, point + Vector2(-4,-26), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("#ffda6d"))
	for b in bullets:
		match b.get("weapon","pistol"):
			"laser":
				var end: Vector2 = b.pos - b.vel.normalized() * 29
				draw_line(b.pos, end, Color("#04d3ff88"), 8)
				draw_line(b.pos, end, Color("#ceffff"), 3)
			"grenade":
				draw_circle(b.pos, 8, Color("#241e29"))
				draw_circle(b.pos, 6, Color("#ff7039"))
				draw_circle(b.pos - Vector2(2,2), 3, Color("#ffefae"))
			_: draw_circle(b.pos, 4, Color("#ffdc69"))
	for e in enemies: _draw_roach(e)
	for p in particles:
		var alpha: float = clampf(p.life / p.max_life, 0.0, 1.0)
		var c: Color = p.color
		c.a = alpha
		draw_circle(p.pos, p.size * alpha, c)
	_draw_player()
	draw_set_transform(Vector2.ZERO)
	# HUD and overlays live on a CanvasLayer, independent of the scrolling world.

func _draw_room() -> void:
	if room_texture != null:
		draw_texture(room_texture, Vector2.ZERO)
	# Environment atlas props are isolated on transparent cells.
	for pillar_x in [42, 55]:
		for pillar_y in [7, 17]:
			draw_texture_rect_region(environment_atlas, Rect2(pillar_x * TILE - 8, MAP_ORIGIN.y + pillar_y * TILE - 8, 48, 80), AtlasVisuals.PILLAR_REGION)
	for brazier_x in [44, 54]:
		draw_texture_rect_region(environment_atlas, Rect2(brazier_x * TILE - 8, MAP_ORIGIN.y + 15 * TILE - 12, 48, 48), AtlasVisuals.BRAZIER_REGION)
	for banner_x in [41, 56]:
		draw_texture_rect_region(environment_atlas, Rect2(banner_x * TILE, MAP_ORIGIN.y + 9 * TILE, 48, 80), AtlasVisuals.BANNER_REGION)
	for d in room_decor:
		draw_texture_rect_region(environment_atlas, Rect2(d.pos - Vector2(10, 10), Vector2(20, 20)), AtlasVisuals.DECOR_REGION, Color(0.55, 0.55, 0.55, 0.75))

func _draw_player() -> void:
	if player_sprite != null:
		player_sprite.modulate = Color("#73d9e7") if invuln <= 0.0 or int(Time.get_ticks_msec() / 70) % 2 == 0 else Color.WHITE
	draw_circle(player + Vector2(0, 8), 15, Color(0, 0, 0, 0.28))
	if dash_time > 0.0: draw_arc(player, 25.0, 0, TAU, 32, Color("#5ce5ff"), 3.0)

func _draw_roach(e: Dictionary) -> void:
	var p: Vector2 = e.pos
	var r: float = e.radius
	var source := AtlasVisuals.enemy_region(e.boss, e.get("minion", false), r, Time.get_ticks_msec())
	var draw_size := r * (3.0 if e.boss else 2.8)
	draw_circle(p + Vector2(0, r * 0.42), r * 1.18, Color(0, 0, 0, 0.34))
	draw_texture_rect_region(enemy_atlas, Rect2(p - Vector2(draw_size, draw_size) * 0.5, Vector2(draw_size, draw_size)), source, Color.WHITE)
	if e.boss:
		# Telegraph the radial brood burst without changing its timer or spawn order.
		if e.attack <= 0.55:
			var charge := clampf(1.0 - float(e.attack) / 0.55, 0.0, 1.0)
			for n in range(10):
				var direction := Vector2.RIGHT.rotated(TAU * float(n) / 10.0)
				var mark := p + direction * r
				draw_rect(Rect2(mark - Vector2(4, 4), Vector2(8, 8)), Color("#351932"))
				draw_rect(Rect2(mark - Vector2(2, 2), Vector2(4, 4)), Color("#fa6436").lerp(Color("#fff2ac"), charge))
	elif e.hp < e.max_hp:
		draw_rect(Rect2(p.x - r, p.y - r - 9, r * 2, 3), Color("#301b18"))
		draw_rect(Rect2(p.x - r, p.y - r - 9, r * 2 * e.hp / e.max_hp, 3), Color("#b5e66c"))

func _draw_pickup(p: Dictionary) -> void:
	if p.type == "weapon":
		draw_circle(p.pos,24,Color("#190f2ee0"))
		draw_arc(p.pos,24,0,TAU,24,Color("#ffcd70"),2)
		draw_texture_rect(icons[p.weapon],Rect2(p.pos - Vector2(21,11),Vector2(42,22)),false)
		draw_string(ThemeDB.fallback_font,p.pos - Vector2(60,29),p.weapon.to_upper(),HORIZONTAL_ALIGNMENT_CENTER,120,14,Color("#ffe393"))
		return
	var c := Color("#65ef9b") if p.type == "heal" else Color("#f6c95d")
	draw_circle(p.pos, 12.0 + sin(Time.get_ticks_msec() * 0.008) * 2.0, c)
	draw_string(ThemeDB.fallback_font, p.pos + Vector2(-5, 5), "+" if p.type == "heal" else "R", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#18201b"))

func _setup_camera() -> void:
	camera = Camera2D.new()
	camera.name = "FollowCamera"
	camera.position = player
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 4.5
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(WORLD.x)
	camera.limit_bottom = int(WORLD.y)
	add_child(camera)
	camera.make_current()

func _update_hud_ui() -> void:
	Hud.update(self)
