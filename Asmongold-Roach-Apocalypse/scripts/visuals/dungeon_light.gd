extends RefCounted
## Bake once into the existing room texture. No lights or draws in the frame loop.

const ENVIRONMENT = preload("res://assets/environment_atlas.png")
const TILE := 32
const ORIGIN := Vector2i(0, 96)
const SIZE := Vector2i(TILE, TILE)
const AMBIENT := [
	Vector2i(6, 34), Vector2i(18, 24), Vector2i(11, 15),
	Vector2i(27, 11), Vector2i(34, 20), Vector2i(48, 7),
]
const BRAZIERS := [Vector2i(44, 15), Vector2i(54, 15)]


static func apply(image: Image, walkable_cells: Dictionary) -> void:
	var stone := ENVIRONMENT.get_image().get_region(Rect2i(0, 0, 384, 128))
	# Keep the atlas's original two-pixel clusters. Vary whole slabs, never the RNG.
	for cell: Vector2i in walkable_cells:
		var pos := ORIGIN + cell * TILE
		var slab := ((cell.x >> 2) + (cell.y >> 2) * 2) % 3
		var src := Vector2i(slab * 128 + pos.x % 128, pos.y % 128)
		image.blit_rect(stone, Rect2i(src, SIZE), pos)
		# Recess the north and west edges, with a thin lip catching the light.
		if not walkable_cells.has(cell + Vector2i.UP):
			image.fill_rect(Rect2i(pos, Vector2i(TILE, 6)), Color("#2c253f"))
			image.fill_rect(Rect2i(pos + Vector2i(0, 6), Vector2i(TILE, 2)), Color("#716184"))
		if not walkable_cells.has(cell + Vector2i.LEFT):
			image.fill_rect(Rect2i(pos, Vector2i(4, TILE)), Color("#332a47"))
			image.fill_rect(Rect2i(pos + Vector2i(4, 0), Vector2i(2, TILE)), Color("#625578"))
	_cast(image, walkable_cells, AMBIENT, Color("#298e96"), 0.45)
	_cast(image, walkable_cells, BRAZIERS, Color("#ff9040"), 0.58)


static func _cast(image: Image, cells: Dictionary, sources: Array, tint: Color, strength: float) -> void:
	# A reusable stepped falloff stamp, clipped to floor so light never crosses a wall.
	var stamp := Image.create(72, 72, false, Image.FORMAT_RGBA8)
	for y in range(72):
		for x in range(72):
			var distance := Vector2(x, y).distance_to(Vector2(35.5, 35.5))
			var falloff := maxf(0.0, 1.0 - distance / 36.0)
			stamp.set_pixel(x, y, Color(tint, snappedf(strength * falloff * falloff, 0.035)))
	stamp.resize(TILE * 9, TILE * 9, Image.INTERPOLATE_NEAREST)
	for center: Vector2i in sources:
		for y in range(9):
			for x in range(9):
				var offset := Vector2i(x, y)
				var cell := center + offset - Vector2i(4, 4)
				if cells.has(cell):
					image.blend_rect(stamp, Rect2i(offset * TILE, SIZE), ORIGIN + cell * TILE)
