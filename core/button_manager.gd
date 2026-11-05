extends Node

func _ready() -> void:
	_process_existing_nodes(get_tree().root)
	
	get_tree().node_added.connect(_on_node_added)

func _process_existing_nodes(root_node: Node) -> void:
	if root_node is Button:
		_setup_button(root_node)
	for child in root_node.get_children():
		_process_existing_nodes(child)

func _on_node_added(node: Node) -> void:
	if node is Button:
		_setup_button(node)

func _setup_button(btn: Button) -> void:
	if btn.has_meta("analog_configured"):
		return
	btn.set_meta("analog_configured", true)
	
	btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	
	btn.focus_mode = Control.FOCUS_NONE 
	
	if btn.material and btn.material is ShaderMaterial:
		btn.material = btn.material.duplicate()
		
	if not btn.mouse_entered.is_connected(_set_hover.bind(btn, true)):
		btn.mouse_entered.connect(_set_hover.bind(btn, true))
	if not btn.mouse_exited.is_connected(_set_hover.bind(btn, false)):
		btn.mouse_exited.connect(_set_hover.bind(btn, false))

func _set_hover(btn: Button, hovered: bool) -> void:
	if btn.material and btn.material is ShaderMaterial:
		btn.material.set_shader_parameter("is_hovered", hovered)
