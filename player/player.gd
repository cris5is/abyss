class_name Player
extends Node3D

@onready var debug_label: Label = $CanvasLayer/Label
@onready var camera_3d: CameraLook = $Camera3D
@onready var left_hand : ItemSway = $Camera3D/LeftHand
@onready var right_hand : ItemSway = $Camera3D/RightHand

# Încărcăm direct prin cod scena din folder
const CLOSET_ANIM_SCENE = preload("res://player/animations/closet_animation.tscn")

@export var move_duration: float = 0.75 * log(GridUtils.CELL_SIZE) / log(4)
@export var rotation_duration: float = 0.3
var rng = RandomNumberGenerator.new()
var current_grid_pos: Vector2i = Vector2i(0, 0)
var is_busy: bool = false
var facing_index: int = 0 
var is_hiding: bool = false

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
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	left_hand.is_left_hand = 1
	right_hand.is_left_hand = 0
	
	if camera_3d:
		default_cam_pos = camera_3d.position
		
	# Salvăm pozițiile originale ale mâinilor
	left_hand_default_pos = left_hand.position
	right_hand_default_pos = right_hand.position
	
	global_position = GridUtils.cell_to_world(current_grid_pos, global_position.y)
	facing_index = randi_range(0, 3)
	rotation.y = -facing_index * (PI / 2.0)
	
func _process(_delta: float) -> void:
	update_debug_hud()

func _unhandled_input(event: InputEvent) -> void:
	# 1. Dacă jocul este ocupat (rulează o animație/tween), ignorăm ORICE apăsare.
	if is_busy:
		return

	# 2. Dacă suntem ascunși în dulap, blocăm absolut orice acțiune 
	# în afară de tasta de mers înainte (W), care ne va scoate afară.
	if is_hiding:
		if event.is_action_pressed("move_forward"):
			toggle_closet_interaction()
		return

	# 3. Comportamentul normal când explorăm labirintul:
	if event.is_action_pressed("move_forward"):
		if _is_looking_at_valid_closet():
			toggle_closet_interaction()
		else:
			try_move_forward()
			
	elif event.is_action_pressed("turn_left"):
		rotate_player(-1)
	elif event.is_action_pressed("turn_right"):
		rotate_player(1)

func toggle_closet_interaction() -> void:
	if not is_hiding:
		# ==========================
		# --- 1. ÎNTRAM ÎN DULAP ---
		# ==========================
		active_closet = _get_target_closet_node()
		if active_closet:
			is_hiding = true
			is_busy = true # Jucătorul devine ocupat imediat
			
			# Mâinile coboară cu tween
			var tween_hands = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tween_hands.tween_property(left_hand, "position:y", left_hand_default_pos.y - 0.4, 0.3)
			tween_hands.tween_property(right_hand, "position:y", right_hand_default_pos.y - 0.4, 0.3)
			await tween_hands.finished
			
			left_hand.hide()
			right_hand.hide()
			
			active_closet.play_interact_animation()
			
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
					is_busy = false # Jucătorul poate acum să apese W ca să iasă
				else:
					printerr("Nu s-a găsit animația 'Enter'!")
			else:
				printerr("Eroare: CLOSET_ANIM_SCENE a returnat null la instantiate()!")
				is_hiding = false
				is_busy = false
	else:
		# ==========================
		# --- 2. IEȘIM DIN DULAP ---
		# ==========================
		if active_closet:
			is_busy = true # Setăm is_busy = true din prima secundă a ieșirii
			active_closet.play_interact_animation()
			
			if active_anim_instance:
				var anim_player = active_anim_instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
				var blender_cam = active_anim_instance.find_child("Camera", true, false) as Camera3D
				if not blender_cam:
					blender_cam = active_anim_instance.find_child("Camera3D", true, false) as Camera3D
				
				if anim_player and anim_player.has_animation("Exit"):
					anim_player.play("Exit")
					await anim_player.animation_finished # Așteptăm să se termine animația de ieșire
				else:
					printerr("Nu s-a găsit animația 'Exit'!")
				
				if blender_cam and camera_3d:
					camera_3d.global_transform = blender_cam.global_transform
					camera_3d.make_current()
				
				active_anim_instance.queue_free()
				active_anim_instance = null
			
			# Calculăm noua direcție la 180 de grade
			facing_index = (facing_index + 2) % 4
			var target_rot_y = rotation.y + PI
			
			# Pregătim mâinile jos, le afișăm, apoi le urcăm la loc
			left_hand.position.y = left_hand_default_pos.y - 0.4
			right_hand.position.y = right_hand_default_pos.y - 0.4
			left_hand.show()
			right_hand.show()
			
			if camera_3d:
				var tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tween.tween_property(camera_3d, "position", default_cam_pos, 0.2)
				tween.tween_property(camera_3d, "rotation", Vector3.ZERO, 0.2)
				tween.tween_property(self, "rotation:y", target_rot_y, 0.2)
				tween.tween_property(left_hand, "position:y", left_hand_default_pos.y, 0.2)
				tween.tween_property(right_hand, "position:y", right_hand_default_pos.y, 0.2)
				
				# Când totul s-a terminat, eliberăm jucătorul
				tween.chain().finished.connect(func():
					rotation.y = wrapf(rotation.y, -PI, PI)
					is_hiding = false
					is_busy = false
					active_closet = null
				)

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
	text += "Is Hiding: %s" % ("DA" if is_hiding else "NU")
	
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
