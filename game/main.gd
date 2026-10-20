extends Node3D

@onready var maze_level: MazeBuilder = $MazeLevel
var cell_size = 4.0
var maze_size = 15

func _ready() -> void:
	var maze = RecursiveBacktracker.generate(maze_size,maze_size)
# construim celulele 
	if maze_level:
		maze_level.build_3d_maze(maze)
		print("o mars")
	else:
		printerr("patare nu merge")
