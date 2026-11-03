extends Node3D
@onready var player = $Player
@onready var enemy=$Enemy
@onready var enemy_debug=$enemy_debug
@onready var maze_level: MazeBuilder = $MazeLevel
var maze_size = 7

func _ready() -> void:
	var maze = RecursiveBacktracker.generate(maze_size,maze_size)
	player.setup(maze,Vector2i(maze_size/2,maze_size/2))
	enemy.setup(maze,Vector2i(maze_size/2,0) , player)
	if maze_level:
		maze_level.build_3d_maze(maze)
		maze.print_box_ascii()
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
