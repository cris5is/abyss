class_name CameraLook
extends Camera3D

@export var max_yaw_deg: float = 15.0
@export var max_pitch_deg: float = 17.0
@export var dead_zone: float = 0.1
@export var smoothing: float = 8.0
@export var enabled: bool = true

var tilt_offset: float = 0.0

var _base_yaw: float
var _base_pitch: float
var _look: Vector2 = Vector2.ZERO
var _items: Array[ItemSway] = []


func _ready() -> void:
	_base_yaw = rotation.y
	_base_pitch = rotation.x
	for c in get_children():
		if c is ItemSway:
			_items.append(c)

func _process(delta: float) -> void:
	var target := _mouse_ndc() if enabled else Vector2.ZERO
	_look = _look.lerp(target, 1.0 - exp(-smoothing * delta))

	rotation.y = _base_yaw - _look.x * deg_to_rad(max_yaw_deg)
	rotation.x = _base_pitch - _look.y * deg_to_rad(max_pitch_deg) + tilt_offset

	for item in _items:
		item.set_look(_look)
func reset_look() -> void:
	_look = Vector2.ZERO
	tilt_offset = 0.0
func _mouse_ndc() -> Vector2:
	var vp := get_viewport()
	var half: Vector2 = vp.get_visible_rect().size * 0.5
	var n: Vector2 = (vp.get_mouse_position() - half) / half
	n = n.clamp(Vector2(-1, -1), Vector2(1, 1))
	return Vector2(_apply_dead_zone(n.x), _apply_dead_zone(n.y))


func _apply_dead_zone(v: float) -> float:
	return signf(v) * maxf(absf(v) - dead_zone, 0.0) / (1.0 - dead_zone)
