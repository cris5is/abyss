extends ColorRect

func _ready() -> void:
	modulate.r=0
	modulate.g=0
	modulate.b=0
	modulate.a = 1.0
	visible = true
	await get_tree().create_timer(0.5).timeout
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.7)
	await tween.finished
	visible = false

func fade_to_black(duration: float = 0.6) -> void:
	modulate.r=0
	modulate.g=0
	modulate.b=0
	visible = true
	modulate.a = 0.0
	
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "modulate:a", 1.0, duration)
	await tween.finished
	
func fade_from_black(duration: float = 0.6) -> void:
	modulate.r=0
	modulate.g=0
	modulate.b=0
	visible = true
	modulate.a = 1.0
	
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "modulate:a", 0.0, duration)
	await tween.finished
	visible=true
	
func fade_to_white(duration: float = 0.6) -> void:
	modulate.r=255
	modulate.g=255
	modulate.b=255
	visible = true
	modulate.a = 0.0
	
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "modulate:a", 1.0, duration)
	await tween.finished
	
func fade_from_white(duration: float = 0.6) -> void:
	modulate.r=255
	modulate.g=255
	modulate.b=255
	visible = true
	modulate.a = 1.0
	
	var tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "modulate:a", 0.0, duration)
	await tween.finished
	visible=false
