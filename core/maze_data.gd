class_name MazeData
extends RefCounted

const N = 1   # 0001
const E = 2   # 0010
const S = 4   # 0100
const W = 8   # 1000

var width: int
var height: int
var cells: Dictionary = {}   # Vector2i -> bitmask (laturile deschise)

func can_move(from: Vector2i, dir: int) -> bool:
	return 0 # controleaza daca player-ul poate merge inainte
func neighbors(cell: Vector2i) -> Array[Vector2i]:
	return [Vector2i(0, 0)] #vecinii din toate directiile
func is_wall_between(a: Vector2i, b: Vector2i) -> bool:
	return 0
static func make_test_maze(): #trebuie sa dee return MazeData(aista e labirint hard codat, pentru teste)
	pass 
