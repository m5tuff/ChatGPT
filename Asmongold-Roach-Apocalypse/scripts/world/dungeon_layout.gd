extends RefCounted
## Ordered floor-plan geometry. No scene nodes, textures, or random draws.
## Caller clears the dictionary before carving. Insertion order matters to
## the run's later seeded decoration and random spawn selection.

static func carve_dungeon(walkable_cells: Dictionary) -> void:
	# Hand-shaped dungeon: a long entry approach, crooked connectors, irregular side chambers,
	# and a broad throne hall at the far end. Rooms deliberately overlap their corridors.
	# Long entrance corridor rising from the southern gate.
	_carve_room(walkable_cells, 5, 29, 4, 11)
	_carve_room(walkable_cells, 6, 24, 3, 7)
	# First crooked junction and broad, uneven barracks chamber.
	_carve_room(walkable_cells, 7, 23, 16, 5)
	_carve_room(walkable_cells, 14, 20, 12, 8)
	_carve_room(walkable_cells, 18, 22, 12, 7)
	# Side crypt with a narrow neck.
	_carve_room(walkable_cells, 10, 15, 3, 7)
	_carve_room(walkable_cells, 8, 13, 9, 5)
	# Long eastbound gallery, with a dog-leg before the central hall.
	_carve_room(walkable_cells, 24, 23, 12, 3)
	_carve_room(walkable_cells, 32, 18, 4, 8)
	_carve_room(walkable_cells, 30, 15, 13, 4)
	# Uneven central chamber and a northern side alcove.
	_carve_room(walkable_cells, 21, 9, 13, 8)
	_carve_room(walkable_cells, 25, 7, 7, 5)
	_carve_room(walkable_cells, 34, 11, 12, 4)
	_carve_room(walkable_cells, 42, 8, 5, 8)
	# Final approach: a long, narrow ceremonial corridor.
	_carve_room(walkable_cells, 43, 12, 12, 3)
	_carve_room(walkable_cells, 52, 10, 4, 8)
	# Huge throne room with stepped side wings and a wide central floor.
	_carve_room(walkable_cells, 40, 3, 18, 20)
	_carve_room(walkable_cells, 38, 6, 4, 14)
	_carve_room(walkable_cells, 44, 2, 10, 2)
	# Carve two shallow recesses into the throne hall silhouette for a less boxy footprint.
	for cell in [Vector2i(40, 3), Vector2i(41, 3), Vector2i(56, 3), Vector2i(57, 3), Vector2i(40, 21), Vector2i(41, 21), Vector2i(56, 21), Vector2i(57, 21)]:
		walkable_cells.erase(cell)


static func _carve_room(walkable_cells: Dictionary, x: int, y: int, width: int, height: int) -> void:
	for cy in range(y, y + height):
		for cx in range(x, x + width):
			walkable_cells[Vector2i(cx, cy)] = true
