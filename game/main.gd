extends Node3D
@onready var player = $Player
@onready var enemy=$Enemy
@onready var maze_level: MazeBuilder = $MazeLevel

func _ready() -> void:
	var maze = RecursiveBacktracker.generate(GameManager.maze_size,GameManager.maze_size, GameManager.ink_rate, GameManager.closet_rate)
	player.setup(maze,Vector2i(GameManager.maze_size/2,GameManager.maze_size/2))
	enemy.setup(maze,Vector2i(0,0) , player)
	GameManager.can_toggle_book=true
	var question_page := get_tree().get_first_node_in_group("question_page") as QuestionPage
	var minimap_page := get_tree().get_first_node_in_group("minimap_page") as Minimap
	if question_page:
		question_page.setup(maze, player, enemy)
	else:
		printerr("No QuestionPage found")
	if minimap_page:
		minimap_page.setup(maze, player, player.camera_3d, enemy)
	else:
		printerr("No Minimap found")

	if maze_level:
		maze_level.build_3d_maze(maze)
		
		print("o mars")
	else:
		printerr("patare nu merge")
