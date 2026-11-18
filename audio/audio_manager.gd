extends Node

var _fades: Dictionary = {}

func play(stream: AudioStream, volume_db: float = 0.0, pitch_range: Vector2 = Vector2.ONE, offset: float = 0.0,
		bus: StringName = &"Master") -> AudioStreamPlayer:
	if stream == null:
		return null
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(pitch_range.x, pitch_range.y)
	player.bus = bus
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play(offset)
	return player

func play_3d(stream: AudioStream, world_position: Vector3, volume_db: float = 0.0,
		pitch_range: Vector2 = Vector2.ONE, offset: float = 0.0, unit_size: float = 12.0, max_distance: float = 80.0,
		bus: StringName = &"Master") -> AudioStreamPlayer3D:
	if stream == null:
		return null
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(pitch_range.x, pitch_range.y)
	player.unit_size = unit_size
	player.max_distance = max_distance
	player.bus = bus
	add_child(player)
	player.global_position = world_position
	player.finished.connect(player.queue_free)
	player.play(offset)
	return player

func play_loop(stream: AudioStream, volume_db: float = 0.0, bound_to: Node = null,offset: float = 0.0,
		bus: StringName = &"Master") -> AudioStreamPlayer:
	if stream == null:
		return null
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.bus = bus
	add_child(player)
	player.finished.connect(player.play)
	player.play(offset)
	if bound_to:
		bound_to.tree_exited.connect(player.queue_free)
	return player

func fade_volume(player: AudioStreamPlayer, volume_db: float, time: float) -> void:
	if not is_instance_valid(player):
		return
	if _fades.has(player):
		var old: Tween = _fades[player]
		if old and old.is_valid():
			old.kill()
	var tween := create_tween()
	tween.tween_property(player, "volume_db", volume_db, maxf(time, 0.01))
	_fades[player] = tween

func stop_all() -> void:
	_fades.clear()
	for child in get_children():
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D:
			child.stop()
			child.queue_free()
