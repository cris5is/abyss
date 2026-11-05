extends Area3D

@export_file("*.tscn") var win_scene_path: String = "res://scenes/win_screen.tscn"
@export var white_fade_node_path: NodePath

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("Player"):
		if body.has_method("exit_sequence"):
			body.exit_sequence(win_scene_path, global_position)
