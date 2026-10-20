extends Node3D
@onready var debug_label= $CanvasLayer/Label
@export_group("Setări Animație")
@export var move_duration: float = 0.3
@export var rotation_duration: float = 0.2

var current_grid_pos: Vector2i = Vector2i(0, 0)
var is_busy: bool = false
var facing_index: int = 0 

var maze_data_ref: MazeData = null
const DIRECTION_DATA = [
	{ "name": "Nord", "dir": Vector2i(0, -1), "bit": MazeData.N },
	{ "name": "Est",  "dir": Vector2i(1, 0),  "bit": MazeData.E },
	{ "name": "Sud",  "dir": Vector2i(0, 1),  "bit": MazeData.S },
	{ "name": "Vest", "dir": Vector2i(-1, 0), "bit": MazeData.W }
]
var accumulated_rotation_y: float = 0.0

func _ready() -> void:
	global_position = GridUtils.cell_to_world(current_grid_pos, global_position.y)
func _process(delta: float) -> void:
	update_debug_hud()
func set_maze_data(data: MazeData) -> void:
	maze_data_ref = data
	print("Player a preluat MazeData cu succes!")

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

	var current_data = DIRECTION_DATA[facing_index]
	var move_dir: Vector2i = current_data["dir"]
	var required_bit: int = current_data["bit"]
	var target_grid_pos = current_grid_pos + move_dir
	var can_pass = maze_data_ref.can_move(current_grid_pos, required_bit)

	if not can_pass:
		return

	is_busy = true
	current_grid_pos = target_grid_pos
	
	var target_world_pos = GridUtils.cell_to_world(current_grid_pos, global_position.y)
	
	var tween = create_tween()
	tween.tween_property(self, "global_position", target_world_pos, move_duration)
	await tween.finished
	
	is_busy = false

func rotate_player(delta_index: int) -> void:
	is_busy = true
	
	facing_index = (facing_index + delta_index) % 4
	if facing_index < 0:
		facing_index += 4
	var target_rot_y = rotation.y - (delta_index * (PI / 2.0))
	
	var tween = create_tween()
	tween.tween_property(self, "rotation:y", target_rot_y, rotation_duration)
	await tween.finished
	
	rotation.y = wrapf(rotation.y, -PI, PI)
	
	is_busy = false
	
func update_debug_hud() -> void:
	if not debug_label:
		return
		
	var current_data = DIRECTION_DATA[facing_index]
	var next_pos = current_grid_pos + current_data["dir"]
	
	var text = "Grid Pos: %s\n" % str(current_grid_pos)
	text += "Facing: %s (Index: %d)\n" % [current_data["name"], facing_index]
	text += "Next Cell: %s\n" % str(next_pos)
	text += "World Pos: (%.1f, %.1f, %.1f)\n" % [global_position.x, global_position.y, global_position.z]
	
	# Verificăm live dacă celula din față are perete
	var wall_status = "liber"
	if maze_data_ref:
		var allowed = false
		if maze_data_ref.has_method("can_move"):
			allowed = maze_data_ref.can_move(current_grid_pos, current_data["bit"])
		elif "maze_data" in maze_data_ref and maze_data_ref.maze_data:
			allowed = maze_data_ref.maze_data.can_move(current_grid_pos, current_data["bit"])
		
		if not allowed:
			wall_status = "perete"
			
	text += "ce ii inainte: %s" % wall_status
	debug_label.text = text
