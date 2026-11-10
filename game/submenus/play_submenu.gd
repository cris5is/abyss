extends Control
@onready var maze_size_slider: HSlider = $TilesSlider
@onready var maze_value_label: Label = $TilesIndex
@onready var ink_rate_slider: HSlider = $InkSlider
@onready var ink_value_label: Label = $InkIndex
@onready var closet_rate_slider: HSlider = $ClosetSlider
@onready var closet_value_label: Label = $ClosetIndex

func _ready() -> void:
	maze_value_label.text = str(int(maze_size_slider.value))
	maze_size_slider.value_changed.connect(_on_maze_size_slider_value_changed)
	ink_value_label.text = str(int(ink_rate_slider.value))
	ink_rate_slider.value_changed.connect(_on_ink_rate_slider_value_changed)
	closet_value_label.text = str(int(closet_rate_slider.value))
	closet_rate_slider.value_changed.connect(_on_closet_rate_slider_value_changed)

func _on_maze_size_slider_value_changed(value: float) -> void:
	maze_value_label.text = str(int(value))
	
func _on_ink_rate_slider_value_changed(value: float) -> void:
	ink_value_label.text = str(int(value))
	
func _on_closet_rate_slider_value_changed(value: float) -> void:
	closet_value_label.text = str(int(value))
