class_name InkBottle
extends Area3D

const OUTLINE_COLOR := Color(0.85, 0.65, 0.2, 1.0)
const OUTLINE_THICKNESS := 0.3

const OUTLINE_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, cull_front;

uniform vec4 outline_color : source_color = vec4(0.85, 0.65, 0.2, 1.0);
uniform float thickness = 0.01;

void vertex() {
	VERTEX += NORMAL * thickness;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
"""

@export var amount: int = 1

static var _outline_material: ShaderMaterial

var _meshes: Array[MeshInstance3D] = []
var _player: Player
var _hovered: bool = false
var _outlined: bool = false


func _ready() -> void:
	input_ray_pickable = true
	for node in find_children("*", "MeshInstance3D", true, false):
		_meshes.append(node as MeshInstance3D)

	mouse_entered.connect(func(): _hovered = true)
	mouse_exited.connect(func(): _hovered = false)
	input_event.connect(_on_input_event)


func _process(_delta: float) -> void:
	var want_outline := _hovered and _can_interact()
	if want_outline != _outlined:
		_set_outline(want_outline)


func _can_interact() -> bool:
	if GameManager.ui_open:
		return false
	if _player == null:
		_player = get_tree().get_first_node_in_group("Player") as Player
		if _player == null:
			return false
	if _player.is_hiding:
		return false
	return GridUtils.world_to_cell(_player.global_position) == GridUtils.world_to_cell(global_position)

func _set_outline(on: bool) -> void:
	_outlined = on
	var mat: Material = _get_outline_material() if on else null
	for m in _meshes:
		m.material_overlay = mat

func _on_input_event(_camera: Camera3D, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape: int) -> void:
	if not _can_interact():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		GameManager.add_ink(amount)
		queue_free()

static func _get_outline_material() -> ShaderMaterial:
	if _outline_material == null:
		var shader := Shader.new()
		shader.code = OUTLINE_SHADER_CODE
		_outline_material = ShaderMaterial.new()
		_outline_material.shader = shader
		_outline_material.set_shader_parameter("outline_color", OUTLINE_COLOR)
		_outline_material.set_shader_parameter("thickness", OUTLINE_THICKNESS)
	return _outline_material
