extends Control

@export var main_panel: Control
@export var play_submenu: Control
@export var credits_submenu: Control
@export var tutorial_submenu: Control

@onready var size_slider: HSlider = $PlaySubmenu/HSlider
@onready var value_label: Label = $PlaySubmenu/Index
@onready var credits_desc_label: Label = $CreditsSubmenu/DescriptionLabel
@onready var tutorial_text_label: Label = $TutorialSubmenu/TextLabel

var is_transitioning: bool = false
var current_active_panel: Control = null

var credits_data = [
	{"name": "Cula Cristian", "desc": "Programare, Algoritmi de Labirint & Shader Analog Horror."},
	{"name": "Ciobanu Ion", "desc": "Design 3D, Environment & Prop Assets."},
	{"name": "Cojocaru Alexandru", "desc": "Design 3D, Environment & Prop Assets."}
]
var current_credit_index = 0

var tutorial_pages = [
	"Pagina 1: Folosește tastele W, A, S, D pentru a naviga prin coridoarele întunecate.",
	"Pagina 2: Ferește-te de anomalii. Când ecranul pâpie, caută un adăpost.",
	"Pagina 3: Găsește ieșirea înainte ca timerul să expire."
]
var current_tutorial_index = 0

func _ready() -> void:
	current_active_panel = main_panel
	show_only_panel(main_panel)
	
	# Initialize shader materials
	_setup_panel_materials(main_panel)
	_setup_panel_materials(play_submenu)
	_setup_panel_materials(credits_submenu)
	_setup_panel_materials(tutorial_submenu)

	if size_slider and value_label:
		value_label.text = str(int(size_slider.value))
		if not size_slider.value_changed.is_connected(_on_size_slider_value_changed):
			size_slider.value_changed.connect(_on_size_slider_value_changed)

	# Connect buttons safely
	_connect_button_safe("MainButtons/Play", _on_play_button_pressed)
	_connect_button_safe("MainButtons/Credits", _on_credits_button_pressed)
	_connect_button_safe("MainButtons/Tutorial", _on_tutorial_button_pressed)
	
	_connect_button_safe("PlaySubmenu/Back", func(): switch_to_panel(main_panel))
	_connect_button_safe("CreditsSubmenu/BackButton", func(): switch_to_panel(main_panel))
	_connect_button_safe("TutorialSubmenu/BackButton", func(): switch_to_panel(main_panel))
	
	_connect_button_safe("CreditsSubmenu/NextButton", _on_credits_next_pressed)
	_connect_button_safe("CreditsSubmenu/PrevButton", _on_credits_prev_pressed)
	
	_connect_button_safe("TutorialSubmenu/NextButton", _on_tutorial_next_pressed)
	_connect_button_safe("TutorialSubmenu/PrevButton", _on_tutorial_prev_pressed)
	
	_connect_button_safe("PlaySubmenu/Start", _on_start_labyrinth_pressed)

func _process(_delta: float) -> void:
	if not current_active_panel or is_transitioning:
		return
		
	# Dynamically handle button hover outline_thickness when not transitioning
	for child in current_active_panel.find_children("*", "Control", true, true):
		if child.material and child.material is ShaderMaterial:
			var outline_thickness = 0.0
			if child is BaseButton and child.is_hovered():
				outline_thickness = 3.87
			child.material.set_shader_parameter("outline_thickness", outline_thickness)
			
	if current_active_panel.material and current_active_panel.material is ShaderMaterial:
		current_active_panel.material.set_shader_parameter("outline_thickness", 0.0)

func show_only_panel(panel_to_show: Control) -> void:
	if main_panel: main_panel.visible = (main_panel == panel_to_show)
	if play_submenu: play_submenu.visible = (play_submenu == panel_to_show)
	if credits_submenu: credits_submenu.visible = (credits_submenu == panel_to_show)
	if tutorial_submenu: tutorial_submenu.visible = (tutorial_submenu == panel_to_show)

# Ensures every panel and its children have a unique duplicated material instance
func _setup_panel_materials(panel: Control) -> void:
	if not panel:
		return
	if panel.material and panel.material is ShaderMaterial:
		panel.material = panel.material.duplicate()
		panel.material.set_shader_parameter("hole_threshold", 0.4)
		panel.material.set_shader_parameter("outline_thickness", 0.0)
		
	for child in panel.find_children("*", "Control", true, false):
		if child.material and child.material is ShaderMaterial:
			child.material = child.material.duplicate()
			child.material.set_shader_parameter("hole_threshold", 0.4)
			child.material.set_shader_parameter("outline_thickness", 0.0)

# Sets hole_threshold on the panel and all its child controls directly and zeros out outline_thickness during transitions
func set_panel_shader_threshold(panel: Control, value: float) -> void:
	if not panel:
		return
	if panel.material and panel.material is ShaderMaterial:
		panel.material.set_shader_parameter("hole_threshold", value)
		panel.material.set_shader_parameter("outline_thickness", 0.0)
		
	for child in panel.find_children("*", "Control", true, false):
		if child.material and child.material is ShaderMaterial:
			child.material.set_shader_parameter("hole_threshold", value)
			child.material.set_shader_parameter("outline_thickness", 0.0)

func switch_to_panel(new_panel: Control) -> void:
	if is_transitioning or not new_panel or current_active_panel == new_panel:
		return
	is_transitioning = true
	
	# 1. Dissolve out current active panel (0.0 -> 1.0)
	var tween_out = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween_out.tween_method(
		func(val): set_panel_shader_threshold(current_active_panel, val),
		0.4, 1.0, 0.4
	)
	await tween_out.finished
	
	current_active_panel.visible = false
	
	# 2. Prepare and dissolve in new panel (1.0 -> 0.0)
	new_panel.visible = true
	set_panel_shader_threshold(new_panel, 1.0)
	
	var tween_in = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween_in.tween_method(
		func(val): set_panel_shader_threshold(new_panel, val),
		1.0, 0.4, 0.4
	)
	await tween_in.finished
	
	current_active_panel = new_panel
	is_transitioning = false

# --- Main Menu Events ---
func _on_play_button_pressed() -> void:
	switch_to_panel(play_submenu)

func _on_credits_button_pressed() -> void:
	switch_to_panel(credits_submenu)
	update_credits_display()

func _on_tutorial_button_pressed() -> void:
	switch_to_panel(tutorial_submenu)
	update_tutorial_display()

# --- Play Submenu & Start ---
func _on_size_slider_value_changed(value: float) -> void:
	if value_label:
		value_label.text = str(int(value))

func _on_start_labyrinth_pressed() -> void:
	if is_transitioning:
		return
	is_transitioning = true
	
	var labyrinth_size = int(size_slider.value) if size_slider else 10
	GameManager.maze_size = labyrinth_size
	print("Dimensiune labirint salvată: ", GameManager.maze_size)
	
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(
		func(val): set_panel_shader_threshold(current_active_panel, val),
		0.4, 1.0, 0.6
	)
	await tween.finished
		
	var scene_path = "res://game/main.tscn"
	ResourceLoader.load_threaded_request(scene_path)
	
	var progress = []
	while true:
		var status = ResourceLoader.load_threaded_get_status(scene_path, progress)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			get_tree().change_scene_to_packed(ResourceLoader.load_threaded_get(scene_path))
			break
		elif status == ResourceLoader.THREAD_LOAD_FAILED:
			is_transitioning = false
			print("Eroare la încărcarea scenei principale!")
			break
		await get_tree().process_frame

# --- Credits & Tutorial Navigation ---
func _on_credits_next_pressed() -> void:
	current_credit_index = (current_credit_index + 1) % credits_data.size()
	update_credits_display()

func _on_credits_prev_pressed() -> void:
	current_credit_index = (current_credit_index - 1 + credits_data.size()) % credits_data.size()
	update_credits_display()

func update_credits_display() -> void:
	if credits_desc_label and credits_data.size() > 0:
		credits_desc_label.text = credits_data[current_credit_index]["desc"]

func _on_tutorial_next_pressed() -> void:
	current_tutorial_index = min(current_tutorial_index + 1, tutorial_pages.size() - 1)
	update_tutorial_display()

func _on_tutorial_prev_pressed() -> void:
	current_tutorial_index = max(current_tutorial_index - 1, 0)
	update_tutorial_display()

func update_tutorial_display() -> void:
	if tutorial_text_label and tutorial_pages.size() > 0:
		tutorial_text_label.text = tutorial_pages[current_tutorial_index]

func _connect_button_safe(path: String, callable: Callable) -> void:
	var btn = get_node_or_null(path)
	if btn and btn is Button:
		if not btn.pressed.is_connected(callable):
			btn.pressed.connect(callable)
	else:
		print("ATENȚIE: Nu s-a găsit niciun buton la calea: ", path)
