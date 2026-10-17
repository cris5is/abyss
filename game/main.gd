extends Node
@export var maze_size=int(5)
func _ready():
	# Aici apelăm funcția ta din MazeData

	print("Se generează labirintul de test...")
	var labirint_prebuilt = MazeData.make_test_maze()
	print("Gata! Iată labirintul:")
	var labirint_random=RecursiveBacktracker.generate(maze_size,maze_size)
	print("Se generează labirintul random...")
	labirint_random.print_box_ascii()
	LoopAdder.add_loops(labirint_random,maze_size)
	labirint_random.print_box_ascii()
	print("Gata! Iată labirintul:")
