class_name MazeData
extends RefCounted
# scriptu ista este folosit de toti, pentru ca labirintu e bazat pe datele de aici, 
# + tot ce e legat de pozitii, directii, pozitia peretilor etc.
# alex foloseste clasa asta direct, pentru ca tu trebuie sa faci doar algoritmii, fara
# sa testezi in 3d(a sa trebuiasca sa testezi in consola) 
# ion foloseste mai mult grid_utils.gd, pentru ca tu lucrezi cu coordinatele in 3d, rotatii, pozitii
const N = 1   # 0001
const E = 2   # 0010
const S = 4   # 0100
const W = 8   # 1000

var width: int
var height: int
var cells: Dictionary = {}   # Vector2i -> bitmask (laturile deschise)

const OPPOSITE: Dictionary = {
	N: S,
	E: W,
	S: N,
	W: E
}
const DIRECTIONS: Dictionary = {
	N: Vector2i(0, -1),
	E: Vector2i(1, 0),
	S: Vector2i(0, 1),
	W: Vector2i(-1, 0)
}
func can_move(from: Vector2i, dir: int) -> bool:
	return 0 # controleaza daca player-ul poate merge inainte(in directia la care se uita)
func neighbors(cell: Vector2i) -> Array[Vector2i]:
	return [Vector2i(0, 0)] #vecinii din toate directiile la o celula
static func make_test_maze() -> MazeData:
	# aista e functie care creaza un labirint predifinit, fara algoritm (recursive backtracking)
	var maze: MazeData = MazeData.new()
	maze.width = 5
	maze.height = 5
	var spawn_cell: Vector2i = Vector2i.ZERO
	var exit_cell: Vector2i = Vector2i.ZERO
	var exit_direction: int = N # Direcția spre exterior (N, S, E, sau W)
	var hiding_spots: Array[Vector2i] = []
	# Harta biților pentru un labirint 5x5 conex
	var raw_layout: Dictionary = {
		Vector2i(0, 0): E | S,       Vector2i(1, 0): W | E,       Vector2i(2, 0): W | S,       Vector2i(3, 0): E,           Vector2i(4, 0): W | S,
		Vector2i(0, 1): N | S,       Vector2i(1, 1): S,           Vector2i(2, 1): N | S,       Vector2i(3, 1): S,           Vector2i(4, 1): N | S,
		Vector2i(0, 2): N | E,       Vector2i(1, 2): N | W | E,   Vector2i(2, 2): N | W | S,   Vector2i(3, 2): N | E,       Vector2i(4, 2): N | W,
		Vector2i(0, 3): S,           Vector2i(1, 3): E,           Vector2i(2, 3): N | W | S,   Vector2i(3, 3): S,           Vector2i(4, 3): S,
		Vector2i(0, 4): N | E,       Vector2i(1, 4): W | E,       Vector2i(2, 4): N | W | E,   Vector2i(3, 4): N | W | E,   Vector2i(4, 4): N | W
	}
	maze.cells = raw_layout
	maze.open_exit_wall(Vector2i(2, 0), N)
	maze.pick_random_center_spawn(1)
	maze.hiding_spots = [Vector2i(2, 2), Vector2i(0, 4)]
	
	return maze
