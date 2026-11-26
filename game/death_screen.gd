extends Node2D
@export var sound: AudioStream
@onready var fade:ColorRect=$Fade

func _ready() -> void:
	AudioManager.play(sound)
	fade.fade_from_black(1.0)
	await get_tree().create_timer(6.48/2.0).timeout
	AudioManager.stop_all()
	await fade.fade_to_black(1.0)
	Helper.load_scene("res://game/submenus/main_menu.tscn")
