class_name Enemy
extends Node3D

signal player_caught

enum State { ROAMING, HUNTING, CLOSET }

const GLITCH_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float chroma = 0.003;
uniform float max_shift = 0.2;
uniform float band_density = 50.0;
uniform float band_chance = 0.3;
uniform float tick_rate = 48.0;

varying float v_shift;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	float tick = floor(TIME * tick_rate);
	float band = floor((MODEL_MATRIX * vec4(VERTEX, 1.0)).y * band_density);
	float gate = step(1.0 - band_chance, hash(band + tick * 7.13));
	v_shift = (hash(band * 3.1 + tick) - 0.5) * 2.0 * max_shift * gate * intensity;
	vec3 shift_world = INV_VIEW_MATRIX[0].xyz * v_shift;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(shift_world, 0.0)).xyz;
}

void fragment() {
	float shift_uv = PROJECTION_MATRIX[0][0] * v_shift / -VERTEX.z * 0.5;
	vec2 uv = SCREEN_UV - vec2(shift_uv, 0.0);
	float ca = chroma * intensity;
	ALBEDO = vec3(
		texture(screen_tex, uv + vec2(ca, 0.0)).r,
		texture(screen_tex, uv).g,
		texture(screen_tex, uv - vec2(ca, 0.0)).b);
	ALPHA = intensity;
}
"""

@export_group("Animations")
@export var anim_idle: StringName = &"idle"

@export_group("Timing")
@export var step_duration: float = 1.75
@export var hunt_step_duration: float = 1.25
@export var hunt_step_cooldown: float = 0.8

@export_group("Vision")
@export var lose_sight_time: float = 10.0

@export_group("Roaming")
@export var roam_min_radius: int = 2
@export_range(0.05, 1.0) var roam_radius_ratio: float = 0.3
@export var roam_steps_before_repick: int = 6
@export var roam_pause: float = 1.0

@export_group("Leash")
@export var leash_radius: int = 4
@export var leash_time: float = 6.0

@export_group("Sounds")
@export var roam_scream: AudioStream
@export var detection_sound: AudioStream
@export var hunt_loop: AudioStream
@export var closet_sound: AudioStream
@export var roam_scream_min: float = 8.0
@export var roam_scream_max: float = 20.0
@export var detection_volume_db: float = 0.0
@export var hunt_loop_quiet_db: float = -40.0
@export var hunt_loop_loud_db: float = 0.0
@export var hunt_loop_fade: float = 0.6
@export var closet_sound_offset: float = 0.29
@export var sound_unit_size: float = 12.0
@export var sound_max_distance: float = 80.0

@export_group("Hitbox")
@export var hitbox: Area3D
@export var hitbox_radius: float = 0.6
@export var hitbox_height: float = 1.8

@export_group("Closet")
@export var closet_delay_min: float = 0.5
@export var closet_delay_max: float = 2.0
@export var closet_stand_distance: float = 2.0
@export var lunge_frame: int = 20
@export var closet_anim_fps: float = 24.0
@export var lunge_time: float = 0.3
@export var lunge_hit_distance: float = 1.2
@export var retreat_min_distance: int = 5

@export_group("Death")
@export var darkness_time: float = 3.0
@export var death_scene_path: String = "res://game/death_screen.tscn"

@export_group("Facing")
@export var face_smoothing: float = 14.0
@export var model_forward_offset_deg: float = 0.0

@export_group("Jitter")
@export var jitter_hunt: float = 0.12
@export var jitter_idle: float = 0.0
@export var jitter_rate: float = 30.0

@export_group("Hunt reaction")
@export var red_light_color: Color = Color(1.0, 0.05, 0.02)
@export var red_light_energy: float = 3.0
@export var red_light_range: float = 6.0
@export var red_light_height: float = 1.6
@export var red_light_fade_in: float = 0.6
@export var shake_strength: float = 0.12
@export var shake_duration: float = 0.8
@export var glitch_shader: Shader
@export var glitch_fade_in: float = 0.25
@export var glitch_fade_out: float = 0.4

var state: State = State.ROAMING
var maze: MazeData
@export var player: Player
var cell: Vector2i
var base_position: Vector3 = Vector3.ZERO

@onready var anim: AnimationPlayer = get_node_or_null("AnimationPlayer")

var _run_id: int = 0
var _moving: bool = false
var _caught: bool = false
var _lunging: bool = false
var _sees_player: bool = false
var _saw_enter: bool = false
var _last_known: Vector2i
var _lost_timer: float = 0.0
var _vision_timer: float = 0.0
var _scream_timer: float = 0.0
var _leash_timer: float = 0.0
var _closet_cell: Vector2i
var _closet_dir: Vector2i = Vector2i.ZERO

var _jitter_timer: float = 0.0
var _jitter_sign: float = 1.0
var _jitter_scale: float = 0.0

var _hitbox: Area3D
var _meshes: Array[MeshInstance3D] = []
var _red_light: Light3D
var _glitch_mat: ShaderMaterial
var _glitch_value: float = 0.0
var _effects_on: bool = false
var _hunt_player: AudioStreamPlayer
var _fx_tween: Tween
var _shake_tween: Tween
var _move_tween: Tween


func _ready() -> void:
	for node in find_children("*", "MeshInstance3D", true, false):
		_meshes.append(node as MeshInstance3D)

	_setup_hitbox()

	_red_light = get_node_or_null("RedLight") as Light3D
	if _red_light == null:
		var light := OmniLight3D.new()
		light.name = "RedLight"
		light.position = Vector3(0.0, red_light_height, 0.0)
		light.light_color = red_light_color
		light.omni_range = red_light_range
		add_child(light)
		_red_light = light
	_red_light.light_energy = 0.0

	_ensure_glitch_material()
	for m in _meshes:
		m.material_overlay = _glitch_mat

	_hunt_player = AudioManager.play_loop(hunt_loop, hunt_loop_quiet_db, self)
	_scream_timer = randf_range(roam_scream_min, roam_scream_max)


func setup(p_maze: MazeData, start_cell: Vector2i, p_player) -> void:
	maze = p_maze
	player = p_player
	cell = start_cell
	_last_known = start_cell
	base_position = GridUtils.cell_to_world(cell, global_position.y)
	global_position = base_position
	EventBus.player_hid.connect(on_player_hid)
	_prewarm_glitch()
	_enter_state(State.ROAMING)


func _process(delta: float) -> void:
	if maze == null:
		return

	_update_facing(delta)
	_update_position(delta)
	if _caught:
		return

	if state == State.ROAMING and _moving:
		_scream_timer -= delta
		if _scream_timer <= 0.0:
			_scream_timer = randf_range(roam_scream_min, roam_scream_max)
			AudioManager.play_3d(roam_scream, global_position, 0.0, Vector2.ONE, 0.0, sound_unit_size, sound_max_distance)

	if state == State.ROAMING and leash_radius > 0:
		if _cell_distance(cell, _player_cell()) > leash_radius:
			_leash_timer += delta
			if _leash_timer >= leash_time:
				_teleport_to_leash_ring()
		else:
			_leash_timer = 0.0

	_vision_timer -= delta
	if _vision_timer <= 0.0:
		_vision_timer = 0.1
		_update_vision()

	if state == State.HUNTING and not _sees_player:
		_lost_timer += delta
		if _lost_timer >= lose_sight_time:
			_enter_state(State.ROAMING)


func _physics_process(_delta: float) -> void:
	if maze == null or _caught:
		return
	if _lunging:
		if _hitbox_touches_player() or _flat_distance_to_view() <= lunge_hit_distance:
			_start_candle_death()
		return
	if state == State.CLOSET or player.is_hiding:
		return
	if _hitbox_touches_player():
		_start_candle_death()


func _setup_hitbox() -> void:
	_hitbox = hitbox if hitbox else get_node_or_null("Hitbox") as Area3D
	if _hitbox:
		return
	_hitbox = Area3D.new()
	_hitbox.name = "Hitbox"
	var capsule := CapsuleShape3D.new()
	capsule.radius = hitbox_radius
	capsule.height = hitbox_height
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position = Vector3(0.0, hitbox_height * 0.5, 0.0)
	_hitbox.add_child(shape)
	add_child(_hitbox)


func _hitbox_touches_player() -> bool:
	for body in _hitbox.get_overlapping_bodies():
		if _is_player(body):
			return true
	for area in _hitbox.get_overlapping_areas():
		if _is_player(area):
			return true
	return false


func _is_player(node: Node) -> bool:
	return node == player or player.is_ancestor_of(node)


func _view_position() -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if cam:
		return cam.global_position
	return player.global_position


func _flat_distance_to_view() -> float:
	var d := _view_position() - global_position
	return Vector2(d.x, d.z).length()


func _update_facing(delta: float) -> void:
	var target := _view_position()
	var d := target - global_position
	if Vector2(d.x, d.z).length() < 0.05:
		return
	rotation.y = lerp_angle(rotation.y, _yaw_to(target), 1.0 - exp(-face_smoothing * delta))


func _yaw_to(point: Vector3) -> float:
	var d := point - global_position
	return atan2(-d.x, -d.z) + deg_to_rad(model_forward_offset_deg)


func _update_position(delta: float) -> void:
	_jitter_timer -= delta
	if _jitter_timer <= 0.0:
		_jitter_timer = 1.0 / maxf(jitter_rate, 1.0)
		_jitter_sign = -_jitter_sign
		_jitter_scale = _jitter_sign * randf_range(0.5, 1.0)

	var offset := Vector3.ZERO
	var amount := lerpf(jitter_idle, jitter_hunt, _glitch_value)
	if amount > 0.0:
		var cam := get_viewport().get_camera_3d()
		if cam:
			var right := cam.global_transform.basis.x
			right.y = 0.0
			offset = right.normalized() * _jitter_scale * amount
	global_position = base_position + offset


func _update_vision() -> void:
	_sees_player = _can_see_player()
	if not _sees_player:
		return
	_last_known = player.current_grid_pos
	_lost_timer = 0.0
	if state == State.ROAMING:
		_enter_state(State.HUNTING)


func _can_see_player() -> bool:
	if player.is_hiding:
		return false
	var pc: Vector2i = player.current_grid_pos

	if cell.x != pc.x and cell.y != pc.y:
		return false

	if GridBresenham.has_line_of_sight(cell, pc, maze):
		return true

	return false


func on_player_hid(closet_cell: Vector2i, closet_dir: int) -> void:
	if state != State.HUNTING:
		return
	_closet_cell = closet_cell
	_closet_dir = _bit_to_dir(closet_dir)
	_saw_enter = _sees_player
	player.hide_locked = true
	_enter_state(State.CLOSET)


func _enter_state(new_state: State) -> void:
	state = new_state
	_run_id += 1
	_lost_timer = 0.0
	_lunging = false
	_leash_timer = 0.0
	var id := _run_id

	var hunting := new_state == State.HUNTING
	_set_effects(hunting)
	if hunting:
		_screen_shake(shake_duration, shake_strength)
		AudioManager.play(detection_sound, detection_volume_db)
	if _hunt_player:
		AudioManager.fade_volume(_hunt_player, hunt_loop_loud_db if hunting else hunt_loop_quiet_db, hunt_loop_fade)

	match new_state:
		State.ROAMING:
			visible = true
			_scream_timer = randf_range(roam_scream_min, roam_scream_max)
			_play_loop(anim_idle)
			_roam_loop(id)
		State.HUNTING:
			_play_loop(anim_idle)
			_hunt_loop(id)
		State.CLOSET:
			_closet_sequence(id)


func _roam_loop(id: int) -> void:
	while id == _run_id:
		var dest := _roam_target()
		if dest != cell:
			if not await _walk(dest, id, roam_steps_before_repick):
				return
		if cell == dest:
			await _wait(roam_pause)
		elif id == _run_id:
			await get_tree().process_frame


func _roam_target() -> Vector2i:
	var biggest := maxi(maze.width, maze.height)
	var radius := maxi(roam_min_radius + 1, roundi(biggest * roam_radius_ratio))
	if leash_radius > 0:
		radius = mini(radius, maxi(leash_radius, roam_min_radius + 1))
	return _random_cell_in_ring(_player_cell(), roam_min_radius, radius)


func _hunt_loop(id: int) -> void:
	while id == _run_id:
		var target: Vector2i = _player_cell() if _sees_player else _last_known
		var p := _path_to(target)
		if p.is_empty():
			await get_tree().process_frame
			continue

		await _step_to(p[0], hunt_step_duration)
		if id != _run_id:
			return

		await _wait(hunt_step_cooldown)
		if id != _run_id:
			return


func _closet_sequence(id: int) -> void:
	if _move_tween:
		_move_tween.kill()
	_moving = false

	await _wait(randf_range(closet_delay_min, closet_delay_max))
	if id != _run_id:
		return

	if _saw_enter:
		await _closet_lunge(id)
	else:
		_teleport_away()
		player.hide_locked = false
		_enter_state(State.ROAMING)


func _closet_lunge(id: int) -> void:
	_place_at_closet()

	var closet := _find_closet()
		
	AudioManager.play(closet_sound, 0.0, Vector2.ONE, closet_sound_offset)

	await _wait(float(lunge_frame) / maxf(closet_anim_fps, 1.0))
	if id != _run_id:
		return

	visible = true
	_set_effects(true)
	_lunging = true

	var target := _view_position()
	_move_tween = create_tween()
	_move_tween.tween_property(self, "base_position", Vector3(target.x, base_position.y, target.z), lunge_time)\
		.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	await _move_tween.finished
	if id != _run_id:
		return
	
	if closet and closet.has_method("play_interact_animation"):
		closet.play_interact_animation()
	await get_tree().create_timer(0.69).timeout
	closet.dim_light(closet.light)
	_start_candle_death()


func _find_closet() -> Node3D:
	if player.active_closet:
		return player.active_closet
	for node in get_tree().get_nodes_in_group("closets"):
		if "grid_pos" in node and node.grid_pos == _closet_cell:
			return node
	return null


func _place_at_closet() -> void:
	cell = _closet_cell
	var wall := Vector3(_closet_dir.x, 0.0, _closet_dir.y)
	var view := _view_position()
	base_position = Vector3(view.x, base_position.y, view.z) - wall * closet_stand_distance
	global_position = base_position
	rotation.y = _yaw_to(view)


func _teleport_away() -> void:
	var pc: Vector2i = player.current_grid_pos
	var far: Array[Vector2i] = []
	var hidden: Array[Vector2i] = []
	var farthest: Vector2i = cell
	var best: int = -1

	for y in range(maze.height):
		for x in range(maze.width):
			var c := Vector2i(x, y)
			var d: int = EnemyPathfinding._heuristic(c, pc)
			if d > best:
				best = d
				farthest = c
			if d < retreat_min_distance:
				continue
			far.append(c)
			if not GridBresenham.has_line_of_sight(c, pc, maze):
				hidden.append(c)

	var pool: Array[Vector2i] = hidden if not hidden.is_empty() else far
	cell = pool.pick_random() if not pool.is_empty() else farthest
	base_position = GridUtils.cell_to_world(cell, base_position.y)
	global_position = base_position
	_last_known = cell


func _cell_distance(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func _teleport_to_leash_ring() -> void:
	var pc := _player_cell()
	var hidden: Array[Vector2i] = []
	var seen: Array[Vector2i] = []

	for r in range(leash_radius, maxi(roam_min_radius, 1) - 1, -1):
		for y in range(pc.y - r, pc.y + r + 1):
			for x in range(pc.x - r, pc.x + r + 1):
				if x < 0 or y < 0 or x >= maze.width or y >= maze.height:
					continue
				var c := Vector2i(x, y)
				if _cell_distance(c, pc) != r:
					continue
				if GridBresenham.has_line_of_sight(c, pc, maze):
					seen.append(c)
				else:
					hidden.append(c)
		if not hidden.is_empty() or not seen.is_empty():
			break

	var pool: Array[Vector2i] = hidden if not hidden.is_empty() else seen
	if pool.is_empty():
		_leash_timer = 0.0
		return

	if _move_tween:
		_move_tween.kill()
	_moving = false
	cell = pool.pick_random()
	base_position = GridUtils.cell_to_world(cell, base_position.y)
	global_position = base_position
	_last_known = cell
	_enter_state(State.ROAMING)


func _start_candle_death() -> void:
	if _caught:
		return
	_caught = true
	_run_id += 1
	if _move_tween:
		_move_tween.kill()
	_moving = false
	visible = false
	GameManager.can_toggle_book = false
	
	AudioManager.stop_all()
	player.blow_out_candle()
	if player.is_hiding:
		player.toggle_closet_interaction()
	await _wait(darkness_time)
	_catch_now()


func _catch_now() -> void:
	_caught = true
	_run_id += 1
	player_caught.emit()
	get_tree().change_scene_to_file(death_scene_path)


func _set_effects(on: bool) -> void:
	if on == _effects_on:
		return
	_effects_on = on
	if _fx_tween:
		_fx_tween.kill()
	_fx_tween = create_tween().set_parallel(true)

	if on:
		_fx_tween.tween_property(_red_light, "light_energy", red_light_energy, red_light_fade_in)
		_fx_tween.tween_method(_set_glitch_intensity, _glitch_value, 1.0, glitch_fade_in)
	else:
		_fx_tween.tween_property(_red_light, "light_energy", 0.0, glitch_fade_out)
		_fx_tween.tween_method(_set_glitch_intensity, _glitch_value, 0.0, glitch_fade_out)


func _ensure_glitch_material() -> void:
	if _glitch_mat:
		return
	var sh := glitch_shader
	if sh == null:
		sh = Shader.new()
		sh.code = GLITCH_SHADER_CODE
	_glitch_mat = ShaderMaterial.new()
	_glitch_mat.shader = sh
	_glitch_mat.set_shader_parameter("intensity", 0.0)


func _set_glitch_intensity(value: float) -> void:
	_glitch_value = value
	_glitch_mat.set_shader_parameter("intensity", value)


func _prewarm_glitch() -> void:
	var cam: Camera3D = player.camera_3d if player else null
	if cam == null:
		return
	var dummy := MeshInstance3D.new()
	dummy.mesh = QuadMesh.new()
	dummy.material_override = _glitch_mat
	dummy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dummy.position = Vector3(0.0, 0.0, -1.0)
	dummy.scale = Vector3.ONE * 0.05
	cam.add_child(dummy)
	for i in range(3):
		await get_tree().process_frame
	dummy.queue_free()


func _screen_shake(duration: float, strength: float) -> void:
	var cam: Camera3D = player.camera_3d if player else null
	if cam == null:
		return
	if _shake_tween:
		_shake_tween.kill()
	_shake_tween = create_tween()
	_shake_tween.tween_method(_shake_step.bind(cam, strength), 0.0, 1.0, duration)
	_shake_tween.tween_callback(_shake_reset.bind(cam))


func _shake_step(progress: float, cam: Camera3D, strength: float) -> void:
	var s := strength * (1.0 - progress)
	cam.h_offset = randf_range(-s, s)
	cam.v_offset = randf_range(-s, s)


func _shake_reset(cam: Camera3D) -> void:
	cam.h_offset = 0.0
	cam.v_offset = 0.0


func _path_to(dest: Vector2i) -> Array[Vector2i]:
	var p: Array[Vector2i] = EnemyPathfinding.find_path(cell, dest, maze)
	if not p.is_empty() and p[0] == cell:
		p.pop_front()
	return p


func _walk(dest: Vector2i, id: int, max_steps: int = -1) -> bool:
	var path := _path_to(dest)
	if max_steps > 0 and path.size() > max_steps:
		var trimmed: Array[Vector2i] = []
		for i in range(max_steps):
			trimmed.append(path[i])
		path = trimmed

	for next in path:
		if id != _run_id:
			return false
		await _step_to(next, step_duration)
		if id != _run_id:
			return false
	return id == _run_id


func _step_to(next: Vector2i, duration: float) -> void:
	while _moving:
		await get_tree().process_frame
	_moving = true

	cell = next
	_move_tween = create_tween()
	_move_tween.tween_property(self, "base_position",
		GridUtils.cell_to_world(cell, base_position.y), maxf(duration, 0.01))
	await _move_tween.finished
	_moving = false


func _player_cell() -> Vector2i:
	return GridUtils.world_to_cell(player.global_position)


func _random_cell_in_ring(center: Vector2i, min_r: int, max_r: int) -> Vector2i:
	var candidates: Array[Vector2i] = []
	for y in range(center.y - max_r, center.y + max_r + 1):
		for x in range(center.x - max_r, center.x + max_r + 1):
			if x < 0 or y < 0 or x >= maze.width or y >= maze.height:
				continue
			var dist: int = maxi(absi(x - center.x), absi(y - center.y))
			if dist >= min_r and dist <= max_r:
				candidates.append(Vector2i(x, y))
	if candidates.is_empty():
		return center
	return candidates.pick_random()


func _bit_to_dir(bit: int) -> Vector2i:
	for entry in MazeData.DIRECTION_DATA:
		if entry["bit"] == bit:
			return entry["dir"]
	return Vector2i.ZERO


func _play_loop(anim_name: StringName) -> void:
	if anim and anim.has_animation(anim_name):
		if not anim.is_playing() or anim.current_animation != anim_name:
			anim.play(anim_name)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(maxf(seconds, 0.0)).timeout
