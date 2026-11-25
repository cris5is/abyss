extends Node2D
@export var sound: AudioStream
@onready var fade:ColorRect=$Fade

func _ready() -> void:
	AudioManager.play(sound)
	fade.fade_from_black(1.0)
	await get_tree().create_timer(6.48).timeout
	AudioManager.stop_all()
	fade.modulate.a=1.0
	get_tree().change_scene_to_file("res://game/submenus/main_menu.tscn")
