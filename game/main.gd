extends Node3D
@onready var player = $Player
@onready var enemy=$Enemy
@onready var enemy_debug=$UI/enemy_debug
@onready var maze_level: MazeBuilder = $MazeLevel
func _ready() -> void:
	var maze = RecursiveBacktracker.generate(GameManager.maze_size,GameManager.maze_size, GameManager.ink_rate, GameManager.closet_rate)
	player.setup(maze,Vector2i(GameManager.maze_size/2,GameManager.maze_size/2))
	enemy.setup(maze,Vector2i(0,0) , player)
	var question_page := get_tree().get_first_node_in_group("question_page") as QuestionPage
	var minimap_page := get_tree().get_first_node_in_group("minimap_page") as Minimap
	if question_page:
		question_page.setup(maze, player, enemy)
	else:
		printerr("No QuestionPage found: is question_page.gd on the node in the player scene?")
	if minimap_page:
		minimap_page.setup(maze, player, player.camera_3d, enemy)
	else:
		printerr("No Minimap found: is minimap_page.gd on the node in the player scene?")

	if maze_level:
		maze_level.build_3d_maze(maze)
		
		print("o mars")
	else:
		printerr("patare nu merge")
		
func _process(delta: float) -> void:
	if not enemy:
		return
	var state_names = ["ROAMING", "DETECTING", "HUNTING", "SEARCHING"]
	enemy_debug.text = """[DEBUG INAMIC]
							Stare: %s
							Pozitie: %s
							Vede jucatorul: %s
							""" % [state_names[enemy.state], enemy.cell, enemy._sees_player]
