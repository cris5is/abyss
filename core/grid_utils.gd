class_name GridUtils
extends RefCounted

# dimensiunea unei celule din BLENDER(metri)
const CELL_SIZE: float = 4.0

# celula: din 2d array -> 3d pozitie pe scena
static func cell_to_world(cell: Vector2i, y_offset: float = 0.0) -> Vector3:
	return Vector3(
		cell.x * CELL_SIZE,
		y_offset,
		cell.y * CELL_SIZE
	)

# invers la cell_to world
static func world_to_cell(world_pos: Vector3) -> Vector2i:
	return Vector2i(
		round(world_pos.x / CELL_SIZE),
		round(world_pos.z / CELL_SIZE)
	)

# directii dupa biti
enum Direction {
	NORTH = 1,
	EAST = 2,
	SOUTH = 4,
	WEST = 8
}
