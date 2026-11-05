class_name GridUtils
extends RefCounted

const CELL_SIZE: float = 8

static func cell_to_world(cell: Vector2i, y_offset: float = 0.0) -> Vector3:
	return Vector3(
		cell.x * CELL_SIZE,
		y_offset,
		cell.y * CELL_SIZE
	)

static func world_to_cell(world_pos: Vector3) -> Vector2i:
	return Vector2i(
		round(world_pos.x / CELL_SIZE),
		round(world_pos.z / CELL_SIZE)
	)

enum Direction {
	NORTH = 1,
	EAST = 2,
	SOUTH = 4,
	WEST = 8
}
