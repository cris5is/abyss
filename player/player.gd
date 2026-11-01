class_name Player
extends Node3D

@onready var debug_label:Label= $CanvasLayer/Label
@onready var camera_3d: CameraLook = $Camera3D
@onready var left_hand :ItemSway=$Camera3D/LeftHand
@onready var right_hand :ItemSway= $Camera3D/RightHand

@export var move_duration: float = 0.75*log(GridUtils.CELL_SIZE)/log(4)
@export var rotation_duration: float = 0.3
var rng = RandomNumberGenerator.new()
var current_grid_pos: Vector2i=Vector2i(0,0)
var is_busy: bool = false
var facing_index: int = 0 
var is_hiding:bool=false

var maze_data_ref: MazeData = null
var accumulated_rotation_y: float = 0.0

func setup(maze: MazeData, start: Vector2i) -> void:
	maze_data_ref = maze
	current_grid_pos = start
	global_position = GridUtils.cell_to_world(start, global_position.y)
	
func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	left_hand.is_left_hand=1
	right_hand.is_left_hand=0
	global_position = GridUtils.cell_to_world(current_grid_pos, global_position.y)
	facing_index = randi_range(0, 3)
	rotation.y = -facing_index * (PI / 2.0)
	
func _process(delta: float) -> void:
	update_debug_hud()

func _unhandled_input(event: InputEvent) -> void:
	if is_busy:
		return
	if event.is_action_pressed("move_forward"):
		try_move_forward()
	elif event.is_action_pressed("turn_left"):
		rotate_player(-1)
	elif event.is_action_pressed("turn_right"):
		rotate_player(1)

func try_move_forward() -> void:
	if not maze_data_ref:
		printerr("Player nu are referința la MazeData!")
		return

	var current_data = maze_data_ref.DIRECTION_DATA[facing_index]
	var move_dir: Vector2i = current_data["dir"]
	var required_bit: int = current_data["bit"]
	var target_grid_pos = current_grid_pos + move_dir
	var can_pass = maze_data_ref.can_move(current_grid_pos, required_bit)

	if not can_pass:
		return

	is_busy = true
	
	
	var target_world_pos = GridUtils.cell_to_world(target_grid_pos, global_position.y)
	left_hand.play_bob(move_duration)
	right_hand.play_bob(move_duration)

	if camera_3d:
		var forward_tilt = deg_to_rad(10)
		var t_cam = create_tween()
		t_cam.tween_property(camera_3d, "tilt_offset", deg_to_rad(2), move_duration * 0.1)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t_cam.tween_property(camera_3d, "tilt_offset", -forward_tilt, move_duration * 0.4)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t_cam.tween_property(camera_3d, "tilt_offset", 0.0, move_duration * 0.3)\
			.set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN_OUT)
	var tween = create_tween()
	tween.tween_property(self, "global_position", target_world_pos, move_duration)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	current_grid_pos = target_grid_pos
	is_busy = false

func rotate_player(delta_index: int) -> void:
	is_busy = true
	
	facing_index = (facing_index + delta_index) % 4
	if facing_index < 0:
		facing_index += 4
		
	var target_rot_y = rotation.y - (delta_index * (PI / 2.0))

	left_hand.play_sway(delta_index, rotation_duration)
	right_hand.play_sway(delta_index, rotation_duration)
	
	var tween = create_tween()
	tween.tween_property(self, "rotation:y", target_rot_y, rotation_duration)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tween.finished
	
	rotation.y = wrapf(rotation.y, -PI, PI)
	is_busy = false
	
func update_debug_hud() -> void:
	if not debug_label:
		return
		
	var current_data = maze_data_ref.DIRECTION_DATA[facing_index]
	var next_pos = current_grid_pos + current_data["dir"]
	
	var text = "Grid Pos: %s\n" % str(current_grid_pos)
	text += "Facing: %s (Index: %d)\n" % [current_data["name"], facing_index]
	text += "Next Cell: %s\n" % str(next_pos)
	text += "World Pos: (%.1f, %.1f, %.1f)\n" % [global_position.x, global_position.y, global_position.z]
	var wall_status = "liber"
	if maze_data_ref:
		var allowed = false

		allowed = maze_data_ref.can_move(current_grid_pos, current_data["bit"])
				
		if not allowed:
			wall_status = "perete"
			
	text += "ce ii inainte: %s" % wall_status
	debug_label.text = text
