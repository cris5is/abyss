extends Control
@onready var size_slider: HSlider = $HSlider
@onready var value_label: Label = $Index

func _ready() -> void:
	value_label.text = str(int(size_slider.value))
	size_slider.value_changed.connect(_on_size_slider_value_changed)

func _on_size_slider_value_changed(value: float) -> void:
	value_label.text = str(int(value))
