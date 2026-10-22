extends Node3D
class_name ItemSway
@export var sway_distance: float = 0.04
@export var bob_amplitude: float = 0.03
@export var look_rotation_deg: float = 1.0
@export var look_smoothing: float = 5.0

var _base_rot: Vector3
var _look: Vector2 = Vector2.ZERO
var _look_target: Vector2 = Vector2.ZERO

func set_look(ndc: Vector2) -> void:
	_look_target = ndc

func _process(delta: float) -> void:
	_look = _look.lerp(_look_target, 1.0 - exp(-look_smoothing * delta))
	rotation.y = _base_rot.y + _look.x * deg_to_rad(look_rotation_deg)
	rotation.x = _base_rot.x + _look.y * deg_to_rad(look_rotation_deg)
	
var original_pos_x: float = 0.0
var original_pos_y: float = 0.0
var is_left_hand:int
var swap=-1
func _ready() -> void:
	original_pos_x = position.x
	original_pos_y = position.y

func play_sway(delta_index: int, duration: float) -> void:
	var multiplier = 1.0 if is_left_hand else 0.7
	var target_pos_x = original_pos_x - (delta_index * sway_distance*multiplier)
	
	var tween = create_tween()
	tween.tween_property(self, "position:x", target_pos_x, duration * 0.4)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "position:x", original_pos_x, duration * 0.6)\
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)

func play_bob(duration: float) -> void:
	
	var dir_multiplier = -0.7*swap if is_left_hand else 0.4*swap
	swap*=-1
	var target_y = original_pos_y + (bob_amplitude*dir_multiplier)
	
	var t_bob = create_tween()
	t_bob.tween_property(self, "position:y", target_y, duration * 0.4)\
		.set_ease(Tween.EASE_OUT)
	t_bob.tween_property(self, "position:y", original_pos_y, duration * 0.6)\
		.set_ease(Tween.EASE_IN_OUT)
