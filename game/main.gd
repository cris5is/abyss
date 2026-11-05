extends Node3D
@onready var player = $Player
@onready var enemy=$Enemy
@onready var enemy_debug=$enemy_debug
@onready var maze_level: MazeBuilder = $MazeLevel
@onready var minimap: Minimap = $UI/Minimap 
func _ready() -> void:
	var maze = RecursiveBacktracker.generate(GameManager.maze_size,GameManager.maze_size)
	maze.print_box_ascii()
	player.setup(maze,Vector2i(GameManager.maze_size/2,GameManager.maze_size/2))
	enemy.setup(maze,Vector2i(GameManager.maze_size/2,0) , player)
	minimap.setup(maze, player, player.camera_3d, enemy)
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
