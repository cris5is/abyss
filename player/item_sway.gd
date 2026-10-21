extends Node3D

@export var sway_distance: float = 0.04
@export var bob_amplitude: float = 0.03
@export var is_left_hand: bool = true

var original_pos_x: float = 0.0
var original_pos_y: float = 0.0

func _ready() -> void:
	original_pos_x = position.x
	original_pos_y = position.y

func play_sway(delta_index: int, duration: float) -> void:
	var multiplier = 1.0 if is_left_hand else 0.9
	var target_pos_x = original_pos_x - (delta_index * sway_distance * multiplier)
	
	var tween = create_tween()
	tween.tween_property(self, "position:x", target_pos_x, duration * 0.4)\
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "position:x", original_pos_x, duration * 0.6)\
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)

func play_bob(duration: float) -> void:
	var dir_multiplier = -1.0 if is_left_hand else 1.0
	var target_y = original_pos_y + (bob_amplitude * dir_multiplier)
	
	var t_bob = create_tween()
	t_bob.tween_property(self, "position:y", target_y, duration * 0.4)\
		.set_ease(Tween.EASE_OUT)
	t_bob.tween_property(self, "position:y", original_pos_y, duration * 0.6)\
		.set_ease(Tween.EASE_IN_OUT)
