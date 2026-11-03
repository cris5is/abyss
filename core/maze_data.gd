class_name MazeData
extends RefCounted

const N = 1   # 0001 nord
const E = 2   # 0010 est
const S = 4   # 0100 sud
const W = 8   # 1000 vest

var width: int
var height: int
# cells stochează: Vector2i -> Dictionary (ex: { "open": int, "has_ink": bool , "closet_dir":int})
var cells: Dictionary = {}
const DIRECTION_DATA = [
	{ "name": "Nord", "dir": Vector2i(0, -1), "bit": N, "opp":S},
	{ "name": "Est",  "dir": Vector2i(1, 0),  "bit": E, "opp":W },
	{ "name": "Sud",  "dir": Vector2i(0, 1),  "bit": S, "opp":N },
	{ "name": "Vest", "dir": Vector2i(-1, 0), "bit": W, "opp":E }
]
func _init(p_width: int = 5, p_height: int = 5):
	width = p_width
	height = p_height

# check daca nui perete in directia dir
func can_move(from: Vector2i, dir: int) -> bool:
	if not cells.has(from):
		return false
	return (cells[from]["open"] & dir) != 0

func neighbors(cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not cells.has(cell):
		return result
	
	var walls = cells[cell]["open"]
	if (walls & N) != 0: result.append(cell + Vector2i(0, -1))
	if (walls & E) != 0: result.append(cell + Vector2i(1, 0))
	if (walls & S) != 0: result.append(cell + Vector2i(0, 1))
	if (walls & W) != 0: result.append(cell + Vector2i(-1, 0))
	
	return result

static func make_test_maze() -> MazeData:
	var maze = MazeData.new(3, 3)
	
	maze.cells[Vector2i(0, 0)] = { "open": E | S, "has_ink": true , "closet_dir":2}
	maze.cells[Vector2i(1, 0)] = { "open": W | E, "has_ink": false, "closet_dir":1 }
	maze.cells[Vector2i(2, 0)] = { "open": W | S, "has_ink": false , "closet_dir":0}
	
	maze.cells[Vector2i(0, 1)] = { "open": N | S, "has_ink": false , "closet_dir":1}
	maze.cells[Vector2i(1, 1)] = { "open": N | E, "has_ink": true , "closet_dir":0}
	maze.cells[Vector2i(2, 1)] = { "open": N | W, "has_ink": false , "closet_dir":4}
	
	maze.cells[Vector2i(0, 2)] = { "open": N | E, "has_ink": false , "closet_dir":0}
	maze.cells[Vector2i(1, 2)] = { "open": W | E, "has_ink": false , "closet_dir":8}
	maze.cells[Vector2i(2, 2)] = { "open": W, "has_ink": true, "closet_dir":0 }
	maze.print_box_ascii()
	return maze
	
func get_closet_dir(cell: Vector2i) -> int:
	if cells.has(cell) and cells[cell].has("closet_dir"):
		return cells[cell]["closet_dir"]
	return 0
	
func print_box_ascii() -> void:
	var top_line = "+"
	for x in range(width):
		top_line += "---+"
	print(top_line)
	
	for y in range(height):
		var cell_line = "|"
		var bottom_line = "+"
		
		for x in range(width):
			var cell = Vector2i(x, y)
			
			if cells.has(cell) and cells[cell].get("has_ink", false) and cells[cell].get("closet_dir", 0) == 0 :
				cell_line += " . "
			elif cells.has(cell) and cells[cell].get("closet_dir", 0) != 0:
				match cells[cell].get("closet_dir", 0):
					1:
						cell_line += " C "
					2:
						cell_line += "  C"
					4:
						cell_line += " Q "
					8: cell_line += "C  "
			else:
				cell_line += "   "
			if can_move(cell, E):
				cell_line += " "
			else:
				cell_line += "|"
			

			if can_move(cell, S):
				bottom_line += "   +"
			else:
				bottom_line += "---+"
		
		print(cell_line)
		print(bottom_line)
	print("---------------------------------------")
