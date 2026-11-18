extends Control

@export var main_panel: Control
@export var play_submenu: Control
@export var credits_submenu: Control
@export var tutorial_submenu: Control
@export var scene_fader: Node
@export var scribble_sound: AudioStream
@onready var camera:Camera2D=$"../Camera2D"
@onready var ink_fade:ColorRect=$"../InkTransition"
@onready var posterize:ColorRect=$"../Posterize"
@onready var maze_size_slider: HSlider = $PlaySubmenu/TilesSlider
@onready var maze_value_label: Label = $PlaySubmenu/TilesIndex
@onready var ink_rate_slider: HSlider = $PlaySubmenu/InkSlider
@onready var ink_value_label: Label = $PlaySubmenu/InkIndex
@onready var closet_rate_slider: HSlider = $PlaySubmenu/ClosetSlider
@onready var closet_value_label: Label = $PlaySubmenu/ClosetIndex
@onready var credits_desc_label: Label = $CreditsSubmenu/DescriptionLabel
@onready var credits_name_label: Label = $CreditsSubmenu/NameLabel
@onready var tutorial_text_label: Label = $TutorialSubmenu/TextLabel
@onready var art: AnimatedSprite2D=$Art
var is_transitioning: bool = false
var current_active_panel: Control = null

var credits_data = [
	{"name": "Cula Cristian", "desc": "Ideea de proiect, Design, Vibe Coder.\n\nEu până am finisat inamicul să lucreze cum trebuie, mi-o ieșit ochii. Sănătate."},
	{"name": "Ciobanu Ion", "desc": "Raport și documentarea proiectului, Testing, Polishing.\n\nCeva citat de la mine."},
	{"name": "Cojocaru Alexandru", "desc": "Prezentarea proiectului, Testing\n\nCeva citat de la mine."}
]
var current_credit_index = 0

var current_tutorial_index = 0

func _ready() -> void:
	camera.zoom=Vector2(1.0,1.0)
	
	ink_fade.material = ink_fade.material.duplicate()
	ink_fade.material.set_shader_parameter("scale", 26)
	ink_fade.material.set_shader_parameter("hole_threshold", 1.0)
	
	posterize.material = posterize.material.duplicate()
	if posterize.material and posterize.material is ShaderMaterial:
		posterize.material.set_shader_parameter("levels", 25)
	else:
		printerr("Patare la material")
	
	current_active_panel = main_panel
	show_only_panel(main_panel)
	
	_setup_panel_materials(main_panel)
	_setup_panel_materials(play_submenu)
	_setup_panel_materials(credits_submenu)
	_setup_panel_materials(tutorial_submenu)

	if maze_size_slider and maze_value_label:
		maze_value_label.text = str(int(maze_size_slider.value))+"x"+str(int(maze_size_slider.value))
		if not maze_size_slider.value_changed.is_connected(_on_maze_size_slider_value_changed):
			maze_size_slider.value_changed.connect(_on_maze_size_slider_value_changed)
	if ink_rate_slider and ink_value_label:
		ink_value_label.text = str(int(ink_rate_slider.value))+"%"
		if not ink_rate_slider.value_changed.is_connected(_on_ink_rate_slider_value_changed):
			ink_rate_slider.value_changed.connect(_on_ink_rate_slider_value_changed)
	if closet_rate_slider and closet_value_label:
		closet_value_label.text = str(int(closet_rate_slider.value))+"%"
		if not closet_rate_slider.value_changed.is_connected(_on_closet_rate_slider_value_changed):
			closet_rate_slider.value_changed.connect(_on_closet_rate_slider_value_changed)
			
	_connect_button_safe("MainButtons/Play", _on_play_button_pressed)
	_connect_button_safe("MainButtons/Credits", _on_credits_button_pressed)
	_connect_button_safe("MainButtons/Tutorial", _on_tutorial_button_pressed)
	_connect_button_safe("MainButtons/Exit", _on_exit_button_pressed)
	
	_connect_button_safe("PlaySubmenu/Back", func(): switch_to_panel(main_panel))
	_connect_button_safe("CreditsSubmenu/Back", func(): switch_to_panel(main_panel))
	_connect_button_safe("TutorialSubmenu/Back", func(): switch_to_panel(main_panel))
	
	_connect_button_safe("CreditsSubmenu/NextButton", _on_credits_next_pressed)
	_connect_button_safe("CreditsSubmenu/PrevButton", _on_credits_prev_pressed)
	
	_connect_button_safe("PlaySubmenu/Start", _on_start_labyrinth_pressed)

func _process(_delta: float) -> void:
	if not current_active_panel or is_transitioning:
		return
		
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

func set_panel_shader_threshold(panel, value: float) -> void:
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
	AudioManager.play(scribble_sound,0.0, Vector2(0.9,1.1),0.3)
	if is_transitioning or not new_panel or current_active_panel == new_panel:
		return
	is_transitioning = true
	
	var tween_out = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween_out.tween_method(
		func(val): set_panel_shader_threshold(current_active_panel, val),
		0.4, 1.0, 0.4
	)
	await tween_out.finished
	
	current_active_panel.visible = false
	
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

func _on_play_button_pressed() -> void:
	switch_to_panel(play_submenu)

func _on_credits_button_pressed() -> void:
	switch_to_panel(credits_submenu)
	update_credits_display()

func _on_tutorial_button_pressed() -> void:
	switch_to_panel(tutorial_submenu)
	
func _on_exit_button_pressed() -> void:
	get_tree().quit()
	
func _on_maze_size_slider_value_changed(value: float) -> void:
	if maze_value_label:
		maze_value_label.text = str(int(value))+"x"+str(int(value))

func _on_ink_rate_slider_value_changed(value: float) -> void:
	if ink_value_label:
		ink_value_label.text = str(int(value))+"%"

func _on_closet_rate_slider_value_changed(value: float) -> void:
	if closet_value_label:
		closet_value_label.text = str(int(value))+"%"
		
func _on_start_labyrinth_pressed() -> void:
	AudioManager.play(scribble_sound,0.0, Vector2(0.9,1.1))
	if is_transitioning:
		return
	is_transitioning = true
	
	var labyrinth_size = int(maze_size_slider.value) if maze_size_slider else 11
	GameManager.maze_size = labyrinth_size
	var ink_spawn_rate = int(ink_rate_slider.value) if ink_rate_slider else 30
	GameManager.ink_rate = ink_spawn_rate
	var closet_spawn_rate = int(closet_rate_slider.value) if closet_rate_slider else 40
	GameManager.closet_rate = closet_spawn_rate

	var tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(
		func(val): posterize.material.set_shader_parameter("levels",val),
		25.0, 1.0, 1.9
	)
	tween.parallel().tween_method(
		func(val): set_panel_shader_threshold(current_active_panel, val),
		0.4, 1.0, 0.7
	)
	tween.parallel().tween_method(
		func(val): set_panel_shader_threshold(ink_fade, val),
		1.0, 0.0, 2.5
	)
	tween.parallel().tween_property(camera,"zoom",Vector2(2,2),2)
	if scene_fader and scene_fader.has_method("fade_to_black"):
		await scene_fader.fade_to_black(3)
	
	
		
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

func _on_credits_next_pressed() -> void:
	AudioManager.play(scribble_sound,0.0, Vector2(0.9,1.1),0.3)
	current_credit_index = (current_credit_index + 1) % credits_data.size()
	update_credits_display()

func _on_credits_prev_pressed() -> void:
	AudioManager.play(scribble_sound,0.0, Vector2(0.9,1.1),0.3)
	current_credit_index = (current_credit_index - 1 + credits_data.size()) % credits_data.size()
	update_credits_display()

func update_credits_display() -> void:
	if credits_name_label and credits_data.size() > 0:
		credits_name_label.text = credits_data[current_credit_index]["name"]
	if credits_desc_label and credits_data.size() > 0:
		credits_desc_label.text = credits_data[current_credit_index]["desc"]
		
func _connect_button_safe(path: String, callable: Callable) -> void:
	var btn = get_node_or_null(path)
	if btn and btn is Button:
		if not btn.pressed.is_connected(callable):
			btn.pressed.connect(callable)
	else:
		print("ATENȚIE: Nu s-a găsit niciun buton la calea: ", path)
