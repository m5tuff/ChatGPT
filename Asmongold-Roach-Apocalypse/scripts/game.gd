extends Node2D
## Asmongold's room is overrun. Hold the line.

const WORLD := Vector2(1280, 720)
const PLAYER_SPEED := 285.0
const BULLET_SPEED := 760.0
const MAX_PARTICLES := 260

var player := Vector2(640, 380)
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

func _ready() -> void:
	rng.randomize()
	_make_room()
	audio_player = AudioStreamPlayer.new()
	add_child(audio_player)
	_start_wave()
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if upgrade_open:
			upgrade_open = false
		else:
			paused = not paused
		queue_redraw()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R and game_over:
			_restart()
		if upgrade_open and event.keycode >= KEY_1 and event.keycode <= KEY_3:
			_choose_upgrade(event.keycode - KEY_1)

func _process(delta: float) -> void:
	if game_over or paused or upgrade_open:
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
	_aim_and_shoot(dt)
	_update_bullets(dt)
	_update_enemies(dt)
	_update_particles(dt)
	_update_pickups(dt)
	_update_wave(dt)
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
	player += direction * speed * dt
	player.x = clampf(player.x, 70, WORLD.x - 70)
	player.y = clampf(player.y, 100, WORLD.y - 60)

func _aim_and_shoot(dt: float) -> void:
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and shoot_clock <= 0.0:
		shoot_clock = fire_rate
		var aim := (get_global_mouse_position() - player).normalized()
		if aim.length() < 0.1: aim = Vector2.RIGHT
		bullets.append({"pos": player + aim * 25.0, "vel": aim * bullet_speed, "life": 1.4, "damage": damage})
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
		var dir := to_player.normalized()
		var speed: float = e.speed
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
			player_hp -= 14.0 if not e.boss else 28.0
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
		if p.pos.distance_to(player) < 27.0:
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
			if wave >= 5:
				_spawn_boss()
				boss_spawned = true
			else:
				_open_upgrades()

func _start_wave() -> void:
	wave += 1
	spawn_left = 5 + wave * 3
	spawn_clock = 0.4
	wave_clock = 0.0

func _spawn_roach() -> void:
	var side := rng.randi_range(0, 3)
	var pos := Vector2.ZERO
	match side:
		0: pos = Vector2(rng.randf_range(90, 1190), 105)
		1: pos = Vector2(rng.randf_range(90, 1190), 645)
		2: pos = Vector2(55, rng.randf_range(130, 630))
		_: pos = Vector2(1225, rng.randf_range(130, 630))
	var hp := 26.0 + wave * 6.0
	enemies.append({"pos": pos, "hp": hp, "max_hp": hp, "speed": rng.randf_range(72, 112) + wave * 5.0, "radius": rng.randf_range(13, 19), "boss": false, "attack": 0.0, "minion": false})

func _spawn_boss() -> void:
	boss_max_hp = 1700.0
	boss_hp = boss_max_hp
	enemies.append({"pos": Vector2(640, 125), "hp": boss_hp, "max_hp": boss_max_hp, "speed": 70.0, "radius": 55.0, "boss": true, "attack": 2.0, "minion": false})
	_burst(Vector2(640, 125), Color(0.9, 0.18, 0.06), 65, 230.0)
	shake = 24.0
	_sound(75.0, 0.85, 0.3)

func _open_upgrades() -> void:
	upgrade_open = true
	upgrades = [
		{"name": "BIG IRON", "desc": "+45% bullet damage", "kind": "damage"},
		{"name": "TURBO FINGERS", "desc": "Shoot 25% faster", "kind": "rate"},
		{"name": "SUSTAIN", "desc": "+35 max health and heal", "kind": "health"},
		{"name": "HOT LEAD", "desc": "+20% bullet speed", "kind": "speed"},
		{"name": "DASH TECH", "desc": "Dash recharges faster", "kind": "dash"}
	]
	_sound(660.0, 0.22, 0.18)

func _choose_upgrade(index: int) -> void:
	if index < 0 or index >= upgrades.size(): return
	match upgrades[index].kind:
		"damage": damage *= 1.45
		"rate": fire_rate = maxf(0.07, fire_rate * 0.75)
		"health":
			max_hp += 35.0
			player_hp = minf(max_hp, player_hp + 55.0)
		"speed": bullet_speed *= 1.2
		"dash": dash_cooldown = 0.0
	upgrade_open = false
	_start_wave()

func _restart() -> void:
	player = Vector2(640, 380)
	player_hp = 100.0
	max_hp = 100.0
	fire_rate = 0.19
	damage = 26.0
	bullet_speed = BULLET_SPEED
	dash_cooldown = 0.0
	wave = 0
	kills = 0
	score = 0
	boss_spawned = false
	game_over = false
	paused = false
	upgrade_open = false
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
	for i in range(95):
		room_decor.append({"pos": Vector2(rng.randf_range(65, 1215), rng.randf_range(115, 655)), "r": rng.randf_range(1.0, 3.0)})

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
	_draw_hud()
	if upgrade_open: _draw_upgrades()
	if paused: _draw_overlay("PAUSED", "Press ESC to continue")
	if game_over:
		if player_hp <= 0.0: _draw_overlay("ROOM OVERRUN", "You got swarmed. Press R to run it back.")
		else: _draw_overlay("ROOM SECURED!", "The giant roach is cooked. Press R to play again.")

func _draw_room() -> void:
	draw_rect(Rect2(Vector2.ZERO, WORLD), Color("#241f1c"))
	for x in range(0, 1280, 48):
		draw_line(Vector2(x, 90), Vector2(x, 720), Color(0.32, 0.27, 0.23, 0.28), 1.0)
	for y in range(90, 720, 48):
		draw_line(Vector2(0, y), Vector2(1280, y), Color(0.32, 0.27, 0.23, 0.28), 1.0)
	draw_rect(Rect2(0, 0, 1280, 88), Color("#151311"))
	draw_string(ThemeDB.fallback_font, Vector2(28, 54), "THE ROOM", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#d6c6ad"))
	draw_rect(Rect2(22, 104, 1236, 594), Color("#776b5e"), false, 5.0)
	for d in room_decor:
		draw_circle(d.pos, d.r, Color(0.78, 0.66, 0.49, 0.18))
	# Desk, monitor, chair and legendary clutter.
	draw_rect(Rect2(440, 105, 400, 55), Color("#573b2c"))
	draw_rect(Rect2(535, 68, 210, 42), Color("#10171c"))
	draw_rect(Rect2(550, 76, 180, 25), Color("#4b8c8a"))
	draw_rect(Rect2(80, 175, 150, 88), Color("#3d3027"))
	draw_rect(Rect2(1030, 500, 140, 80), Color("#49352b"))
	draw_circle(Vector2(640, 420), 52, Color("#3b3028"))
	draw_circle(Vector2(640, 420), 42, Color("#554338"))
	draw_string(ThemeDB.fallback_font, Vector2(495, 190), "DO NOT LET THEM IN", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#c59b75"))

func _draw_player() -> void:
	var aim := (get_global_mouse_position() - player).normalized()
	var color := Color("#73d9e7") if invuln <= 0.0 or int(Time.get_ticks_msec() / 70) % 2 == 0 else Color("#ffffff")
	draw_circle(player + Vector2(0, 5), 18, Color(0, 0, 0, 0.3))
	draw_circle(player, 16, Color("#262f35"))
	draw_circle(player, 12, color)
	draw_line(player, player + aim * 29.0, Color("#f1dfb5"), 6.0)
	draw_circle(player + aim * 29.0, 4.0, Color("#f5bb55"))
	if dash_time > 0.0:
		draw_arc(player, 25.0, 0, TAU, 32, Color("#5ce5ff"), 3.0)

func _draw_roach(e: Dictionary) -> void:
	var p: Vector2 = e.pos
	var r: float = e.radius
	var boss: bool = e.boss
	var shell := Color("#a44a20") if boss else Color("#5b842b")
	draw_circle(p + Vector2(0, 4), r + 2, Color(0, 0, 0, 0.3))
	for side in [-1, 1]:
		for leg in range(3):
			var start := p + Vector2(side * r * 0.48, (leg - 1) * r * 0.38)
			var endp := start + Vector2(side * r * 0.9, (leg - 1) * r * 0.75)
			draw_line(start, endp, Color("#35251c"), 3.0 if boss else 2.0)
	draw_ellipse(p, Vector2(r * 0.85, r * 1.1), shell)
	draw_ellipse(p + Vector2(0, r * 0.35), Vector2(r * 0.65, r * 0.58), Color("#37251c"))
	draw_arc(p, r * 0.75, 0.2, PI - 0.2, 20, Color("#d38b43"), 2.0)
	draw_circle(p + Vector2(-r * 0.3, -r * 0.7), 3.5 if not boss else 7.0, Color("#ff5042"))
	draw_circle(p + Vector2(r * 0.3, -r * 0.7), 3.5 if not boss else 7.0, Color("#ff5042"))
	draw_line(p + Vector2(-r * 0.2, -r), p + Vector2(-r * 0.65, -r * 1.7), Color("#2d2018"), 2.0)
	draw_line(p + Vector2(r * 0.2, -r), p + Vector2(r * 0.65, -r * 1.7), Color("#2d2018"), 2.0)
	if boss:
		draw_string(ThemeDB.fallback_font, p + Vector2(-55, -r - 20), "THE ROACH KING", HORIZONTAL_ALIGNMENT_LEFT, 140, 15, Color("#ffb35a"))
		draw_rect(Rect2(p.x - 62, p.y - r - 12, 124, 7), Color("#301b18"))
		draw_rect(Rect2(p.x - 62, p.y - r - 12, 124.0 * e.hp / e.max_hp, 7), Color("#ff4d35"))
	elif e.hp < e.max_hp:
		draw_rect(Rect2(p.x - r, p.y - r - 9, r * 2, 3), Color("#301b18"))
		draw_rect(Rect2(p.x - r, p.y - r - 9, r * 2 * e.hp / e.max_hp, 3), Color("#9fe05d"))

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

func _draw_upgrades() -> void:
	draw_rect(Rect2(0, 0, WORLD.x, WORLD.y), Color(0, 0, 0, 0.82))
	draw_string(ThemeDB.fallback_font, Vector2(0, 185), "WAVE CLEARED — PICK AN UPGRADE", HORIZONTAL_ALIGNMENT_CENTER, 1280, 32, Color("#f2c16d"))
	var choices := [0, 1, 2]
	for i in range(3):
		var u: Dictionary = upgrades[(i + wave) % upgrades.size()]
		var rect := Rect2(190 + i * 305, 260, 270, 180)
		draw_rect(rect, Color("#352a23"))
		draw_rect(rect, Color("#c58b4c"), false, 3.0)
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(20, 54), "%d. %s" % [i + 1, u.name], HORIZONTAL_ALIGNMENT_LEFT, 240, 20, Color("#f5c46e"))
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(20, 98), u.desc, HORIZONTAL_ALIGNMENT_LEFT, 240, 16, Color("#e8ddc8"))
	draw_string(ThemeDB.fallback_font, Vector2(0, 500), "Press 1, 2, or 3 to choose", HORIZONTAL_ALIGNMENT_CENTER, 1280, 19, Color("#f2e7d6"))

func draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	draw_set_transform(center, 0.0, radii)
	draw_circle(Vector2.ZERO, 1.0, color)
	draw_set_transform(shake_offset)
