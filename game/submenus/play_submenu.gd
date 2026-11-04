extends Control
@onready var size_slider: HSlider = $HSlider
@onready var value_label: Label = $Index

func _ready() -> void:
	# 1. Setăm valoarea inițială când pornește meniul
	value_label.text = str(int(size_slider.value))
	
	# 2. Conectăm semnalul când tragi de slider
	size_slider.value_changed.connect(_on_size_slider_value_changed)

func _on_size_slider_value_changed(value: float) -> void:
	# Convertim în int (număr întreg) ca să nu arate zecimale gen "10.0"
	value_label.text = str(int(value))
