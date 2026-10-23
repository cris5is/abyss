extends Node3D
@onready var player = $Player
@onready var maze_level: MazeBuilder = $MazeLevel
var maze_size = 5

func _ready() -> void:
	var maze = RecursiveBacktracker.generate(maze_size,maze_size)
	player.setup(maze,Vector2i(maze_size/2,maze_size/2))
	if maze_level:
		maze_level.build_3d_maze(maze,maze_size/2)
		print("o mars")
	else:
		printerr("patare nu merge")
