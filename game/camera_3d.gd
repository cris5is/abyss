extends Camera3D

@export var speed: float = 10.0
@export var mouse_sensitivity: float = 0.002
@export var min_pitch: float = -89.0
@export var max_pitch: float = 89.0
var pitch: float = 0.0
func _ready() -> void:
	# Blochează și ascunde cursorul pentru a privi împrejur
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# 1. Rotația pe orizontală (Yaw - stânga/dreapta) pe axa Y a lumii
		rotate_y(-event.relative.x * mouse_sensitivity)
		
		# 2. Calculăm și blocăm unghiul pe verticală (Pitch - sus/jos)
		pitch -= event.relative.y * mouse_sensitivity
		pitch = clamp(pitch, deg_to_rad(min_pitch), deg_to_rad(max_pitch))
		
		# 3. Aplicăm unghiul blocat pe axa X locală a camerei
		rotation.x = pitch

	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _process(delta: float) -> void:
	# Preluarea direcției de la tastatură
	var input_dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		input_dir.z -= 1.0
	if Input.is_key_pressed(KEY_S):
		input_dir.z += 1.0
	if Input.is_key_pressed(KEY_A):
		input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		input_dir.x += 1.0
	# Spațiu urcă în sus, Control coboară în jos
	if Input.is_key_pressed(KEY_SPACE):
		input_dir.y += 1.0
	if Input.is_key_pressed(KEY_CTRL):
		input_dir.y -= 1.0

	input_dir = input_dir.normalized()
	
	# Deplasare în direcția în care privește camera
	var direction := (transform.basis * input_dir)
	global_position += direction * speed * delta
