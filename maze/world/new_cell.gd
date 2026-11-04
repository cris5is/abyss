@tool
class_name NewCell
extends Node3D

@onready var wall_n: Node3D = $wall_N
@onready var wall_s: Node3D = $wall_S
@onready var wall_w: Node3D = $wall_W
@onready var wall_e: Node3D = $wall_E
@onready var open_n: Node3D = $open_N
@onready var open_s: Node3D = $open_S
@onready var open_w: Node3D = $open_W
@onready var open_e: Node3D = $open_E
@onready var floor_n: Node3D = $cell_floor_N
@onready var floor_s: Node3D = $cell_floor_S
@onready var floor_w: Node3D = $cell_floor_W
@onready var floor_e: Node3D = $cell_floor_E
@onready var ceiling_n: Node3D = $ceiling_N
@onready var ceiling_s: Node3D = $ceiling_S
@onready var ceiling_w: Node3D = $ceiling_W
@onready var ceiling_e: Node3D = $ceiling_E

func setup_walls(can_move_n: bool, can_move_s: bool, can_move_w: bool, can_move_e: bool) -> void:
	if not wall_n or not wall_s or not wall_w or not wall_e:
		print("Peretii=null la ", name)
		print("Wall_N: ", wall_n, " | Wall_S: ", wall_s, " | Wall_W: ", wall_w, " | Wall_E: ", wall_e)

	if wall_n:
		wall_n.visible = not can_move_n
		open_n.visible= can_move_n
		floor_n.visible= can_move_n
		ceiling_n.visible= can_move_n
	if wall_s:
		wall_s.visible = not can_move_s
		open_s.visible= can_move_s
		floor_s.visible= can_move_s
		ceiling_s.visible= can_move_s
	if wall_w:
		wall_w.visible = not can_move_w
		open_w.visible= can_move_w
		floor_w.visible= can_move_w
		ceiling_w.visible= can_move_w
	if wall_e:
		wall_e.visible = not can_move_e
		open_e.visible= can_move_e
		floor_e.visible= can_move_e
		ceiling_e.visible= can_move_e
