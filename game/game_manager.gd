extends Node
var maze_size:int=10
func _input(event: InputEvent) -> void:
	# Verificăm dacă tasta apăsată este F11
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11:
			toggle_fullscreen()

func toggle_fullscreen() -> void:
	# Verificăm modul actual al ferestrei
	var current_mode = DisplayServer.window_get_mode()
	
	if current_mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		# Dacă e fullscreen, îl trecem în windowed (fereastră normală)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		# Altfel, îl setăm pe ecran complet
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
