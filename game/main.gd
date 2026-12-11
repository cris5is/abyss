extends Node3D
@onready var player = $Player
@onready var enemy=$Enemy
@onready var maze_level: MazeBuilder = $MazeLevel
@onready var enemy_label:Label=$UI/EnemyInfo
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
#func _process(delta:float)->void:
	#var enemy_state:String
	#match (enemy.state):
		#0:
			#enemy_state="Roaming"
		#1:
			#enemy_state="Hunting"
		#2:
			#enemy_state="Closet"
	#enemy_label.text= "State: %s\n" % enemy_state
	#enemy_label.text+="Sees Player: %s\n" % enemy._sees_player
	#enemy_label.text+="Saw Enter: %s\n" % enemy._saw_enter
	#enemy_label.text+="Vision Timer: %s\n" % enemy._vision_timer
	#enemy_label.text+="Last known: %s\n" % enemy._last_known
	#enemy_label.text+="Player Current POs: %s\n" % player.current_grid_pos
	
	
