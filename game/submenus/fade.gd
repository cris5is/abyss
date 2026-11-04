extends ColorRect

func _ready() -> void:
	# Start fully black and fade out to reveal the menu on launch
	modulate.a = 1.0
	visible = true
	
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.6)
	await tween.finished
	visible = false

# Called by MenuManager when starting the game
func fade_to_black(duration: float = 0.6) -> void:
	visible = true
	modulate.a = 0.0
	
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "modulate:a", 1.0, duration)
	await tween.finished
