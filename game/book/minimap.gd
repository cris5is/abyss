class_name Minimap
extends Control

@export_group("Textures")
@export var cell_texture: Texture2D
@export var corridor_texture: Texture2D
@export var player_icon: Texture2D
@export var enemy_icon: SpriteFrames
@export var exit_texture: Texture2D

@export_group("Size")
@export var area_size: Vector2 = Vector2(768, 768)
@export var integer_scale_up: bool = false

@export_group("Shader")
@export var map_material: Material

@export_group("Orientation")
@export var player_icon_forward_deg: float = 0.0

@export_group("Behaviour")
@export var show_player: bool = true
@export var show_enemy: bool = true
@export var connect_exit: bool = true
@export var save_debug_png: bool = false

var layout: MazeLayoutImage

var _content: Control
var _map: TextureRect
var _exit_sprite: Sprite2D
var _player_marker: Sprite2D
var _enemy_marker: AnimatedSprite2D

var _player: Node3D
var _enemy: Node3D
var _camera: Camera3D

func _ready() -> void:
	add_to_group("minimap_page")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = area_size
	size = area_size

	_content = Control.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)

	_map = TextureRect.new()
	_map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map.stretch_mode = TextureRect.STRETCH_SCALE
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.material = map_material
	_content.add_child(_map)

	_exit_sprite = Sprite2D.new()
	_exit_sprite.centered = false
	_exit_sprite.visible = false
	_exit_sprite.material = map_material
	_content.add_child(_exit_sprite)

	_player_marker = _make_marker(player_icon)
	_enemy_marker = _make_animated_marker(enemy_icon)

	set_process(false)

func setup(maze: MazeData, player: Node3D, camera: Camera3D, enemy: Node3D = null) -> void:
	if cell_texture == null or corridor_texture == null:
		push_error("Minimap: cell_texture and corridor_texture must be set in the Inspector.")
		return

	_player = player
	_camera = camera
	_enemy = enemy

	var exit_cell := Vector2i(int(maze.width / 2.0), 0)
	layout = MazeLayoutImage.generate(maze, cell_texture, corridor_texture, exit_texture, exit_cell, connect_exit)
	if save_debug_png:
		layout.image.save_png("user://maze_layout.png")
		print("Maze layout saved to: ", ProjectSettings.globalize_path("user://maze_layout.png"))

	var image_size := Vector2(layout.image.get_size())
	_map.texture = layout.to_texture()
	_map.size = image_size
	_exit_sprite.visible = layout.has_exit
	if layout.has_exit:
		_exit_sprite.texture = exit_texture
		_exit_sprite.position = Vector2(layout.exit_pos)
	_fit_to_area(image_size)

	_apply_marker_visibility()
	set_process(true)

func get_map_size() -> Vector2:
	return area_size

func _fit_to_area(image_size: Vector2) -> void:
	var s: float = minf(area_size.x / image_size.x, area_size.y / image_size.y)
	if integer_scale_up and s >= 1.0:
		s = floorf(s)
	_content.scale = Vector2(s, s)
	_content.position = ((area_size - image_size * s) * 0.5).floor()
	custom_minimum_size = area_size
	size = area_size

func _process(_delta: float) -> void:
	_apply_marker_visibility()

	if is_instance_valid(_player):
		_player_marker.position = _world_to_map(_player.global_position)

		var cam: Camera3D = _camera if is_instance_valid(_camera) else get_viewport().get_camera_3d()
		if cam:
			var fwd := -cam.global_transform.basis.z
			var flat := Vector2(fwd.x, fwd.z)
			if flat.length_squared() > 0.0001:
				_player_marker.rotation = atan2(flat.x, -flat.y) - deg_to_rad(player_icon_forward_deg)

	if is_instance_valid(_enemy):
		_enemy_marker.position = _world_to_map(_enemy.global_position)

func _apply_marker_visibility() -> void:
	_player_marker.visible = player_icon != null and show_player and _player != null
	_enemy_marker.visible = _enemy_marker.sprite_frames != null and show_enemy and _enemy != null

func reveal_player(duration: float) -> void:
	show_player = true
	_fade_marker(_player_marker, duration, func(): show_player = false)

func reveal_enemy(duration: float) -> void:
	show_enemy = true
	_fade_marker(_enemy_marker, duration, func(): show_enemy = false)

func _fade_marker(marker: Node2D, duration: float, on_done: Callable) -> void:
	marker.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(marker, "modulate:a", 1.0, 0.3)
	t.tween_interval(maxf(duration - 0.8, 0.0))
	t.tween_property(marker, "modulate:a", 0.0, 0.5)
	t.tween_callback(on_done)

func _world_to_map(world: Vector3) -> Vector2:
	return layout.cell_to_pixel(Vector2(world.x, world.z) / GridUtils.CELL_SIZE)

func _make_marker(tex: Texture2D) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	_content.add_child(s)
	return s
	
func _make_animated_marker(tex: SpriteFrames) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = tex
	s.scale=Vector2(0.8,0.8)
	_content.add_child(s)
	s.play("default")
	return s
