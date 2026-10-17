# maze/generation/recursive_backtracker.gd
class_name RecursiveBacktracker
extends RefCounted

static func generate(width: int, height: int) -> MazeData:
	var maze = MazeData.new(width, height)
	
	# 1. Inițializăm toate celulele cu pereții închiși (walls: 0) și fără cerneală
	for y in range(height):
		for x in range(width):
			maze.cells[Vector2i(x, y)] = { "walls": 0, "has_ink": false }
			
	var visited: Dictionary = {} # Vector2i -> bool
	var stack: Array[Vector2i] = []
	
	# Pornim de la colțul stânga-sus (0, 0)
	var start_pos = Vector2i(0, 0)
	visited[start_pos] = true
	stack.append(start_pos)
	
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	
	# Definim direcțiile și bitmask-urile corespunzătoare
	var directions = [
		{ "pos": Vector2i(0, -1), "dir": MazeData.N, "opp": MazeData.S },
		{ "pos": Vector2i(1, 0),  "dir": MazeData.E, "opp": MazeData.W },
		{ "pos": Vector2i(0, 1),  "dir": MazeData.S, "opp": MazeData.N },
		{ "pos": Vector2i(-1, 0), "dir": MazeData.W, "opp": MazeData.E }
	]
	
	# 2. Algoritmul de Backtracking
	while not stack.is_empty():
		var current = stack.back()
		
		# Căutăm vecinii nevizitați
		var unvisited_neighbors = []
		for d in directions:
			var neighbor = current + d["pos"]
			if neighbor.x >= 0 and neighbor.x < width and neighbor.y >= 0 and neighbor.y < height:
				if not visited.has(neighbor):
					unvisited_neighbors.append(d)
		
		if not unvisited_neighbors.is_empty():
			# Alegem un vecin aleatoriu
			unvisited_neighbors.shuffle()
			var chosen = unvisited_neighbors[0]
			var next_cell = current + chosen["pos"]
			
			# Dărâmăm peretele între celula curentă și vecin
			maze.cells[current]["walls"] |= chosen["dir"]
			maze.cells[next_cell]["walls"] |= chosen["opp"]
			
			visited[next_cell] = true
			stack.append(next_cell)
		else:
			# Dacă nu mai avem vecini nevizitați, dăm un pas înapoi (backtrack)
			stack.pop_back()
			
	# 3. Opțional: Plasăm câteva bălți de cerneală aleatoriu pe hartă
	var total_cells = width * height
	var ink_count = max(1, total_cells / 10) # ~10% din celule să aibă cerneală
	var all_keys = maze.cells.keys()
	all_keys.shuffle()
	for i in range(min(ink_count, all_keys.size())):
		maze.cells[all_keys[i]]["has_ink"] = true

	return maze
