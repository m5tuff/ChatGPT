extends RefCounted
## Atlas layout and visual setup. No input, simulation, or gameplay state.

const CELL_SIZE := 128
const THRONE_REGION := Rect2(640, 0, 128, 128)
const PILLAR_REGION := Rect2(640, 128, 128, 128)
const BRAZIER_REGION := Rect2(768, 512, 128, 128)
const BANNER_REGION := Rect2(896, 0, 128, 128)
const DECOR_REGION := Rect2(0, 128, 128, 128)


static func create_player_sprite(atlas: Texture2D, player_position: Vector2) -> AnimatedSprite2D:
	# Four adjacent 128x128 cells form the walk cycle; every other frame is idle.
	var frames := SpriteFrames.new()
	frames.add_animation("walk")
	frames.set_animation_speed("walk", 8.0)
	frames.set_animation_loop("walk", true)
	frames.add_animation("idle")
	frames.set_animation_speed("idle", 2.0)
	frames.set_animation_loop("idle", true)
	for frame_index in range(4):
		var frame := AtlasTexture.new()
		frame.atlas = atlas
		frame.region = Rect2(frame_index * CELL_SIZE, 0, CELL_SIZE, CELL_SIZE)
		frames.add_frame("walk", frame)
		if frame_index % 2 == 0:
			frames.add_frame("idle", frame)
	var player_sprite := AnimatedSprite2D.new()
	player_sprite.name = "AnimatedPlayer"
	player_sprite.sprite_frames = frames
	player_sprite.centered = true
	player_sprite.scale = Vector2(0.58, 0.58)
	player_sprite.position = player_position
	player_sprite.z_index = 8
	return player_sprite


static func enemy_region(is_boss: bool, is_minion: bool, radius: float, ticks_msec: int) -> Rect2:
	# Atlas rows: common, plated, king, larva; each row contains four frames.
	var enemy_kind := 2 if is_boss else (3 if is_minion else (1 if radius > 16.0 else 0))
	var frame_index := int(ticks_msec / 220) % 4
	return Rect2(frame_index * CELL_SIZE, enemy_kind * CELL_SIZE, CELL_SIZE, CELL_SIZE)
