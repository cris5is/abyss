@tool
extends Node3D
@onready var closet_light:OmniLight3D=$OmniLight3D
@onready var anim: AnimationPlayer = $AnimationPlayer
var grid_pos: Vector2i
var dir_bit: int

func setup_wall_alignment(p_dir_bit: int) -> void:
	dir_bit = p_dir_bit
	match dir_bit:
		MazeData.N: rotation.y = 0.0
		MazeData.S: rotation.y = PI
		MazeData.E: rotation.y = -PI / 2 
		MazeData.W: rotation.y = PI / 2

func play_interact_animation() -> void:
	if anim.has_animation("Enter_Exit"):
		anim.play("Enter_Exit")
		
func dim_light_closet(light:OmniLight3D):
		light.create_tween().tween_property(light, "light_energy",0.0, 0.3)
