extends Node3D
@onready var cell:PackedScene=preload("res://maze/world/new_cell.tscn")
@onready var book=$book_1
@onready var anim_player:AnimationPlayer=$book_1/AnimationPlayer
var cell_instance: NewCell
func _ready() -> void:
	cell_instance = cell.instantiate() as NewCell
	add_child(cell_instance)
	cell_instance.setup_walls(false,true,true,true)
	anim_player.play("FadeIN")
	get_tree().create_timer(1.7083).timeout
	anim_player.play("Idle")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("shake_book"):
		anim_player.play("Shaking")
	if event.is_action("end_cutscene"):
		anim_player.play("FadeOUT")
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
