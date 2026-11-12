class_name InkBottle
extends Area3D
@onready var bottle_sound: AudioStream=preload("res://audio/sounds/bottle_pickup.mp3")
const OUTLINE_COLOR := Color(0.85, 0.65, 0.2, 1.0)
const OUTLINE_THICKNESS := 0.03

const OUTLINE_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, cull_front;

uniform vec4 outline_color : source_color = vec4(0.85, 0.65, 0.2, 1.0);
uniform float thickness = 0.03;
uniform float depth_push = 0.1;
uniform vec3 center = vec3(0.0);

void vertex() {
	vec4 vp = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 c = (MODELVIEW_MATRIX * vec4(center, 1.0)).xyz;

	vec2 dir = vp.xy - c.xy;
	vp.xy += normalize(dir + vec2(0.00001)) * thickness;
	vp.xyz += normalize(vp.xyz) * depth_push;

	POSITION = PROJECTION_MATRIX * vp;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
"""
@export var bottle_pickup: AudioStream
@export var amount: int = 1
static var _active_count: int = 0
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
	if GameManager.book_open:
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
	_update_cursor(on)

func _update_cursor(on: bool) -> void:
	_active_count = max(_active_count + (1 if on else -1), 0)
	if _active_count > 0:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
	else:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _exit_tree() -> void:
	if _outlined:
		_outlined = false
		_update_cursor(false)

func _on_input_event(_camera: Camera3D, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape: int) -> void:
	if not _can_interact():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		GameManager.add_ink(amount)
		AudioManager.play(bottle_sound, -10.0,Vector2(0.9,1.1),0.23)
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
