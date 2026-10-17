# maze/generation/loop_adder.gd
class_name LoopAdder
extends RefCounted

# Primește un labirint existent și sparge un număr de pereți aleatorii (loops_to_add)
static func add_loops(maze: MazeData, loops_to_add: int = 4) -> void:
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	
	var added = 0
	var attempts = 0
	var max_attempts = 200 # Evită buclele infinite dacă labirintul e prea mic
	
	while added < loops_to_add and attempts < max_attempts:
		attempts += 1
		
		# 1. Alegem o celulă aleatorie din labirint
		var x = rng.randi_range(0, maze.width - 1)
		var y = rng.randi_range(0, maze.height - 1)
		var current = Vector2i(x, y)
		
		# 2. Colectăm vecinii care au perete închis față de celula curentă
		var closed_neighbors = []
		
		if current.y > 0 and not maze.can_move(current, MazeData.N):
			closed_neighbors.append({ "dir": MazeData.N, "opp": MazeData.S, "target": current + Vector2i(0, -1) })
		if current.x < maze.width - 1 and not maze.can_move(current, MazeData.E):
			closed_neighbors.append({ "dir": MazeData.E, "opp": MazeData.W, "target": current + Vector2i(1, 0) })
		if current.y < maze.height - 1 and not maze.can_move(current, MazeData.S):
			closed_neighbors.append({ "dir": MazeData.S, "opp": MazeData.N, "target": current + Vector2i(0, 1) })
		if current.x > 0 and not maze.can_move(current, MazeData.W):
			closed_neighbors.append({ "dir": MazeData.W, "opp": MazeData.E, "target": current + Vector2i(-1, 0) })
			
		# 3. Dacă găsim cel puțin un perete închis, îl spargem pentru a crea o buclă
		if not closed_neighbors.is_empty():
			closed_neighbors.shuffle()
			var chosen = closed_neighbors[0]
			var target = chosen["target"]
			
			# Dărâmăm peretele în ambele direcții (bitmask)
			maze.cells[current]["walls"] |= chosen["dir"]
			maze.cells[target]["walls"] |= chosen["opp"]
			
			added += 1
			
	print("S-au adăugat ", added, " bucle (pereți tăiați) în labirint.")
