extends Node3D
class_name ItemSway

@export var sway_distance: float = 0.04
@export var bob_amplitude: float = 0.03
@export var look_rotation_deg: float = 1.0
@export var look_smoothing: float = 5.0

@export_group("Lower hands")
@export_range(0.1, 1.0) var bottom_zone: float = 0.25
@export var lower_distance: float = 0.75
@export var lower_duration: float = 0.25
@export var hide_distance: float = 0.7
var _base_rot: Vector3
var _look: Vector2 = Vector2.ZERO
var _look_target: Vector2 = Vector2.ZERO

var _bob_offset: float = 0.0
var _lower_offset: float = 0.0
var _lowered: bool = false
var _lower_tween: Tween

var original_pos_x: float = 0.0
var original_pos_y: float = 0.0
var is_left_hand: int
var swap = -1

var _hide_offset: float = 0.0
var _hide_tween: Tween

func tween_hide(duration: float) -> Tween:
	if _hide_tween:
		_hide_tween.kill()
	_hide_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_hide_tween.tween_property(self, "_hide_offset", -hide_distance, duration)
	return _hide_tween

func tween_show(duration: float) -> Tween:
	if _hide_tween:
		_hide_tween.kill()
	_hide_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_hide_tween.tween_property(self, "_hide_offset", 0.0, duration)
	return _hide_tween

func set_hidden_instant() -> void:
	if _hide_tween:
		_hide_tween.kill()
	_hide_offset = -hide_distance
	
func _ready() -> void:
	original_pos_x = position.x
	original_pos_y = position.y

func set_look(ndc: Vector2) -> void:
	_look_target = ndc

func _process(delta: float) -> void:
	_look = _look.lerp(_look_target, 1.0 - exp(-look_smoothing * delta))
	rotation.y = _base_rot.y + _look.x * deg_to_rad(look_rotation_deg)
	rotation.x = _base_rot.x + _look.y * deg_to_rad(look_rotation_deg)

	if self.is_left_hand==0:
		_update_lowering()
	position.y = original_pos_y + _bob_offset + _lower_offset + _hide_offset

func _update_lowering() -> void:
	var vp := get_viewport()
	var size := vp.get_visible_rect().size
	var in_bottom := vp.get_mouse_position().y > size.y * (1.0 - bottom_zone)

	if in_bottom == _lowered:
		return
	_lowered = in_bottom

	if _lower_tween:
		_lower_tween.kill()
	_lower_tween = create_tween()
	var target := -lower_distance if _lowered else 0.0
	_lower_tween.tween_property(self, "_lower_offset", target, lower_duration)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)

func play_sway(delta_index: int, duration: float) -> void:
	var multiplier = 1.0 if is_left_hand else 0.7
	var target_pos_x = original_pos_x - (delta_index * sway_distance * multiplier)

	var tween = create_tween()
	tween.tween_property(self, "position:x", target_pos_x, duration * 0.4)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "position:x", original_pos_x, duration * 0.6)\
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)

func play_bob(duration: float) -> void:
	var dir_multiplier = -0.7 if is_left_hand else -0.4
	var target_y = bob_amplitude * dir_multiplier

	var t_bob = create_tween()
	t_bob.tween_property(self, "_bob_offset", target_y, duration * 0.4)\
		.set_ease(Tween.EASE_OUT)
	t_bob.tween_property(self, "_bob_offset", 0.0, duration * 0.6)\
		.set_ease(Tween.EASE_IN_OUT)
