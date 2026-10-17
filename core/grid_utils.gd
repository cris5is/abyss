# core/grid_utils.gd
class_name GridUtils
extends RefCounted

# Dimensiunea unei celule în metri (trebuie să corespundă cu dimensiunea modelelor din Blender)
const CELL_SIZE: float = 4.0

# Convertește o celulă de pe grilă (Vector2i) în poziție 3D în lume (Vector3)
static func cell_to_world(cell: Vector2i, y_offset: float = 0.0) -> Vector3:
	return Vector3(
		cell.x * CELL_SIZE,
		y_offset,
		cell.y * CELL_SIZE
	)

# Convertește o poziție 3D din lume înapoi în celulă de pe grilă (Vector2i)
static func world_to_cell(world_pos: Vector3) -> Vector2i:
	return Vector2i(
		round(world_pos.x / CELL_SIZE),
		round(world_pos.z / CELL_SIZE)
	)

# Direcțiile cardinale pentru mișcarea pe grilă în 3D
enum Direction {
	NORTH = 1,
	EAST = 2,
	SOUTH = 4,
	WEST = 8
}
