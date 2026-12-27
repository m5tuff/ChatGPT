extends SceneTree
## After import: godot --headless --path . --script tests/smoke_gameplay.gd

const Game = preload("res://scripts/game.gd")
const AtlasVisuals = preload("res://scripts/visuals/atlas_visuals.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	var game := preload("res://scenes/main.tscn").instantiate() as Game
	root.add_child(game)
	game.set_process(false)
	game.audio_player = null # Skip asynchronous audio playback during single-frame tests.
	game.rng.seed = 12345
	_check(game.player == Vector2(208, 1200) and game._can_stand(game.player), "Invalid spawn")
	_check(game.wave == 1 and game.spawn_left == 8, "Unexpected first wave")
	_check(game.enemy_atlas != null, "Enemy atlas unavailable")
	game.paused = true
	game._process(0.01)
	_check(game.overlay_label.text.get_slice("\n", 1) == "Press ESC to continue", "Pause line break")
	_check(not game.player_sprite.is_playing(), "Player continued walking while paused")
	game.paused = false
	_test_enemy_frames()
	_test_combat(game)
	_test_progression(game)
	_test_throne(game)
	_test_expansion(game)
	game.free()
	if failures == 0:
		print("Gameplay smoke checks passed.")
	quit(0 if failures == 0 else 1)


func _test_enemy_frames() -> void:
	# Use raw pixels since headless rendering cannot read back the viewport.
	var atlas := Image.new()
	var result := atlas.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/enemy_atlas.png"))
	if result != OK:
		_check(false, "Cannot decode enemy atlas")
		return
	for radius in [13.0, 17.0, 55.0, 7.0]:
		var boss: bool = radius == 55.0
		var size := roundi(radius * (3.0 if boss else 2.8))
		var first := PackedByteArray()
		var animated := false
		for i in range(4):
			var region := AtlasVisuals.enemy_region(boss, radius == 7.0, radius, i * 220)
			var frame := atlas.get_region(Rect2i(region))
			frame.resize(size, size, Image.INTERPOLATE_NEAREST)
			_check(frame.get_used_rect().has_area() and frame.get_pixel(0, 0).a == 0.0,
				"Missing silhouette or opaque background at %s" % region)
			if i == 0:
				first = frame.get_data()
			elif frame.get_data() != first:
				animated = true
		_check(animated, "Static enemy animation at radius %s" % radius)


func _shoot(game: Game, target: Vector2, damage: float) -> void:
	game.bullets.append({"pos": target, "vel": Vector2.ZERO, "life": 1.0, "damage": damage})
	game._update_bullets(0.01)
	_check(game.bullets.is_empty(), "Bullet survived impact")


func _test_combat(game: Game) -> void:
	game._spawn_roach()
	var target: Vector2 = game.enemies[0].pos
	_shoot(game, target, game.damage)
	_check(game.enemies.size() == 1 and game.enemies[0].hp == 6.0, "Incorrect hit damage")
	_shoot(game, target, game.damage)
	_check(game.enemies.is_empty() and game.kills == 1 and game.score == 100, "Kill scoring")
	game.pickups.clear() # Discard any random drop.
	game.player_hp = 50.0
	for kind in ["heal", "rapid"]:
		game.pickups.append({"pos": game.player, "type": kind, "life": 1.0})
	game._update_pickups(0.01)
	_check(game.pickups.is_empty() and game.player_hp == 78.0
		and is_equal_approx(game.fire_rate, 0.19 * 0.78), "Pickup effects")


func _test_progression(game: Game) -> void:
	game.spawn_left = 0
	game._update_wave(1.21)
	_check(game.upgrade_open and game.upgrade_choices.size() == 3, "Missing upgrade choices")
	if game.upgrade_layer == null or game.upgrade_choices.size() != 3:
		_check(false, "Missing upgrade layer or cards")
		return
	var buttons := game.upgrade_layer.find_children("*", "Button", true, false)
	_check(buttons.size() == 3, "Expected three upgrade buttons")
	if buttons.size() == 3:
		# Exercise the real signal without depending on the order of the shuffled pool.
		game.upgrade_choices[0] = game.upgrades[0]
		buttons[0].emit_signal("pressed")
		_check(not game.upgrade_open and is_equal_approx(game.damage, 26.0 * 1.45), "Damage upgrade")
		_check(game.wave == 2 and game.spawn_left == 11, "Second wave")


func _test_throne(game: Game) -> void:
	game.player = Vector2(39 * 32 + 16, 528)
	game._check_throne_entry()
	_check(not game.boss_spawned, "Early boss")
	game.player.x += 32
	game._check_throne_entry()
	game._check_throne_entry()
	_check(game.boss_spawned and game.enemies.size() == 1, "Boss must spawn exactly once")
	if game.enemies.is_empty():
		return
	var boss: Dictionary = game.enemies[0]
	_check(boss.boss and boss.hp == 1700.0, "Unexpected boss stats")
	boss.attack = 0.01
	game._update_enemies(0.02)
	_check(game.enemies.size() == 11, "Missing radial minions")
	for i in range(1, game.enemies.size()):
		_check(game.enemies[i].minion, "Incorrect minion flag")
	game.dash_time = 0.15
	game.shoot_clock = 0.19
	game.shake_offset = Vector2.ONE
	_shoot(game, boss.pos, boss.hp)
	_check(game.game_over and game.player_hp > 0 and game.score == 1600, "Victory")
	game._update_hud_ui()
	_check(game.overlay_label.text.get_slice("\n", 1).contains("Press R"), "Restart line break")
	game._restart()
	_check(game.dash_time == 0.0 and game.shoot_clock == 0.0 and game.shake == 0.0
		and game.shake_offset == Vector2.ZERO and game.camera.position == game.player, "Stale victory state")
	_check(not game.game_over and not game.boss_spawned and game.enemies.is_empty()
		and game.score == 0 and game.wave == 1 and game.damage == 26.0, "Victory restart")
	game._spawn_roach()
	game.enemies[0].pos = game.player
	game.player_hp = 1.0
	game._update_enemies(0.01)
	_check(game.game_over and game.player_hp == 0.0, "Lethal contact")
	game._update_hud_ui()
	_check(game.overlay_label.text.get_slice("\n", 1).contains("Press R"), "Restart line break")
	game._restart()
	_check(not game.game_over and game.player_hp == 100.0 and game.invuln == 0.0, "Loss restart")

func _test_expansion(g: Game) -> void:
	for i in range(3):
		g.player = g._beacon(i)
		_check(g._can_stand(g.player), "Unreachable NPC")
		g._rescue()
		g._rescue()
	_check(g.rescued.size() == 3 and g.max_hp == 125 and g.bounces == 1, "Rescue rewards")
	g._restart()
	_check(g.rescued.is_empty() and g.bounces == 0, "Rescue reset")
	for wave in range(1, 10):
		g.spawn_left = 0
		g._update_wave(1.3)
		_check(g.upgrade_open and g.upgrade_choices.size() == 3, "Missing upgrade")
		if wave == 1: _check(g.upgrade_choices[0].kind == "bounce", "First ricochet offer")
		g._choose_upgrade(0)
	g.spawn_left = 0
	g._update_wave(1.3)
	_check(g.wave == 10 and not g.upgrade_open, "Last wave")
	g._restart()
	g.walkable_cells.clear()
	for i in range(10):
		g.walkable_cells[Vector2i(i, 2)] = true
	g.player = Vector2(16, 176)
	g.weapon = "shotgun"
	g._fire_weapon(Vector2.RIGHT)
	_check(g.bullets.size() == 6, "Shotgun spread")
	g.bullets.clear()
	g.weapon = "laser"
	g.crit_chance = 0.0
	for x in [175,75,362]:
		g.enemies.append({"pos":Vector2(x,176), "radius":13.0, "hp":100.0,"boss":false})
	g._fire_weapon(Vector2.RIGHT)
	g._update_bullets(0.25)
	_check(g.bullets.is_empty() and g.enemies[0].hp < 100 and g.enemies[1].hp < 100 and g.enemies[2].hp == 100, "Laser penetration and wall")
	g.enemies.clear()
	g.bounces = 1
	g.weapon = "pistol"
	g._fire_weapon(Vector2.RIGHT)
	g._update_bullets(0.5)
	_check(g.bullets[0].vel.x < 0 and abs(g.bullets[0].pos.x - 244) < 0.02, "Bounce distance")
	g.bullets.clear()
	g.weapon = "grenade"
	g.bounces = 0
	for x in [75,116,200]:
		g.enemies.append({"pos":Vector2(x,176), "radius":13.0, "hp":20.0,"boss":false})
	g._fire_weapon(Vector2.RIGHT)
	g._update_bullets(0.2)
	_check(g.enemies.size() == 1 and g.kills == 2 and g.enemies[0].pos.x == 200 and g.pickups.size() >= 1, "Grenade blast")
	for drop in g.pickups:
		if drop.type == "weapon": g.player = drop.pos
	g._update_pickups(0.01)
	_check(g.arsenal.size() == 2 and g.weapon != "pistol", "Weapon pickup")
	g._restart()
	_check(g.weapon == "pistol" and g.arsenal.size() == 1, "Weapon reset")
