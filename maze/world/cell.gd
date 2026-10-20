@tool
class_name Cell
extends Node3D

@onready var wall_n: Node3D = $Wall_N
@onready var wall_s: Node3D = $Wall_S
@onready var wall_w: Node3D = $Wall_W
@onready var wall_e: Node3D = $Wall_E

func setup_walls(can_move_n: bool, can_move_s: bool, can_move_w: bool, can_move_e: bool) -> void:
	if not wall_n or not wall_s or not wall_w or not wall_e:
		print("Peretii=null la ", name)
		print("Wall_N: ", wall_n, " | Wall_S: ", wall_s, " | Wall_W: ", wall_w, " | Wall_E: ", wall_e)

	if wall_n: wall_n.visible = not can_move_n
	if wall_s: wall_s.visible = not can_move_s
	if wall_w: wall_w.visible = not can_move_w
	if wall_e: wall_e.visible = not can_move_e
