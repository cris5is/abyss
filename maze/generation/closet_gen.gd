const CLOSET_SCENE = preload("res://maze/world/closet.tscn")

func spawn_closets(maze: MazeData, parent_node: Node3D) -> void:
	for y in range(maze.height):
		for x in range(maze.width):
			var cell = Vector2i(x, y)
			
			for d_data in MazeData.DIRECTION_DATA:
				var dir_bit = d_data["bit"]
				
				if maze.has_wall(cell, dir_bit):
					if randf() < 0.4:
						var closet = CLOSET_SCENE.instantiate()
						parent_node.add_child(closet)
						
						closet.global_position = GridUtils.cell_to_world(cell, 0.0)
						closet.setup_wall_alignment(dir_bit)
