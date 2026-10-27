class_name EnemyPathfinding
extends RefCounted

static func find_path(start: Vector2i, target: Vector2i, maze: MazeData) -> Array[Vector2i]:
	var open_set: Array[Vector2i] = [start]
	var came_from: Dictionary = {}
	
	var g_score: Dictionary = {start: 0}
	var f_score: Dictionary = {start: _heuristic(start, target)}
	
	while not open_set.is_empty():
		var current = open_set[0]
		var lowest_f = f_score.get(current, INF)
		
		for node in open_set:
			var f = f_score.get(node, INF)
			if f < lowest_f:
				lowest_f = f
				current = node
		
		if current == target:
			return _reconstruct_path(came_from, current)
		
		open_set.erase(current)
		
		# Folosim direct funcția existentă din MazeData! Fără biți suplimentari.
		for neighbor in maze.neighbors(current):
			var tentative_g = g_score.get(current, INF) + 1
			
			if tentative_g < g_score.get(neighbor, INF):
				came_from[neighbor] = current
				g_score[neighbor] = tentative_g
				f_score[neighbor] = tentative_g + _heuristic(neighbor, target)
				
				if not neighbor in open_set:
					open_set.append(neighbor)
					
	return []

static func _heuristic(a: Vector2i, b: Vector2i) -> int:
	return abs(a.x - b.x) + abs(a.y - b.y)

static func _reconstruct_path(came_from: Dictionary, current: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = [current]
	while came_from.has(current):
		current = came_from[current]
		path.push_front(current)
	return path
