extends Node2D
## Asmongold's room is overrun. Hold the line.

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
var walkable_cells: Dictionary = {}
var astar := AStarGrid2D.new()
var player_sprite: AnimatedSprite2D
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
	_make_room()
	_make_player_sprite()
	_setup_camera()
	_build_hud()
	audio_player = AudioStreamPlayer.new()
	add_child(audio_player)
	_start_wave()
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if upgrade_open:
			upgrade_open = false
			if upgrade_layer != null:
				upgrade_layer.queue_free()
				upgrade_layer = null
		else:
			paused = not paused
		queue_redraw()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R and game_over:
			_restart()

func _process(delta: float) -> void:
	if game_over or paused or upgrade_open:
		_update_hud_ui()
		queue_redraw()
		return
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
		player_sprite.position = player
		player_sprite.flip_h = (get_global_mouse_position().x - player.x) < 0.0
	if camera != null:
		camera.position = player
	_aim_and_shoot(dt)
	_update_bullets(dt)
	_update_enemies(dt)
	_update_particles(dt)
	_update_pickups(dt)
	_update_wave(dt)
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
		invuln = 0.24
		_burst(player, Color(0.25, 0.85, 1.0), 22, 210.0)
		_sound(520.0, 0.11, 0.18)
	var speed := PLAYER_SPEED * (2.9 if dash_time > 0.0 else 1.0)
	var movement := direction * speed * dt
	var next_x := player + Vector2(movement.x, 0)
	var next_y := player + Vector2(0, movement.y)
	if _can_stand(next_x): player.x = next_x.x
	if _can_stand(next_y): player.y = next_y.y
	if player_sprite != null:
		player_sprite.animation = "walk" if direction.length() > 0.1 else "idle"
		player_sprite.speed_scale = 1.0 if direction.length() > 0.1 else 0.55

func _aim_and_shoot(dt: float) -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and shoot_clock <= 0.0:
		shoot_clock = fire_rate
		var aim := (get_global_mouse_position() - player).normalized()
		if aim.length() < 0.1: aim = Vector2.RIGHT
		for shot in range(extra_shots + 1):
			var spread := (float(shot) - float(extra_shots) * 0.5) * 0.13
			var shot_dir := aim.rotated(spread)
			var shot_damage := damage * (1.7 if rng.randf() < crit_chance else 1.0)
			bullets.append({"pos": player + shot_dir * 25.0, "vel": shot_dir * bullet_speed, "life": 1.4, "damage": shot_damage})
		_sound(760.0, 0.045, 0.055)

func _update_bullets(dt: float) -> void:
	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		b.pos += b.vel * dt
		b.life -= dt
		var hit := false
		for j in range(enemies.size() - 1, -1, -1):
			var e: Dictionary = enemies[j]
			if b.pos.distance_to(e.pos) < e.radius + 7.0:
				e.hp -= b.damage
				_burst(b.pos, Color(1.0, 0.72, 0.22), 5, 95.0)
				hit = true
				if e.hp <= 0.0:
					_kill_enemy(j)
				else:
					enemies[j] = e
				break
		if hit or b.life <= 0.0 or b.pos.x < 0 or b.pos.x > WORLD.x or b.pos.y < 0 or b.pos.y > WORLD.y:
			bullets.remove_at(i)
		else:
			bullets[i] = b

func _kill_enemy(index: int) -> void:
	var e: Dictionary = enemies[index]
	enemies.remove_at(index)
	kills += 1
	score += 100 if not e.boss else 1500
	_burst(e.pos, Color(0.38, 0.78, 0.18), 22 if not e.boss else 65, 180.0)
	shake = maxf(shake, 7.0 if not e.boss else 18.0)
	if e.boss:
		_sound(90.0, 0.7, 0.24)
		game_over = true
		return
	if rng.randf() < 0.12:
		pickups.append({"pos": e.pos, "type": "heal" if rng.randf() < 0.55 else "rapid", "life": 10.0})

func _update_enemies(dt: float) -> void:
	for i in range(enemies.size()):
		var e: Dictionary = enemies[i]
		var to_player: Vector2 = player - e.pos
		var speed: float = e.speed
		var dir: Vector2 = (player - e.pos).normalized()
		if speed > 0.0:
			e["path_timer"] = float(e.get("path_timer", 0.0)) - dt
			if float(e["path_timer"]) <= 0.0:
				e["path_dir"] = _enemy_direction(e.pos, player)
				e["path_timer"] = 0.38
			dir = e.get("path_dir", dir)
		if e.boss:
			speed = 70.0
			e.attack -= dt
			if e.attack <= 0.0:
				e.attack = 1.45
				for n in range(10):
					var a := TAU * float(n) / 10.0
					enemies.append({"pos": e.pos + Vector2(cos(a), sin(a)) * 55.0, "hp": 1.0, "max_hp": 1.0, "speed": 0.0, "radius": 7.0, "boss": false, "attack": 0.0, "minion": true})
				_burst(e.pos, Color(0.9, 0.3, 0.08), 14, 110.0)
		e.pos += dir * speed * dt
		if e.pos.distance_to(player) < e.radius + 17.0 and invuln <= 0.0:
			player_hp -= (14.0 if not e.boss else 28.0) * (1.0 - armor)
			invuln = 0.55
			shake = 12.0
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
			if p.type == "heal": player_hp = minf(max_hp, player_hp + 28.0)
			else: fire_rate = maxf(0.075, fire_rate * 0.78)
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
			if wave < 5:
				_open_upgrades()

func _start_wave() -> void:
	wave += 1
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
	shake = 24.0
	_sound(75.0, 0.85, 0.3)

func _open_upgrades() -> void:
	upgrade_open = true
	upgrades = [
		{"name": "BIG IRON", "desc": "+45% bullet damage", "kind": "damage"},
		{"name": "TURBO FINGERS", "desc": "Shoot 25% faster", "kind": "rate"},
		{"name": "SUSTAIN", "desc": "+35 max health and heal", "kind": "health"},
		{"name": "HOT LEAD", "desc": "+20% bullet speed", "kind": "speed"},
		{"name": "DASH TECH", "desc": "Instant dash refresh + longer invulnerability", "kind": "dash"},
		{"name": "DOUBLE TAP", "desc": "+1 extra projectile per shot", "kind": "multishot"},
		{"name": "THICK SKIN", "desc": "Take 18% less contact damage", "kind": "armor"},
		{"name": "VACUUM", "desc": "Collect drops from farther away", "kind": "magnet"},
		{"name": "CRITICAL THINKING", "desc": "More frequent devastating hits", "kind": "crit"}
	]
	upgrade_choices.clear()
	var pool := upgrades.duplicate()
	pool.shuffle()
	for i in range(3): upgrade_choices.append(pool[i])
	_build_upgrade_buttons()
	_sound(660.0, 0.22, 0.18)

func _choose_upgrade(index: int) -> void:
	if index < 0 or index >= upgrade_choices.size(): return
	match upgrade_choices[index].kind:
		"damage": damage *= 1.45
		"rate": fire_rate = maxf(0.07, fire_rate * 0.75)
		"health":
			max_hp += 35.0
			player_hp = minf(max_hp, player_hp + 55.0)
		"speed": bullet_speed *= 1.2
		"dash":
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
	# Hand-shaped dungeon: a long entry approach, crooked connectors, irregular side chambers,
	# and a broad throne hall at the far end. Rooms deliberately overlap their corridors.
	# Long entrance corridor rising from the southern gate.
	_carve_room(5, 29, 4, 11)
	_carve_room(6, 24, 3, 7)
	# First crooked junction and broad, uneven barracks chamber.
	_carve_room(7, 23, 16, 5)
	_carve_room(14, 20, 12, 8)
	_carve_room(18, 22, 12, 7)
	# Side crypt with a narrow neck.
	_carve_room(10, 15, 3, 7)
	_carve_room(8, 13, 9, 5)
	# Long eastbound gallery, with a dog-leg before the central hall.
	_carve_room(24, 23, 12, 3)
	_carve_room(32, 18, 4, 8)
	_carve_room(30, 15, 13, 4)
	# Uneven central chamber and a northern side alcove.
	_carve_room(21, 9, 13, 8)
	_carve_room(25, 7, 7, 5)
	_carve_room(34, 11, 12, 4)
	_carve_room(42, 8, 5, 8)
	# Final approach: a long, narrow ceremonial corridor.
	_carve_room(43, 12, 12, 3)
	_carve_room(52, 10, 4, 8)
	# Huge throne room with stepped side wings and a wide central floor.
	_carve_room(40, 3, 18, 20)
	_carve_room(38, 6, 4, 14)
	_carve_room(44, 2, 10, 2)
	# Carve two shallow recesses into the throne hall silhouette for a less boxy footprint.
	for cell in [Vector2i(40, 3), Vector2i(41, 3), Vector2i(56, 3), Vector2i(57, 3), Vector2i(40, 21), Vector2i(41, 21), Vector2i(56, 21), Vector2i(57, 21)]:
		walkable_cells.erase(cell)
	astar.region = Rect2i(0, 0, MAP_COLS, MAP_ROWS)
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
	for cell_variant in walkable_cells.keys():
		var cell: Vector2i = cell_variant
		var origin := Vector2i(int(MAP_ORIGIN.x), int(MAP_ORIGIN.y)) + cell * TILE
		floor_image.fill_rect(Rect2i(origin, Vector2i(TILE, TILE)), Color("#62594e"))
		floor_image.fill_rect(Rect2i(origin, Vector2i(TILE, 1)), Color("#51483f"))
		floor_image.fill_rect(Rect2i(origin, Vector2i(1, TILE)), Color("#51483f"))
	room_texture = ImageTexture.create_from_image(floor_image)
	var cells: Array = walkable_cells.keys()
	for i in range(180):
		var cell: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
		room_decor.append({"pos": MAP_ORIGIN + Vector2(cell) * TILE + Vector2(16, 16), "r": rng.randf_range(1.0, 3.0)})

func _carve_room(x: int, y: int, width: int, height: int) -> void:
	for cy in range(y, y + height):
		for cx in range(x, x + width):
			walkable_cells[Vector2i(cx, cy)] = true

func _cell_for(pos: Vector2) -> Vector2i:
	var cell := Vector2i(floori((pos.x - MAP_ORIGIN.x) / TILE), floori((pos.y - MAP_ORIGIN.y) / TILE))
	return Vector2i(clampi(cell.x, 0, MAP_COLS - 1), clampi(cell.y, 0, MAP_ROWS - 1))

func _can_stand(pos: Vector2) -> bool:
	for offset in [Vector2(-10, -10), Vector2(10, -10), Vector2(-10, 10), Vector2(10, 10)]:
		if not walkable_cells.has(_cell_for(pos + offset)):
			return false
	return true

func _random_spawn_position() -> Vector2:
	var cells: Array = walkable_cells.keys()
	for attempt in range(40):
		var cell: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
		var candidate := MAP_ORIGIN + Vector2(cell) * TILE + Vector2(16, 16)
		if candidate.distance_to(player) > 300.0:
			return candidate
	return MAP_ORIGIN + Vector2(cells[0]) * TILE + Vector2(16, 16)

func _enemy_direction(from: Vector2, target: Vector2) -> Vector2:
	var path := astar.get_id_path(_cell_for(from), _cell_for(target))
	if path.size() > 1:
		var next_point := MAP_ORIGIN + Vector2(path[1]) * TILE + Vector2(16, 16)
		return (next_point - from).normalized()
	return (target - from).normalized()

func _make_player_sprite() -> void:
	var frames := SpriteFrames.new()
	frames.add_animation("walk")
	frames.set_animation_speed("walk", 8.0)
	frames.set_animation_loop("walk", true)
	frames.add_animation("idle")
	frames.set_animation_speed("idle", 2.0)
	frames.set_animation_loop("idle", true)
	for frame_index in range(4):
		var img := Image.create(40, 48, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		# Long dark hair silhouette and headphones.
		_paint_sprite(img, 11, 4, 18, 12, Color("#241b1b"))
		_paint_sprite(img, 8, 9, 5, 17, Color("#342322"))
		_paint_sprite(img, 27, 9, 5, 17, Color("#342322"))
		_paint_sprite(img, 8, 8, 5, 8, Color("#9b7650"))
		_paint_sprite(img, 27, 8, 5, 8, Color("#9b7650"))
		_paint_sprite(img, 10, 5, 3, 10, Color("#d1a85f"))
		_paint_sprite(img, 27, 5, 3, 10, Color("#d1a85f"))
		# Face, nose, eyes and full beard.
		_paint_sprite(img, 13, 9, 14, 14, Color("#e8b88f"))
		_paint_sprite(img, 13, 17, 14, 8, Color("#67402f"))
		_paint_sprite(img, 15, 13, 2, 2, Color("#302321"))
		_paint_sprite(img, 23, 13, 2, 2, Color("#302321"))
		_paint_sprite(img, 19, 15, 2, 3, Color("#c58c69"))
		_paint_sprite(img, 15, 20, 10, 5, Color("#38251f"))
		_paint_sprite(img, 17, 23, 6, 3, Color("#211a19"))
		# Teal hoodie, shoulders, cuffs and drawstrings.
		_paint_sprite(img, 8, 25, 24, 15, Color("#176b78"))
		_paint_sprite(img, 10, 25, 20, 3, Color("#319aa2"))
		_paint_sprite(img, 7, 28, 5, 9, Color("#238b96"))
		_paint_sprite(img, 28, 28, 5, 9, Color("#238b96"))
		_paint_sprite(img, 15, 27, 2, 8, Color("#d7c7a6"))
		_paint_sprite(img, 23, 27, 2, 8, Color("#d7c7a6"))
		_paint_sprite(img, 17, 34, 6, 5, Color("#124c59"))
		# Jeans and boots animate with a subtle alternating stride.
		var leg_shift: int = [0, 2, 0, -2][frame_index]
		_paint_sprite(img, 11, 39, 7, 6 + leg_shift, Color("#303b50"))
		_paint_sprite(img, 22, 39, 7, 6 - leg_shift, Color("#303b50"))
		_paint_sprite(img, 9, 44 + leg_shift, 9, 3, Color("#171a20"))
		_paint_sprite(img, 22, 44 - leg_shift, 9, 3, Color("#171a20"))
		# Pixel highlights give the sprite a crisp, hand-shaded finish.
		_paint_sprite(img, 12, 27, 3, 2, Color("#57c1bd"))
		_paint_sprite(img, 25, 29, 2, 5, Color("#43aeb1"))
		_paint_sprite(img, 13, 10, 3, 2, Color("#f5d0a6"))
		_paint_sprite(img, 16, 41, 2, 2, Color("#56647a"))
		var texture := ImageTexture.create_from_image(img)
		frames.add_frame("walk", texture)
		if frame_index % 2 == 0:
			frames.add_frame("idle", texture)
	player_sprite = AnimatedSprite2D.new()
	player_sprite.name = "AnimatedPlayer"
	player_sprite.sprite_frames = frames
	player_sprite.centered = true
	player_sprite.scale = Vector2(1.25, 1.25)
	player_sprite.position = player
	player_sprite.z_index = 8
	add_child(player_sprite)
	player_sprite.play("idle")

func _paint_sprite(img: Image, x: int, y: int, width: int, height: int, color: Color) -> void:
	for py in range(maxi(0, y), mini(img.get_height(), y + height)):
		for px in range(maxi(0, x), mini(img.get_width(), x + width)):
			img.set_pixel(px, py, color)

func _build_upgrade_buttons() -> void:
	if upgrade_layer != null: upgrade_layer.queue_free()
	upgrade_layer = CanvasLayer.new()
	upgrade_layer.layer = 20
	add_child(upgrade_layer)
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	upgrade_layer.add_child(overlay)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.015, 0.012, 0.01, 0.88)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(shade)
	var heading := Label.new()
	heading.text = "WAVE CLEARED  /  CHOOSE YOUR UPGRADE"
	heading.position = Vector2(0, 172)
	heading.size = Vector2(1280, 54)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 30)
	heading.add_theme_color_override("font_color", Color("#f2c16d"))
	overlay.add_child(heading)
	for i in range(upgrade_choices.size()):
		var choice: Dictionary = upgrade_choices[i]
		var button := Button.new()
		button.text = "%s\n\n%s\n\nCLICK TO SELECT" % [choice.name, choice.desc]
		button.position = Vector2(190 + i * 305, 260)
		button.size = Vector2(270, 190)
		button.add_theme_font_size_override("font_size", 19)
		button.add_theme_color_override("font_color", Color("#f5e8d4"))
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color("#352a23")
		normal.border_color = Color("#c58b4c")
		normal.set_border_width_all(3)
		normal.set_corner_radius_all(10)
		normal.content_margin_left = 14
		normal.content_margin_right = 14
		button.add_theme_stylebox_override("normal", normal)
		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color("#59402c")
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", hover)
		button.pressed.connect(_choose_upgrade.bind(i))
		overlay.add_child(button)


func _draw() -> void:
	draw_set_transform(shake_offset)
	_draw_room()
	for p in pickups: _draw_pickup(p)
	for b in bullets: draw_circle(b.pos, 5.0, Color(1.0, 0.83, 0.35))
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
	# Throne dais, back wall, banners and paired braziers are static scene decoration.
	draw_rect(Rect2(40 * TILE, MAP_ORIGIN.y + 5 * TILE, 18 * TILE, 2 * TILE), Color("#33242a"))
	draw_rect(Rect2(46 * TILE, MAP_ORIGIN.y + 7 * TILE, 7 * TILE, 3 * TILE), Color("#594044"))
	draw_rect(Rect2(47 * TILE, MAP_ORIGIN.y + 7 * TILE, 5 * TILE, 2 * TILE), Color("#8b654b"))
	draw_rect(Rect2(48 * TILE, MAP_ORIGIN.y + 6 * TILE, 3 * TILE, 2 * TILE), Color("#b18a57"))
	draw_rect(Rect2(48 * TILE + 8, MAP_ORIGIN.y + 6 * TILE + 4, 2 * TILE - 16, 2 * TILE - 8), Color("#38252a"))
	for pillar_x in [42, 55]:
		for pillar_y in [7, 17]:
			draw_rect(Rect2(pillar_x * TILE, MAP_ORIGIN.y + pillar_y * TILE, TILE, TILE * 2), Color("#766451"))
			draw_rect(Rect2(pillar_x * TILE - 4, MAP_ORIGIN.y + pillar_y * TILE, TILE + 8, 7), Color("#b18a57"))
	for brazier_x in [44, 54]:
		draw_circle(Vector2(brazier_x * TILE + 16, MAP_ORIGIN.y + 15 * TILE), 13, Color("#b94726"))
		draw_circle(Vector2(brazier_x * TILE + 16, MAP_ORIGIN.y + 15 * TILE), 6, Color("#ffb34e"))
	draw_rect(Rect2(0, 0, WORLD.x, 88), Color("#111315"))
	draw_string(ThemeDB.fallback_font, Vector2(28, 54), "THE ROACH-INFESTED COMPLEX", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#d6c6ad"))
	for d in room_decor: draw_circle(d.pos, d.r, Color(0.78, 0.66, 0.49, 0.18))

func _draw_player() -> void:
	var aim := (get_global_mouse_position() - player).normalized()
	if player_sprite != null:
		player_sprite.modulate = Color("#73d9e7") if invuln <= 0.0 or int(Time.get_ticks_msec() / 70) % 2 == 0 else Color.WHITE
	draw_circle(player + Vector2(0, 8), 15, Color(0, 0, 0, 0.28))
	draw_line(player, player + aim * 29.0, Color("#f1dfb5"), 6.0)
	draw_circle(player + aim * 29.0, 4.0, Color("#f5bb55"))
	if dash_time > 0.0: draw_arc(player, 25.0, 0, TAU, 32, Color("#5ce5ff"), 3.0)

func _draw_roach(e: Dictionary) -> void:
	var p: Vector2 = e.pos
	var r: float = e.radius
	var boss: bool = e.boss
	var shell := Color("#a44a20") if boss else Color("#668d35")
	var shell_light := Color("#e18a43") if boss else Color("#a5c65a")
	var shell_dark := Color("#51271d") if boss else Color("#344b25")
	# Ground shadow and six angular legs.
	draw_circle(p + Vector2(0, r * 0.42), r * 1.12, Color(0, 0, 0, 0.34))
	for side in [-1, 1]:
		for leg in range(3):
			var start := p + Vector2(side * r * 0.38, (leg - 1) * r * 0.35)
			var elbow := start + Vector2(side * r * 0.72, (leg - 1) * r * 0.5)
			var tip := elbow + Vector2(side * r * 0.34, (leg - 1) * r * 0.2)
			draw_line(start, elbow, shell_dark, 3.5 if boss else 2.5)
			draw_line(elbow, tip, Color("#211b18"), 2.5 if boss else 1.8)
	# Segmented abdomen, armored thorax and glossy shell.
	draw_ellipse(p + Vector2(0, r * 0.2), Vector2(r * 0.78, r * 0.86), shell_dark)
	draw_ellipse(p + Vector2(0, r * 0.05), Vector2(r * 0.69, r * 0.78), shell)
	draw_arc(p + Vector2(0, r * 0.05), r * 0.65, 0.18, PI - 0.18, 18, shell_light, 2.5)
	draw_line(p + Vector2(-r * 0.42, r * 0.18), p + Vector2(r * 0.42, r * 0.18), shell_dark, 2.0)
	draw_line(p + Vector2(-r * 0.34, r * 0.48), p + Vector2(r * 0.34, r * 0.48), shell_dark, 1.6)
	draw_ellipse(p + Vector2(0, -r * 0.58), Vector2(r * 0.52, r * 0.48), shell_light)
	draw_ellipse(p + Vector2(0, -r * 0.54), Vector2(r * 0.39, r * 0.38), shell)
	# Antennae, glowing eyes and mandibles.
	draw_line(p + Vector2(-r * 0.18, -r * 0.86), p + Vector2(-r * 0.58, -r * 1.48), shell_dark, 2.2)
	draw_line(p + Vector2(r * 0.18, -r * 0.86), p + Vector2(r * 0.58, -r * 1.48), shell_dark, 2.2)
	draw_circle(p + Vector2(-r * 0.25, -r * 0.65), 3.5 if not boss else 7.0, Color("#ff5143"))
	draw_circle(p + Vector2(r * 0.25, -r * 0.65), 3.5 if not boss else 7.0, Color("#ff5143"))
	draw_line(p + Vector2(-r * 0.2, -r * 0.28), p + Vector2(-r * 0.42, -r * 0.08), Color("#211715"), 2.0)
	draw_line(p + Vector2(r * 0.2, -r * 0.28), p + Vector2(r * 0.42, -r * 0.08), Color("#211715"), 2.0)
	if boss:
		# Crown silhouette and gold spikes make the final encounter unmistakable.
		var crown := PackedVector2Array([
			p + Vector2(-r * 0.58, -r * 0.9), p + Vector2(-r * 0.48, -r * 1.55),
			p + Vector2(-r * 0.12, -r * 1.18), p,
			p + Vector2(r * 0.12, -r * 1.18), p + Vector2(r * 0.48, -r * 1.55),
			p + Vector2(r * 0.58, -r * 0.9)
		])
		draw_colored_polygon(crown, Color("#e2b34e"))
		draw_line(p + Vector2(-r * 0.5, -r * 0.94), p + Vector2(r * 0.5, -r * 0.94), Color("#fff0a0"), 3.0)
		draw_string(ThemeDB.fallback_font, p + Vector2(-55, -r - 28), "THE ROACH KING", HORIZONTAL_ALIGNMENT_LEFT, 140, 15, Color("#ffcf72"))
		draw_rect(Rect2(p.x - 62, p.y - r - 12, 124, 7), Color("#301b18"))
		draw_rect(Rect2(p.x - 62, p.y - r - 12, 124.0 * e.hp / e.max_hp, 7), Color("#ff4d35"))
	elif e.hp < e.max_hp:
		draw_rect(Rect2(p.x - r, p.y - r - 9, r * 2, 3), Color("#301b18"))
		draw_rect(Rect2(p.x - r, p.y - r - 9, r * 2 * e.hp / e.max_hp, 3), Color("#b5e66c"))

func _draw_pickup(p: Dictionary) -> void:
	var c := Color("#65ef9b") if p.type == "heal" else Color("#f6c95d")
	draw_circle(p.pos, 12.0 + sin(Time.get_ticks_msec() * 0.008) * 2.0, c)
	draw_string(ThemeDB.fallback_font, p.pos + Vector2(-5, 5), "+" if p.type == "heal" else "R", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#18201b"))

func _draw_hud() -> void:
	draw_rect(Rect2(24, 24, 230, 48), Color(0.04, 0.04, 0.04, 0.8))
	draw_string(ThemeDB.fallback_font, Vector2(40, 54), "WAVE %02d   KILLS %d" % [wave, kills], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#f3e7d2"))
	draw_rect(Rect2(24, 80, 230, 13), Color("#3b2724"))
	draw_rect(Rect2(24, 80, 230.0 * player_hp / max_hp, 13), Color("#d95443"))
	draw_string(ThemeDB.fallback_font, Vector2(266, 92), "HP %d / %d" % [int(player_hp), int(max_hp)], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#f3e7d2"))
	draw_string(ThemeDB.fallback_font, Vector2(24, 687), "WASD move  •  MOUSE aim  •  CLICK shoot  •  SPACE dash  •  ESC pause", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#d4c2a8"))
	draw_string(ThemeDB.fallback_font, Vector2(1060, 54), "SCORE %06d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("#f3c56b"))
	draw_string(ThemeDB.fallback_font, Vector2(900, 92), "ARMOR %d%%  •  SHOTS %d" % [int(armor * 100), extra_shots + 1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#a8dce2"))
	if dash_cooldown > 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(1080, 682), "DASH %.1f" % dash_cooldown, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#76e6f2"))
	if boss_spawned and not game_over:
		for e in enemies:
			if e.boss:
				draw_rect(Rect2(410, 28, 460, 12), Color("#321c18"))
				draw_rect(Rect2(410, 28, 460.0 * e.hp / e.max_hp, 12), Color("#ed5738"))

func _draw_overlay(title: String, subtitle: String) -> void:
	draw_rect(Rect2(0, 0, WORLD.x, WORLD.y), Color(0, 0, 0, 0.72))
	draw_string(ThemeDB.fallback_font, Vector2(0, 330), title, HORIZONTAL_ALIGNMENT_CENTER, 1280, 48, Color("#f4bd6d"))
	draw_string(ThemeDB.fallback_font, Vector2(0, 378), subtitle, HORIZONTAL_ALIGNMENT_CENTER, 1280, 20, Color("#f5e8d4"))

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

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(root)
	hud_label = Label.new()
	hud_label.position = Vector2(24, 20)
	hud_label.size = Vector2(420, 32)
	hud_label.add_theme_font_size_override("font_size", 19)
	hud_label.add_theme_color_override("font_color", Color("#f3e7d2"))
	root.add_child(hud_label)
	hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(24, 56)
	hp_bar.size = Vector2(230, 14)
	hp_bar.show_percentage = false
	root.add_child(hp_bar)
	var controls := Label.new()
	controls.text = "WASD move  •  MOUSE aim  •  CLICK shoot  •  SPACE dash  •  ESC pause"
	controls.position = Vector2(24, 680)
	controls.size = Vector2(900, 24)
	controls.add_theme_font_size_override("font_size", 15)
	controls.add_theme_color_override("font_color", Color("#d4c2a8"))
	root.add_child(controls)
	overlay_label = Label.new()
	overlay_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	overlay_label.add_theme_font_size_override("font_size", 38)
	overlay_label.add_theme_color_override("font_color", Color("#f4bd6d"))
	overlay_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	overlay_label.add_theme_constant_override("shadow_offset_x", 2)
	overlay_label.add_theme_constant_override("shadow_offset_y", 2)
	overlay_label.visible = false
	root.add_child(overlay_label)
	_update_hud_ui()

func _update_hud_ui() -> void:
	if hud_label == null: return
	hud_label.text = "WAVE %02d   KILLS %d   SCORE %06d   ARMOR %d%%   SHOTS %d" % [wave, kills, score, int(armor * 100), extra_shots + 1]
	hp_bar.max_value = max_hp
	hp_bar.value = player_hp
	overlay_label.visible = paused or game_over
	if paused:
		overlay_label.text = "PAUSED\\nPress ESC to continue"
	elif game_over and player_hp <= 0.0:
		overlay_label.text = "ROOM OVERRUN\\nYou got swarmed. Press R to run it back."
	elif game_over:
		overlay_label.text = "ROOM SECURED!\\nThe giant roach is cooked. Press R to play again."

func _draw_upgrades() -> void:
	pass

func draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	draw_set_transform(center, 0.0, radii)
	draw_circle(Vector2.ZERO, 1.0, color)
	draw_set_transform(shake_offset)
