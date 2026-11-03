@tool
extends Node3D

@onready var anim: AnimationPlayer = $AnimationPlayer
var grid_pos: Vector2i
var dir_bit: int

func setup_wall_alignment(p_dir_bit: int) -> void:
	dir_bit = p_dir_bit
	match dir_bit:
		MazeData.N: rotation.y = 0.0      # Nord
		MazeData.S: rotation.y = PI     # Sud
		MazeData.E: rotation.y = -PI / 2 # Est
		MazeData.W: rotation.y = PI / 2  # Vest

func play_interact_animation() -> void:
	if anim.has_animation("Enter_Exit"):
		anim.play("Enter_Exit")
