extends Node
func play(stream: AudioStream, volume_db: float = 0.0, pitch_range: Vector2 = Vector2.ONE,offset:float=0.0,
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
		pitch_range: Vector2 = Vector2.ONE,offset:float=0.0, unit_size: float = 12.0, max_distance: float = 80.0,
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
