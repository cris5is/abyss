class_name RecursiveBacktracker
extends RefCounted

static func generate(width: int, height: int, ink_rate:int, closet_rate:int) -> MazeData:
	var maze = MazeData.new(width, height)
	
	for y in range(height):
		for x in range(width):
			maze.cells[Vector2i(x, y)] = { "open": 0, "has_ink": false ,"closet_dir":0}
			
	var visited: Dictionary = {}
	var stack: Array[Vector2i] = []
	
	var start_pos = Vector2i(0, 0)
	visited[start_pos] = true
	stack.append(start_pos)
	
	while not stack.is_empty():
		var current = stack.back()
		
		var unvisited_neighbors = []
		for d in maze.DIRECTION_DATA:
			var neighbor = current + d["dir"]
			if neighbor.x >= 0 and neighbor.x < width and neighbor.y >= 0 and neighbor.y < height:
				if not visited.has(neighbor):
					unvisited_neighbors.append(d)
		
		if not unvisited_neighbors.is_empty():
			unvisited_neighbors.shuffle()
			var chosen = unvisited_neighbors[0]
			var next_cell = current + chosen["dir"]
			
			maze.cells[current]["open"] |= chosen["bit"]
			maze.cells[next_cell]["open"] |= chosen["opp"]
			
			visited[next_cell] = true
			stack.append(next_cell)
		else:
			stack.pop_back()
			
	var total_cells = width * height
	@warning_ignore("integer_division")
	var ink_count = max(1, total_cells*ink_rate/100)
	var all_keys = maze.cells.keys()
	all_keys.shuffle()
	for i in range(min(ink_count, all_keys.size())):
		maze.cells[all_keys[i]]["has_ink"] = true
	LoopAdder.add_loops(maze, width)
	for cell in all_keys:
		if cell==Vector2i(maze.width/2,0):
			continue
		var valid_walls: Array[int] = []
		for d_data in maze.DIRECTION_DATA:
			var dir_bit = d_data["bit"]
			if not maze.can_move(cell, dir_bit):
				valid_walls.append(dir_bit)
		var closet_dir = 0
		if not valid_walls.is_empty() and randf() < float(closet_rate)/100:
			closet_dir = valid_walls.pick_random()
		maze.cells[cell]["closet_dir"] = closet_dir
	return maze
