extends Node3D

@export_group("Look Sway (Mouse)")
@export var sway_amount: float = 0.05       # Cât de mult se devalvează obiectul
@export var max_sway: float = 0.1          # Limita maximă a devalvării
@export var sway_smoothness: float = 5.0    # Viteza cu care revine la centru

@export_group("Bobbing (Mers)")
@export var bob_freq: float = 4.0           # Frecvența legănării când te miști
@export var bob_amp: float = 0.03           # Amplitudinea mișcării sus/jos

var initial_position: Vector3
var mouse_input: Vector2 = Vector2.ZERO
var bob_time: float = 0.0

func _ready() -> void:
	# Salvăm poziția inițială a mâinii în raport cu camera
	initial_position = position

func _unhandled_input(event: InputEvent) -> void:
	# Preluăm mișcarea mouse-ului când acesta este capturat
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		mouse_input = event.relative

func _process(delta: float) -> void:
	_apply_sway(delta)
	_apply_bob(delta)

# 1. Efectul de înclinare/lag la mișcarea mouse-ului
func _apply_sway(delta: float) -> void:
	# Calculează offset-ul opus direcției în care miști mouse-ul
	var target_x: float = clamp(-mouse_input.x * sway_amount * 0.01, -max_sway, max_sway)
	var target_y: float = clamp(mouse_input.y * sway_amount * 0.01, -max_sway, max_sway)
	
	var target_pos := initial_position + Vector3(target_x, target_y, 0.0)
	
	# Interpolează lin (lerp) poziția curentă către target
	position = position.lerp(target_pos, sway_smoothness * delta)
	
	# Resetează inputul pentru cadranul următor
	mouse_input = Vector2.ZERO

# 2. Legănarea ușoară în timp ce te deplasezi (Bobbing)
func _apply_bob(delta: float) -> void:
	# Verifică dacă jucătorul apasă tastele de mișcare
	var is_moving := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D)
	
	if is_moving:
		bob_time += delta * bob_freq
		var bob_offset_y := sin(bob_time) * bob_amp
		var bob_offset_x := cos(bob_time * 0.5) * bob_amp
		
		# Adaugă mișcarea ondulatorie peste poziția calculată de sway
		position.y += bob_offset_y * delta * 5.0
		position.x += bob_offset_x * delta * 5.0
	else:
		bob_time = 0.0
