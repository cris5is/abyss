extends Node
signal player_moved(cell: Vector2i)
signal player_hid(spot_cell: Vector2i)
signal player_left_hiding
signal sound_emitted(cell: Vector2i, loudness: int)
signal enemy_saw_player
signal jumpscare_requested
signal maze_generated(data: MazeData, layout_image: Image)
 
