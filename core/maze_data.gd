# core/maze_data.gd
class_name MazeData
extends RefCounted

const N = 1   # 0001 - Nord
const E = 2   # 0010 - Est
const S = 4   # 0100 - Sud
const W = 8   # 1000 - Vest

var width: int
var height: int
# cells stochează: Vector2i -> Dictionary (ex: { "walls": int, "has_ink": bool })
var cells: Dictionary = {}

func _init(p_width: int = 5, p_height: int = 5):
	width = p_width
	height = p_height

# Verifică dacă poți trece dintr-o celulă în o anumită direcție
func can_move(from: Vector2i, dir: int) -> bool:
	if not cells.has(from):
		return false
	return (cells[from]["walls"] & dir) != 0

# Returnează vecinii accesibili ai unei celule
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

# Labirint fals de 3x3 pentru ziua 1, ca să poată începe toți programatorii să lucreze imediat
static func make_test_maze() -> MazeData:
	var maze = MazeData.new(3, 3)
	
	# Setăm pereții deschiși prin bitmask și adăugăm aleatoriu bălți de cerneală (has_ink)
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
	maze.print_ascii()
	print("==================================")
	print("=== VERIFICARE LABIRINT DE TEST ===")
	maze.print_box_ascii()
	print("==================================")
	return maze
func print_ascii() -> void:
	var wall_char = "⬛"
	var path_char = "⬜"
	
	# Dimensiunea grilei afișate va fi (width * 2 + 1) x (height * 2 + 1)
	for y in range(height):
		# 1. Linia de sus (pereții de Nord și colțurile)
		var top_line = ""
		for x in range(width):
			var cell = Vector2i(x, y)
			top_line += wall_char # Colțul stânga-sus
			if can_move(cell, N):
				top_line += path_char # Deschidere spre Nord
			else:
				top_line += wall_char # Perete spre Nord
		top_line += wall_char # Colțul din dreapta sus al liniei
		print(top_line)
		
		# 2. Linia din mijloc (peretele de Vest, centrul celulei, peretele de Est)
		var mid_line = ""
		for x in range(width):
			var cell = Vector2i(x, y)
			if can_move(cell, W):
				mid_line += path_char # Deschidere spre Vest
			else:
				mid_line += wall_char # Perete spre Vest
			
			mid_line += path_char # Centrul celulei (spațiu liber)
		
		# Ultimul perete din dreapta (Estul ultimei celule din rând)
		if can_move(Vector2i(width - 1, y), E):
			mid_line += path_char
		else:
			mid_line += wall_char
		print(mid_line)
	
	# 3. Linia de jos a întregului labirint (Sudul ultimului rând)
	var bottom_line = ""
	for x in range(width):
		var cell = Vector2i(x, height - 1)
		bottom_line += wall_char
		if can_move(cell, S):
			bottom_line += path_char
		else:
			bottom_line += wall_char
	bottom_line += wall_char
	print(bottom_line)
# Afișează labirintul sub formă de grilă clară cu linii și spații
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
