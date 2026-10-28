@tool
class_name MazeBuilder
extends Node3D

#@export var cell_scene: PackedScene = preload("res://maze/world/cell.tscn")
@export var cell_scene: PackedScene = preload("res://art/placeholder/new_cell.tscn")
@export var exit_scene: PackedScene = preload("res://maze/world/exit.tscn")
@export var cell_size: float = GridUtils.CELL_SIZE

@export var maze_width: int = 10
@export var maze_height: int = 10

@export var rebuild_in_editor: bool = false:
	set(value):
		if value:
			rebuild_in_editor = false
			generate_in_editor()

func generate_in_editor() -> void:
	var maze = RecursiveBacktracker.generate(maze_width, maze_height)
	LoopAdder.add_loops(maze, maze_width)
	maze.print_box_ascii()
	build_3d_maze(maze)

func build_3d_maze(maze: MazeData) -> void:
	for child in get_children():
		child.queue_free()
	for z in range(maze.height):
		for x in range(maze.width):
			var cell_coord = Vector2i(x, z)
			var cell_instance: NewCell = cell_scene.instantiate() as NewCell
			#var cell_instance: Cell = cell_scene.instantiate() as Cell
			add_child(cell_instance)
			cell_instance.position = Vector3(x * cell_size, 0, z * cell_size)
			
			cell_instance.setup_walls(
				maze.can_move(cell_coord, MazeData.N),
				maze.can_move(cell_coord, MazeData.S),
				maze.can_move(cell_coord, MazeData.W),
				maze.can_move(cell_coord, MazeData.E)
			)

	if exit_scene:
		var exit_instance = exit_scene.instantiate()
		var exit_coord=Vector2i(int(maze.width/2),0)
		add_child(exit_instance)
		exit_instance.position = Vector3(exit_coord.x * cell_size, 0, exit_coord.y * cell_size)
