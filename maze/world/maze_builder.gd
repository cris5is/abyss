@tool
class_name MazeBuilder
extends Node3D
const CLOSET_SCENE = preload("res://maze/world/closet.tscn")
const INK_SCENE = preload("res://maze/generation/ink_bottle.tscn")  # NEW: adjust the path if needed
@export var cell_scene: PackedScene = preload("res://maze/world/new_cell.tscn")

@export var exit_scene: PackedScene = preload("res://maze/world/exit.tscn")
@export var cell_size: float = GridUtils.CELL_SIZE
@export var ink_corner_inset: float = 2.5

@export var maze_width: int = 10
@export var maze_height: int = 10

@export var rebuild_in_editor: bool = false:
	set(value):
		if value:
			rebuild_in_editor = false
			generate_in_editor()

func generate_in_editor() -> void:
	var maze = RecursiveBacktracker.generate(maze_width, maze_height, GameManager.ink_rate,GameManager.closet_rate)
	LoopAdder.add_loops(maze, maze_width)
	maze.print_box_ascii()
	build_3d_maze(maze)

func build_3d_maze(maze: MazeData) -> void:
	for child in get_children():
		child.queue_free()
		
	for z in range(maze.height):
		for x in range(maze.width):
			var cell_coord = Vector2i(x, z)
			
			# 1. Instanțiem și configurăm celula labirintului
			var cell_instance: NewCell = cell_scene.instantiate() as NewCell
			add_child(cell_instance)
			cell_instance.position = Vector3(x * cell_size, 0, z * cell_size)
			
			cell_instance.setup_walls(
				maze.can_move(cell_coord, MazeData.N),
				maze.can_move(cell_coord, MazeData.S),
				maze.can_move(cell_coord, MazeData.W),
				maze.can_move(cell_coord, MazeData.E)
			)
			
			var closet_dir = maze.get_closet_dir(cell_coord)
			if closet_dir != 0:
				var closet = CLOSET_SCENE.instantiate()
				add_child(closet)
				closet.add_to_group("closets")
				
				closet.global_position = GridUtils.cell_to_world(cell_coord, 0.0)
				if "grid_pos" in closet:
					closet.grid_pos = cell_coord
				closet.setup_wall_alignment(closet_dir)

			if maze.cells[cell_coord].get("has_ink", false):
				var bottle = INK_SCENE.instantiate()
				add_child(bottle)
				bottle.position = Vector3(x * cell_size, 0, z * cell_size) + _random_corner(closet_dir)
				bottle.rotation.y = randf() * TAU

	if exit_scene:
		var exit_instance = exit_scene.instantiate()
		@warning_ignore("integer_division")
		var exit_coord = Vector2i(int(maze.width / 2), 0)
		add_child(exit_instance)
		exit_instance.position = Vector3(exit_coord.x * cell_size, 0, exit_coord.y * cell_size)


func _random_corner(closet_dir: int) -> Vector3:
	var h := cell_size * 0.5 - ink_corner_inset
	var corners: Array[Vector3] = []
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			if (closet_dir & MazeData.N) != 0 and sz < 0: continue
			if (closet_dir & MazeData.S) != 0 and sz > 0: continue
			if (closet_dir & MazeData.W) != 0 and sx < 0: continue
			if (closet_dir & MazeData.E) != 0 and sx > 0: continue
			corners.append(Vector3(sx * h, 0.0, sz * h))
	if corners.is_empty():
		corners.append(Vector3(h, 0.0, h))
	return corners.pick_random()
