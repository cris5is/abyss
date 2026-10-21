class_name LoopAdder
extends RefCounted

static func add_loops(maze: MazeData, loops_to_add: int = 4) -> void:
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	
	var added = 0
	var attempts = 0
	var max_attempts = 200
	
	while added < loops_to_add and attempts < max_attempts:
		attempts += 1

		var x = rng.randi_range(0, maze.width - 1)
		var y = rng.randi_range(0, maze.height - 1)
		var current = Vector2i(x, y)
		
		var closed_neighbors = []
		
		if current.y > 0 and not maze.can_move(current, MazeData.N):
			closed_neighbors.append({ "dir": MazeData.N, "opp": MazeData.S, "target": current + Vector2i(0, -1) })
		if current.x < maze.width - 1 and not maze.can_move(current, MazeData.E):
			closed_neighbors.append({ "dir": MazeData.E, "opp": MazeData.W, "target": current + Vector2i(1, 0) })
		if current.y < maze.height - 1 and not maze.can_move(current, MazeData.S):
			closed_neighbors.append({ "dir": MazeData.S, "opp": MazeData.N, "target": current + Vector2i(0, 1) })
		if current.x > 0 and not maze.can_move(current, MazeData.W):
			closed_neighbors.append({ "dir": MazeData.W, "opp": MazeData.E, "target": current + Vector2i(-1, 0) })
			
		if not closed_neighbors.is_empty():
			closed_neighbors.shuffle()
			var chosen = closed_neighbors[0]
			var target = chosen["target"]
			
			maze.cells[current]["open"] |= chosen["dir"]
			maze.cells[target]["open"] |= chosen["opp"]
			
			added += 1
