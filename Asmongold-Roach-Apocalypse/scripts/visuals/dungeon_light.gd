extends RefCounted
## Bake once into the existing room texture. No lights or draws in the frame loop.

const ENVIRONMENT = preload("res://assets/environment_atlas.png")
const TILE := 32
const ORIGIN := Vector2i(0, 96)
const SIZE := Vector2i(TILE, TILE)
# Linear indices in the 8 by 8 environment sheet, grouped by material.
const STONE := [0, 1, 2, 9, 11, 12, 16, 17, 18, 24, 25, 26, 28, 32, 33, 34, 36, 40, 41, 44, 48, 49, 50, 52, 56, 57, 58]
const CARPET := [3, 4, 19, 27, 35, 43, 51, 59]
const WATER := [10, 20, 42, 60]
const WALL := [14, 23, 45, 37]
const AMBIENT := [
	Vector2i(6, 34), Vector2i(18, 24), Vector2i(11, 15),
	Vector2i(27, 11), Vector2i(34, 20), Vector2i(48, 7),
	Vector2i(47, 32), Vector2i(40, 28), Vector2i(55, 36),
]
const BRAZIERS := [
	Vector2i(44, 15), Vector2i(54, 15), Vector2i(4, 29),
	Vector2i(9, 29), Vector2i(18, 31), Vector2i(27, 31),
	Vector2i(7, 2), Vector2i(16, 2),
]


static func apply(image: Image, walkable_cells: Dictionary) -> void:
	var atlas := ENVIRONMENT.get_image()
	var small := atlas.duplicate() as Image
	small.resize(256, 256, Image.INTERPOLATE_NEAREST)
	var medium := atlas.duplicate() as Image
	medium.resize(512, 512, Image.INTERPOLATE_NEAREST)
	for y in range(40):
		for x in range(60):
			var cell := Vector2i(x, y)
			var pos := ORIGIN + cell * TILE
			if walkable_cells.has(cell):
				# Use all four quarters of each slab; vary the material without RNG.
				var index: int = STONE[((x >> 1) + (y >> 1) * 11) % STONE.size()]
				var offset := Vector2i(x % 2, y % 2) * TILE
				image.blit_rect(medium, Rect2i(_source(index, 64) + offset, SIZE), pos)
			elif y >= 29 and y <= 35 and x >= 42 and x <= 53:
				var water: int = WATER[(x + 3 * y) % 4]
				image.blit_rect(small, Rect2i(_source(water, TILE), SIZE), pos)
				for direction: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
					if walkable_cells.has(cell + direction):
						var axis: Vector2i = direction.abs()
						var rim: Vector2i = pos + (Vector2i.ONE + direction) * 13 * axis
						var strip := SIZE - axis * 26
						image.fill_rect(Rect2i(rim, strip), Color("#1b3245"))
						image.fill_rect(Rect2i(rim + axis * 2, strip - axis * 4), Color("#52828b"))
			elif _borders_floor(walkable_cells, cell):
				_prop(image, small, WALL[(x + y) % 4], cell)
				image.fill_rect(Rect2i(pos, Vector2i(TILE, 3)), Color("#77678b"))
				image.fill_rect(Rect2i(pos + Vector2i(0, 28), Vector2i(TILE, 4)), Color("#120f23"))

	# Ceremonial runners lead from the gatehouse to the two shrines.
	for run in [Rect2i(6, 30, 2, 10), Rect2i(11, 2, 2, 8), Rect2i(47, 4, 2, 18)]:
		for y in range(run.position.y, run.end.y, 2):
			_prop(image, medium, CARPET[(y >> 1) % 8], Vector2i(run.position.x, y))
	# Closed arches, banners and piers occupy blocked wall cells only.
	for item in [
		[15, 11, 12], [31, 22, 31], [53, 47, 25],
		[7, 3, 29], [39, 10, 29], [55, 17, 31],
		[6, 1, 32], [13, 12, 32], [37, 17, 36], [54, 28, 36],
		[8, 3, 39], [21, 10, 39], [29, 17, 37], [46, 28, 37], [61, 13, 21],
		[22, 1, 35], [30, 9, 12], [47, 24, 8],
	]:
		_prop(image, small, item[0], Vector2i(item[1], item[2]))
	for i in range(2, BRAZIERS.size()):
		_prop(image, small, 38 if i % 2 else 62, BRAZIERS[i])
	_prop(image, medium, 63, Vector2i(11, 2))
	_prop(image, atlas, 5, Vector2i(46, 5))
	_cast(image, walkable_cells, AMBIENT, Color("#298e96"), 0.45)
	_cast(image, walkable_cells, BRAZIERS, Color("#ff9040"), 0.58)


static func _source(index: int, size: int) -> Vector2i:
	return Vector2i(index % 8, index >> 3) * size


static func _prop(image: Image, sheet: Image, index: int, cell: Vector2i) -> void:
	var size := sheet.get_width() >> 3
	image.blend_rect(sheet, Rect2i(_source(index, size), Vector2i(size, size)), ORIGIN + cell * TILE)


static func _borders_floor(cells: Dictionary, cell: Vector2i) -> bool:
	for direction in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN,
			Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		if cells.has(cell + direction):
			return true
	return false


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
