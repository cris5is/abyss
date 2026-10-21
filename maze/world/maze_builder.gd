@tool
class_name MazeBuilder
extends Node3D

@export var cell_scene: PackedScene = preload("res://maze/world/cell.tscn")
@export var cell_size: float = GridUtils.CELL_SIZE

@export var maze_width: int = 10
@export var maze_height: int = 10

@export var rebuild_in_editor: bool = false:
	set(value):
		if value:
			rebuild_in_editor = false
			generate_in_editor()

func generate_in_editor() -> void:
	var maze = RecursiveBacktracker.generate(maze_width,maze_height)
	LoopAdder.add_loops(maze, maze_width)
	maze.print_box_ascii()
	build_3d_maze(maze)

func build_3d_maze(maze: MazeData) -> void:
	for child in get_children():
		child.queue_free()

	# Generăm celulele noi pe axele X și Z din Godot
	for z in range(maze.height):
		for x in range(maze.width):
			var cell_coord = Vector2i(x, z)
			var cell_instance: Cell = cell_scene.instantiate() as Cell
			add_child(cell_instance)
			
			if Engine.is_editor_hint():
				cell_instance.owner = get_tree().edited_scene_root
			
			cell_instance.position = Vector3(x * cell_size, 0, z * cell_size)
			
			cell_instance.setup_walls(
				maze.can_move(cell_coord, MazeData.N),
				maze.can_move(cell_coord, MazeData.S),
				maze.can_move(cell_coord, MazeData.W),
				maze.can_move(cell_coord, MazeData.E)
			)
