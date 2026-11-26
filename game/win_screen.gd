extends Node2D
@onready var fade=$Fade
@export var sound:AudioStream

func _ready() -> void:
	AudioManager.play(sound)
	fade.fade_from_white(1.0)
	await get_tree().create_timer(6.48/2.0).timeout
	AudioManager.stop_all()
	await fade.fade_to_black(1.0)
	Helper.load_scene("res://game/submenus/main_menu.tscn")
