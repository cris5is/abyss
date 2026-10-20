class_name MazeData
extends RefCounted

const N = 1   # 0001 nord
const E = 2   # 0010 est
const S = 4   # 0100 sud
const W = 8   # 1000 vest

var width: int
var height: int
# cells stochează: Vector2i -> Dictionary (ex: { "walls": int, "has_ink": bool })
var cells: Dictionary = {}

func _init(p_width: int = 5, p_height: int = 5):
	width = p_width
	height = p_height

# check daca nui perete in directia dir
func can_move(from: Vector2i, dir: int) -> bool:
	if not cells.has(from):
		return false
	return (cells[from]["walls"] & dir) != 0

func neighbors(cell: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not cells.has(cell):
		return result
	
	var walls = cells[cell]["walls"]
	if (walls & N) != 0: result.append(cell + Vector2i(0, -1))
	if (walls & E) != 0: result.append(cell + Vector2i(1, 0))
	if (walls & S) != 0: result.append(cell + Vector2i(0, 1))
	if (walls & W) != 0: result.append(cell + Vector2i(-1, 0))
	
	return result

static func make_test_maze() -> MazeData:
	var maze = MazeData.new(3, 3)
	
	maze.cells[Vector2i(0, 0)] = { "walls": E | S, "has_ink": true }
	maze.cells[Vector2i(1, 0)] = { "walls": W | E, "has_ink": false }
	maze.cells[Vector2i(2, 0)] = { "walls": W | S, "has_ink": false }
	
	maze.cells[Vector2i(0, 1)] = { "walls": N | S, "has_ink": false }
	maze.cells[Vector2i(1, 1)] = { "walls": N | E, "has_ink": true }
	maze.cells[Vector2i(2, 1)] = { "walls": N | W, "has_ink": false }
	
	maze.cells[Vector2i(0, 2)] = { "walls": N | E, "has_ink": false }
	maze.cells[Vector2i(1, 2)] = { "walls": W | E, "has_ink": false }
	maze.cells[Vector2i(2, 2)] = { "walls": W, "has_ink": true }
	print("=== VERIFICARE LABIRINT DE TEST ===")
	maze.print_box_ascii()
	return maze

func print_box_ascii() -> void:
	print("--- HARTA LABIRINTULUI (GRID CLAR) ---")
	
	# Linia de sus a întregului labirint
	var top_line = "+"
	for x in range(width):
		top_line += "---+"
	print(top_line)
	
	for y in range(height):
		var cell_line = "|"
		var bottom_line = "+"
		
		for x in range(width):
			var cell = Vector2i(x, y)
			
			# Interiorul celulei (dacă are cerneală o marchem cu * , altfel spațiu gol)
			if cells.has(cell) and cells[cell].get("has_ink", false):
				cell_line += " . " # Punct pentru baltă de cerneală
			else:
				cell_line += "   " # Celulă goală / spațiu de trecere
			
			# Peretele din dreapta (Est)
			if can_move(cell, E):
				cell_line += " "  # Deschidere (făr' de perete)
			else:
				cell_line += "|"  # Perete vertical
			
			# Peretele de jos (Sud)
			if can_move(cell, S):
				bottom_line += "   +" # Deschidere spre jos
			else:
				bottom_line += "---+" # Perete orizontal jos
		
		print(cell_line)
		print(bottom_line)
	print("---------------------------------------")
