class_name GridBresenham
extends RefCounted

static func has_line_of_sight(start: Vector2i, target: Vector2i, maze: MazeData) -> bool:
	var x0 = start.x
	var y0 = start.y
	var x1 = target.x
	var y1 = target.y
	
	var dx = abs(x1 - x0)
	var dy = abs(y1 - y0)
	var sx = 1 if x0 < x1 else -1
	var sy = 1 if y0 < y1 else -1
	var err = dx - dy
	
	var current = Vector2i(x0, y0)
	
	while current != Vector2i(x1, y1):
		var e2 = 2 * err
		var move_dir = Vector2i(0, 0)
		
		if e2 > -dy:
			err -= dy
			move_dir.x = sx
		if e2 < dx:
			err += dx
			move_dir.y = sy
		
		# Verificăm mișcarea ortogonală folosind direct can_move din MazeData
		if move_dir.x != 0 and move_dir.y != 0:
			var inter = Vector2i(current.x + move_dir.x, current.y)
			var bit_x = MazeData.E if move_dir.x > 0 else MazeData.W
			var bit_y = MazeData.S if move_dir.y > 0 else MazeData.N
			
			if not maze.can_move(current, bit_x) or not maze.can_move(inter, bit_y):
				return false
			current = inter
		else:
			var bit = -1
			if move_dir == Vector2i(0, -1): bit = MazeData.N
			elif move_dir == Vector2i(0, 1): bit = MazeData.S
			elif move_dir == Vector2i(-1, 0): bit = MazeData.W
			elif move_dir == Vector2i(1, 0): bit = MazeData.E
			
			if bit != -1 and not maze.can_move(current, bit):
				return false
			
			current += move_dir
			
	return true
