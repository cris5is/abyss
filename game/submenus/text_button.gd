class_name AnalogButton
extends Button

@onready var shader_mat: ShaderMaterial = material

func _ready() -> void:
	# 1. Eliminăm automat orice stil/pătrat/mișcare la apăsare sau hover
	add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	
	# 2. Conectăm automat semnalele de mouse fără să le legi manual în editor
	if not mouse_entered.is_connected(_on_mouse_entered):
		mouse_entered.connect(_on_mouse_entered)
	if not mouse_exited.is_connected(_on_mouse_exited):
		mouse_exited.connect(_on_mouse_exited)

func _on_mouse_entered() -> void:
	if shader_mat:
		shader_mat.set_shader_parameter("is_hovered", true)

func _on_mouse_exited() -> void:
	if shader_mat:
		shader_mat.set_shader_parameter("is_hovered", false)
