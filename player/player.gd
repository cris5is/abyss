class_name Player
extends Node3D

@onready var debug_label: Label = $Effects/DebugText
@onready var camera_3d: CameraLook = $Camera3D
@onready var left_hand : ItemSway = $Camera3D/LeftHand
@onready var right_hand : ItemSway = $Camera3D/RightHand
@onready var white_fade_rect: ColorRect = $Effects/Fade
@onready var book_ref: Book = $Camera3D/RightHand/Book

const CLOSET_ANIM_SCENE = preload("res://player/animations/closet_animation.tscn")

@export var closet_sound: AudioStream
@export var walking: AudioStream
@export var blow_out_sound: AudioStream
@export var candle_lights: Array[Light3D] = []
@export var candle_flame: Node3D
@export var move_duration: float = 0.75 * log(GridUtils.CELL_SIZE) / log(4)
@export var rotation_duration: float = 0.3

var rng = RandomNumberGenerator.new()
var current_grid_pos: Vector2i = Vector2i(0, 0)
var is_busy: bool = false
var facing_index: int = 0
var is_hiding: bool = false
var hide_locked: bool = false

var maze_data_ref: MazeData = null
var accumulated_rotation_y: float = 0.0

var active_anim_instance: Node3D = null
var active_closet: Node3D = null

var default_cam_pos: Vector3 = Vector3(0, 1.5, 0)
var left_hand_default_pos: Vector3
var right_hand_default_pos: Vector3


func setup(maze: MazeData, start: Vector2i) -> void:
	maze_data_ref = maze
	current_grid_pos = start
	global_position = GridUtils.cell_to_world(start, global_position.y)


func _ready() -> void:
	white_fade_rect.modulate.a = 0.0
	left_hand.is_left_hand = 1
	right_hand.is_left_hand = 0

	if camera_3d:
		default_cam_pos = camera_3d.position

	left_hand_default_pos = left_hand.position
	right_hand_default_pos = right_hand.position

	global_position = GridUtils.cell_to_world(current_grid_pos, global_position.y)
	facing_index = randi_range(0, 3)
	rotation.y = -facing_index * (PI / 2.0)


func _process(_delta: float) -> void:
	update_debug_hud()


func _unhandled_input(event: InputEvent) -> void:
	if is_busy:
		return

	if is_hiding:
		if event.is_action_pressed("move_forward") and not hide_locked:
			toggle_closet_interaction()
		return

	if event.is_action_pressed("move_forward"):
		if _is_looking_at_valid_closet() and not GameManager.book_open:
			toggle_closet_interaction()
		else:
			try_move_forward()
	elif event.is_action_pressed("turn_left"):
		rotate_player(-1, 1)
	elif event.is_action_pressed("turn_right"):
		rotate_player(1, 1)
	elif event.is_action_pressed("turn_around"):
		rotate_player(-2, 2)


func blow_out_candle() -> void:
	is_busy = true
	if book_ref and book_ref.is_reading:
		book_ref.close_book()
	AudioManager.play(blow_out_sound)
	for light in candle_lights:
		if is_instance_valid(light):
			create_tween().tween_property(light, "light_energy", 0.0, 0.12)
	if candle_flame:
		candle_flame.hide()


func toggle_closet_interaction() -> void:
	if not is_hiding:
		active_closet = _get_target_closet_node()
		if active_closet:
			is_hiding = true
			is_busy = true
			GameManager.can_toggle_book = false
			EventBus.player_hid.emit(current_grid_pos, maze_data_ref.DIRECTION_DATA[facing_index]["bit"])

			left_hand.tween_hide(0.3)
			right_hand.tween_hide(0.3).finished.connect(func():
				left_hand.hide()
				right_hand.hide())

			active_closet.play_interact_animation()
			AudioManager.play(closet_sound, 0.0, Vector2i(1.8, 1.8), 0.29)

			active_anim_instance = CLOSET_ANIM_SCENE.instantiate()
			if active_anim_instance:
				get_tree().root.add_child(active_anim_instance)

				active_anim_instance.global_position = active_closet.global_position
				active_anim_instance.global_rotation = active_closet.global_rotation

				var anim_player = active_anim_instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
				var blender_cam = active_anim_instance.find_child("Camera", true, false) as Camera3D
				if not blender_cam:
					blender_cam = active_anim_instance.find_child("Camera3D", true, false) as Camera3D

				if blender_cam:
					blender_cam.make_current()

				if anim_player and anim_player.has_animation("Enter"):
					anim_player.play("Enter")
					await anim_player.animation_finished
					is_busy = false
				else:
					printerr("Nu s-a găsit animația 'Enter'!")
			else:
				printerr("Eroare: CLOSET_ANIM_SCENE a returnat null la instantiate()!")
				is_hiding = false
				is_busy = false
				GameManager.can_toggle_book = true
	else:
		if active_closet:
			is_busy = true
			active_closet.play_interact_animation()
			AudioManager.play(closet_sound, 0.0, Vector2i(1.8, 1.8), 0.29)

			if active_anim_instance:
				var anim_player = active_anim_instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
				var blender_cam = active_anim_instance.find_child("Camera", true, false) as Camera3D
				if not blender_cam:
					blender_cam = active_anim_instance.find_child("Camera3D", true, false) as Camera3D

				if anim_player and anim_player.has_animation("Exit"):
					anim_player.play("Exit")
					await anim_player.animation_finished
				else:
					printerr("Nu s-a găsit animația 'Exit'!")

				if blender_cam and camera_3d:
					camera_3d.global_transform = blender_cam.global_transform
					camera_3d.make_current()

				active_anim_instance.queue_free()
				active_anim_instance = null

			facing_index = (facing_index + 2) % 4
			rotation.y = wrapf(rotation.y + PI, -PI, PI)
			if camera_3d:
				camera_3d.position = default_cam_pos
				camera_3d.rotation = Vector3.ZERO
				camera_3d.make_current()

			if active_anim_instance:
				active_anim_instance.queue_free()
				active_anim_instance = null

			left_hand.set_hidden_instant()
			right_hand.set_hidden_instant()
			left_hand.show()
			right_hand.show()

			left_hand.tween_show(0.3)
			await right_hand.tween_show(0.3).finished

			is_hiding = false
			is_busy = false
			active_closet = null
			GameManager.can_toggle_book = true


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
	AudioManager.play(walking, 0.0, Vector2i(1.8, 1.8), 0.28)
	if camera_3d:
		var forward_tilt = deg_to_rad(10)
		var t_cam = create_tween()
		t_cam.tween_property(camera_3d, "tilt_offset", deg_to_rad(2), move_duration * 0.3)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t_cam.tween_property(camera_3d, "tilt_offset", -forward_tilt, move_duration * 0.4)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t_cam.tween_property(camera_3d, "tilt_offset", 0.0, move_duration * 0.1)\
			.set_trans(Tween.TRANS_LINEAR).set_ease(Tween.EASE_IN_OUT)

	var tween = create_tween()
	tween.tween_property(self, "global_position", target_world_pos, move_duration)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tween.finished
	current_grid_pos = target_grid_pos
	is_busy = false


func rotate_player(delta_index: int, time_multiplier) -> void:
	is_busy = true

	facing_index = (facing_index + delta_index) % 4
	if facing_index < 0:
		facing_index += 4

	var target_rot_y = rotation.y - (delta_index * (PI / 2.0))

	left_hand.play_sway(delta_index, rotation_duration)
	right_hand.play_sway(delta_index, rotation_duration)

	var tween = create_tween()
	tween.tween_property(self, "rotation:y", target_rot_y, rotation_duration * time_multiplier)\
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
	var looking_at_closet = "NU"

	if maze_data_ref:
		var allowed = maze_data_ref.can_move(current_grid_pos, current_data["bit"])

		if not allowed:
			wall_status = "perete"

			var closet_current = maze_data_ref.get_closet_dir(current_grid_pos)
			var closet_next = maze_data_ref.get_closet_dir(next_pos)

			if closet_current == current_data["bit"] or closet_next == current_data["opp"]:
				looking_at_closet = "DA (Dulap găsit!)"

	text += "ce ii inainte: %s\n" % wall_status
	text += "Te uiți la dulap: %s\n" % looking_at_closet
	text += "Is Hiding: %s\n" % ("DA" if is_hiding else "NU")
	text += "Ink Counter: %s" % str(GameManager.ink)
	debug_label.text = text


func _is_looking_at_valid_closet() -> bool:
	if not maze_data_ref:
		return false
	var current_data = maze_data_ref.DIRECTION_DATA[facing_index]

	var can_pass = maze_data_ref.can_move(current_grid_pos, current_data["bit"])
	if can_pass:
		return false

	var closet_current = maze_data_ref.get_closet_dir(current_grid_pos)
	return closet_current == current_data["bit"]


func _get_target_closet_node() -> Node3D:
	var current_data = maze_data_ref.DIRECTION_DATA[facing_index]

	for child in get_tree().get_nodes_in_group("closets"):
		if "grid_pos" in child and "dir_bit" in child:
			if child.grid_pos == current_grid_pos and child.dir_bit == current_data["bit"]:
				return child
	return null


func exit_sequence(win_scene_path: String, door_pos: Vector3) -> void:
	set_physics_process(false)
	set_process_input(false)
	left_hand.tween_hide(0.3)
	right_hand.tween_hide(0.3).finished.connect(func():
		left_hand.hide()
		right_hand.hide())
	var tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)

	tween.tween_property(self, "rotation:y", 0.0, 0.4)

	var target_pos = Vector3(door_pos.x, global_position.y, door_pos.z - 2.2)
	tween.tween_property(self, "global_position", target_pos, 0.8)

	if white_fade_rect:
		white_fade_rect.visible = true
		white_fade_rect.modulate.a = 0.0
		var fade_tween = create_tween()
		fade_tween.tween_property(white_fade_rect, "modulate:a", 1.0, 1.0).set_delay(0.4)

	await tween.finished
	get_tree().change_scene_to_file(win_scene_path)
