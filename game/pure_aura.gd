extends Node3D
@onready var cell:PackedScene=preload("res://maze/world/new_cell.tscn")
var cell_instance: NewCell
func _ready() -> void:
	cell_instance = cell.instantiate() as NewCell
	add_child(cell_instance)
	cell_instance.setup_walls(false,true,true,true)
	
	pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
