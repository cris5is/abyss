extends Node3D

@onready var maze_level: MazeBuilder = $MazeLevel
@onready var camera: Camera3D = $Camera3D
var cell_size = 4.0
var maze_size = 15

func _ready() -> void:
	var maze = RecursiveBacktracker.generate(maze_size,maze_size)
# construim celulele 
	if maze_level:
		maze_level.build_3d_maze(maze)
		camera.global_position = Vector3((maze_size * cell_size)/2, 40.0, (maze_size * cell_size)/2 )
		print("o mars")
	else:
		printerr("patare nu merge")
