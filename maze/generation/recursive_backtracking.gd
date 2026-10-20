class_name RecursiveBacktracker
extends RefCounted

static func generate(width: int, height: int) -> MazeData:
	var maze = MazeData.new(width, height)
	
	#  init celule fara intrari si fara cerneala
	for y in range(height):
		for x in range(width):
			maze.cells[Vector2i(x, y)] = { "walls": 0, "has_ink": false }
			
	var visited: Dictionary = {}
	var stack: Array[Vector2i] = []
	
	var start_pos = Vector2i(0, 0)
	visited[start_pos] = true
	stack.append(start_pos)

	var directions = [
		{ "pos": Vector2i(0, -1), "dir": MazeData.N, "opp": MazeData.S },
		{ "pos": Vector2i(1, 0),  "dir": MazeData.E, "opp": MazeData.W },
		{ "pos": Vector2i(0, 1),  "dir": MazeData.S, "opp": MazeData.N },
		{ "pos": Vector2i(-1, 0), "dir": MazeData.W, "opp": MazeData.E }
	]
	
# recursive backtracking
	while not stack.is_empty():
		var current = stack.back()
		
		# cautam vecinii nevizitati
		var unvisited_neighbors = []
		for d in directions:
			var neighbor = current + d["pos"]
			if neighbor.x >= 0 and neighbor.x < width and neighbor.y >= 0 and neighbor.y < height:
				if not visited.has(neighbor):
					unvisited_neighbors.append(d)
		
		if not unvisited_neighbors.is_empty():
			# alegem un vecin random
			unvisited_neighbors.shuffle()
			var chosen = unvisited_neighbors[0]
			var next_cell = current + chosen["pos"]
			
			#  scoatem peretii intre celul
			maze.cells[current]["walls"] |= chosen["dir"]
			maze.cells[next_cell]["walls"] |= chosen["opp"]
			
			visited[next_cell] = true
			stack.append(next_cell)
		else:
			# un pop daca nu mai avem pana ce vecini nevizitati
			stack.pop_back()
			
	# generarea de cerneala
	var total_cells = width * height
	var ink_count = max(1, total_cells / 10) # ~10% din celule au cerneala
	var all_keys = maze.cells.keys()
	all_keys.shuffle()
	for i in range(min(ink_count, all_keys.size())):
		maze.cells[all_keys[i]]["has_ink"] = true

	return maze
