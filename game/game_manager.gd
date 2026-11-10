extends Node

signal ink_changed(amount: int)
var can_toggle_book = true
var maze_size: int = 10
var ink_rate: int = 30
var closet_rate: int = 40
var book_open: bool = false

var ink: int = 0:
	set(value):
		ink = maxi(value, 0)
		ink_changed.emit(ink)


func add_ink(amount: int = 1) -> void:
	ink += amount

func spend_ink(cost: int) -> bool:
	if ink < cost:
		return false
	ink -= cost
	return true

func reset_run() -> void:
	ink = 0
	book_open = false

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11:
			toggle_fullscreen()

func toggle_fullscreen() -> void:
	var current_mode = DisplayServer.window_get_mode()
	
	if current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
