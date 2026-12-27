extends SceneTree
## Focused regression checks for the extracted modules.
## Run after importing the project: godot --headless --path . --script tests/smoke_modules.gd

const DungeonLayout = preload("res://scripts/world/dungeon_layout.gd")
const AtlasVisuals = preload("res://scripts/visuals/atlas_visuals.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_dungeon_layout()
	_test_atlas_layout()
	if failures == 0:
		print("Module smoke checks passed.")
	quit(0 if failures == 0 else 1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func _test_dungeon_layout() -> void:
	var cells: Dictionary = {}
	DungeonLayout.carve_dungeon(cells)
	_check(cells.size() == 1361, "Extended walkable cell count changed.")
	# Hash the ordered keys, not just the set: decoration and spawning index
	# into this order when drawing from the game's RNG.
	var ordered_checksum := 0
	for key in cells.keys():
		var cell: Vector2i = key
		ordered_checksum = (ordered_checksum * 31 + cell.x + 60 * cell.y) % 2147483647
	_check(ordered_checksum == 505635580, "Extended dungeon geometry or insertion order changed.")
	_check(cells.has(Vector2i(6, 34)), "Player entrance is no longer walkable.")
	_check(cells.has(Vector2i(49, 13)), "Boss position is no longer walkable.")
	_check(not cells.has(Vector2i(40, 3)), "Throne recess was filled in.")


func _load_atlas(path: String, expected_size: Vector2i) -> Texture2D:
	var texture: Texture2D = load(path) as Texture2D
	_check(texture != null, "Could not load atlas: " + path)
	if texture != null:
		_check(Vector2i(texture.get_width(), texture.get_height()) == expected_size,
			"Unexpected atlas dimensions: " + path)
	return texture


func _test_atlas_layout() -> void:
	var player_atlas := _load_atlas("res://assets/player_atlas.png", Vector2i(512, 256))
	_load_atlas("res://assets/enemy_atlas.png", Vector2i(512, 512))
	_load_atlas("res://assets/environment_atlas.png", Vector2i(1024, 1024))
	if player_atlas != null:
		var spawn := Vector2(208, 1200)
		var sprite := AtlasVisuals.create_player_sprite(player_atlas, spawn)
		var frames := sprite.sprite_frames
		_check(sprite.name == &"AnimatedPlayer" and sprite.centered and sprite.position == spawn,
			"Player sprite placement changed.")
		_check(sprite.scale.is_equal_approx(Vector2(0.58, 0.58)) and sprite.z_index == 8,
			"Player sprite scale or draw order changed.")
		_check(frames.get_frame_count("walk") == 4 and frames.get_frame_count("idle") == 2,
			"Unexpected player animation frame count.")
		_check(frames.get_animation_speed("walk") == 8.0 and frames.get_animation_speed("idle") == 2.0,
			"Player animation frequency changed.")
		_check(frames.get_animation_loop("walk") and frames.get_animation_loop("idle"),
			"Player animation loop setting changed.")
		if frames.get_frame_count("walk") == 4 and frames.get_frame_count("idle") == 2:
			for i in range(4):
				var frame := frames.get_frame_texture("walk", i) as AtlasTexture
				_check(frame != null and frame.atlas == player_atlas
					and frame.region == Rect2(i * 128, 0, 128, 128), "Invalid walk frame.")
			for i in range(2):
				var frame := frames.get_frame_texture("idle", i) as AtlasTexture
				_check(frame != null and frame.atlas == player_atlas
					and frame.region == Rect2(i * 256, 0, 128, 128), "Invalid idle frame.")
		sprite.free()

	# All four frame columns and all four rows, including boss precedence and
	# the exact normal/plated radius split.
	for i in range(4):
		var ticks := i * 220
		_check(AtlasVisuals.enemy_region(false, false, 16.0, ticks) == Rect2(i * 128, 0, 128, 128),
			"Common roach atlas mapping changed.")
		_check(AtlasVisuals.enemy_region(false, false, 16.01, ticks) == Rect2(i * 128, 128, 128, 128),
			"Plated roach atlas mapping changed.")
		_check(AtlasVisuals.enemy_region(true, true, 55.0, ticks) == Rect2(i * 128, 256, 128, 128),
			"King atlas mapping or precedence changed.")
		_check(AtlasVisuals.enemy_region(false, true, 7.0, ticks) == Rect2(i * 128, 384, 128, 128),
			"Larva atlas mapping changed.")
	_check(AtlasVisuals.enemy_region(false, false, 16.0, 219) == Rect2(0, 0, 128, 128),
		"Enemy frame length changed.")
	_check(AtlasVisuals.enemy_region(false, false, 16.0, 880) == Rect2(0, 0, 128, 128),
		"Enemy frame wrap changed.")

	_check(AtlasVisuals.THRONE_REGION == Rect2(640, 0, 128, 128), "Throne atlas region changed.")
	_check(AtlasVisuals.PILLAR_REGION == Rect2(640, 128, 128, 128), "Pillar atlas region changed.")
	_check(AtlasVisuals.BRAZIER_REGION == Rect2(768, 512, 128, 128), "Brazier atlas region changed.")
	_check(AtlasVisuals.BANNER_REGION == Rect2(896, 0, 128, 128), "Banner atlas region changed.")
	_check(AtlasVisuals.DECOR_REGION == Rect2(0, 128, 128, 128), "Decor atlas region changed.")
