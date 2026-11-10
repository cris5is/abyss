class_name Enemy
extends Node3D
## ROAMING: wanders around the player. HUNTING: starts the instant he sees you.
## CLOSET: you hid while he was hunting: he vanishes, then shows up at the closet and either
## jumpscares you (he saw you enter) or does the counter attack (he did not) and leaves.
## He ALWAYS faces the player. He is caught-by-touch: his Hitbox (Area3D) overlapping the player's.
## The only looping animation is idle: walking and running are the same idle, moved by code.

signal player_caught
signal closet_counter_started

enum State { ROAMING, HUNTING, CLOSET }

# Glitch overlay drawn on top of the model (material_overlay): bands of the model slide sideways
# and the model gets a chromatic aberration (red / blue pushed apart).
# Another look? Assign your own Shader to `glitch_shader` (it needs an `intensity` uniform, 0..1).
const GLITCH_SHADER_CODE := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float chroma = 0.006;       // chromatic aberration, in screen UV (0.006 = about 8 px at 1366 wide)
uniform float max_shift = 0.25;     // metres a band can slide sideways (on screen)
uniform float band_density = 14.0;  // bands per metre of height
uniform float band_chance = 0.22;   // share of the bands displaced at a given moment
uniform float tick_rate = 12.0;     // how often the pattern changes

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
	// a displaced band shows the screen as it was at its ORIGINAL position (= the model slid sideways)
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
@export var anim_idle: StringName = &"idle"                         # loop: also used while walking / running
@export var anim_jumpscare: StringName = &"jumpscare"               # caught in the open
@export var anim_closet_opening: StringName = &"closet_opening"     # he saw you enter: opens the closet, then the normal jumpscare

@export_group("Timing")
@export var step_duration: float = 1.75
@export var hunt_step_duration: float = 1.25
@export var hunt_step_cooldown: float = 0.8
@export var jumpscare_time: float = 0.0
@export var closet_jumpscare_time: float = 0.0
@export var closet_counter_time: float = 2.5

@export_group("Vision")
@export var lose_sight_time: float = 10.0

@export_group("Random walking")
@export var roam_min_radius: int = 2
@export_range(0.05, 1.0) var roam_radius_ratio: float = 0.3
@export var roam_steps_before_repick: int = 6                 # long walks pick a new target now and then
@export var roam_pause: float = 1.0

@export_group("Sounds")
@export var roam_scream: AudioStream       # random scream while he walks around
@export var detect_scream: AudioStream     # short scream when the hunt starts
@export var hunt_loop: AudioStream         # glitchy chase sound, plays for the whole hunt (loops)
@export var jumpscare_sound: AudioStream   # open jumpscare and closet jumpscare
@export var counter_sound: AudioStream     # closet counter attack
@export var roam_scream_min: float = 8.0   # seconds between roaming screams (random in this range)
@export var roam_scream_max: float = 20.0
@export var sound_unit_size: float = 12.0  # distance (m) at which his 3D sounds start to fade
@export var sound_max_distance: float = 80.0

@export_group("Hitbox")
@export var hitbox: Area3D                     # his hitbox; empty = the child called "Hitbox", else one is created
@export var hitbox_radius: float = 0.6         # size of the created one
@export var hitbox_height: float = 1.8

@export_group("Closet")
@export var closet_delay_min: float = 0.5      # he is invisible for a random time in this range...
@export var closet_delay_max: float = 2.0      # ...then appears and does the animation
@export var closet_stand_distance: float = 2.0 # metres in front of the hidden player where he appears
@export var retreat_min_distance: int = 5      # after the counter attack he is teleported at least this far

@export_group("Facing")
@export var face_smoothing: float = 14.0            # how fast he rotates to follow you
@export var model_forward_offset_deg: float = 0.0   # 180 if your model looks toward +Z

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

@export var death_scene_path: String = "res://game/death_screen.tscn"

var state: State = State.ROAMING
var maze: MazeData
var player: Player
var cell: Vector2i

@onready var anim: AnimationPlayer = get_node_or_null("AnimationPlayer")

var _run_id: int = 0
var _moving: bool = false
var _caught: bool = false
var _sees_player: bool = false
var _last_known: Vector2i
var _lost_timer: float = 0.0
var _vision_timer: float = 0.0
var _closet_cell: Vector2i
var _closet_dir: Vector2i = Vector2i.ZERO   # grid direction of the wall that holds the closet
var _saw_enter: bool = false

var _hitbox: Area3D
var _meshes: Array[MeshInstance3D] = []
var _red_light: Light3D
var _glitch_mat: ShaderMaterial
var _glitch_value: float = 0.0
var _effects_on: bool = false
var _fx_tween: Tween
var _shake_tween: Tween
var _move_tween: Tween

var _voice: AudioStreamPlayer3D       # one-shot screams (roaming, detect, counter attack)
var _loop_voice: AudioStreamPlayer3D  # the hunting loop
var _scream_timer: float = 0.0


func _ready() -> void:
	for node in find_children("*", "MeshInstance3D", true, false):
		_meshes.append(node as MeshInstance3D)

	_setup_hitbox()
	_setup_audio()

	# the red light: use a child called RedLight if you made one, otherwise create it.
	# It exists from the start (energy 0), so nothing is created in the middle of the first chase.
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

	# The glitch overlay stays on the meshes from the start (intensity 0 = invisible), so the engine
	# prepares it while the level loads. Only the intensity changes during the chase.
	_ensure_glitch_material()
	for m in _meshes:
		m.material_overlay = _glitch_mat
	_enter_state(State.HUNTING)


func setup(p_maze: MazeData, start_cell: Vector2i, p_player) -> void:
	maze = p_maze
	player = p_player
	cell = start_cell
	_last_known = start_cell
	global_position = GridUtils.cell_to_world(cell, global_position.y)
	EventBus.player_hid.connect(on_player_hid)
	_prewarm_glitch()
	_enter_state(State.ROAMING)


func _process(delta: float) -> void:
	if maze == null:
		return

	_update_facing(delta)  # always, even during a jumpscare
	if _caught:
		return

	# random scream, only while he is actually walking around
	if state == State.ROAMING and _moving:
		_scream_timer -= delta
		if _scream_timer <= 0.0:
			_scream_timer = randf_range(roam_scream_min, roam_scream_max)
			_say(roam_scream)

	_vision_timer -= delta
	if _vision_timer <= 0.0:
		_vision_timer = 0.1
		_update_vision()

	# he gives up when he has not seen you for a while
	if state == State.HUNTING and not _sees_player:
		_lost_timer += delta
		if _lost_timer >= lose_sight_time:
			_enter_state(State.ROAMING)


func _physics_process(_delta: float) -> void:
	if maze == null or _caught or state == State.CLOSET or player.is_hiding:
		return
	if _hitbox_touches_player():
		_start_jumpscare()


# ------------------------------------------------------------------
# Hitbox: his Area3D overlapping the player's body or Area3D
# ------------------------------------------------------------------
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


## The player itself or anything inside the player scene (its hurtbox Area3D, its body...).
func _is_player(node: Node) -> bool:
	return node == player or player.is_ancestor_of(node)


# ------------------------------------------------------------------
# Facing: he always looks at you
# ------------------------------------------------------------------
func _update_facing(delta: float) -> void:
	var d := player.global_position - global_position
	if Vector2(d.x, d.z).length() < 0.05:
		return  # exactly on top of you: the direction is undefined
	rotation.y = lerp_angle(rotation.y, _yaw_to(player.global_position), 1.0 - exp(-face_smoothing * delta))


func _yaw_to(point: Vector3) -> float:
	var d := point - global_position
	return atan2(-d.x, -d.z) + deg_to_rad(model_forward_offset_deg)  # the model looks toward -Z


# ------------------------------------------------------------------
# Vision
# ------------------------------------------------------------------
func _update_vision() -> void:
	_sees_player = _can_see_player()
	if not _sees_player:
		return
	_last_known = player.current_grid_pos
	_lost_timer = 0.0
	if state == State.ROAMING:
		_enter_state(State.HUNTING)  # he hunts the instant he sees you


func _can_see_player() -> bool:
	if player.is_hiding:
		return false
	var pc: Vector2i = player.current_grid_pos

	if cell.x != pc.x and cell.y != pc.y:
		return false

	if GridBresenham.has_line_of_sight(cell, pc, maze):
		return true

	return false


## Called through EventBus when the player enters a closet.
## Only matters while he hunts: you are locked in until the counter attack or the jumpscare ends.
func on_player_hid(closet_cell: Vector2i, closet_dir: int) -> void:
	if state != State.HUNTING:
		return
	_closet_cell = closet_cell
	_closet_dir = _bit_to_dir(closet_dir)
	_saw_enter = _sees_player  # (value from the last vision tick, at most 0.1 s old)
	player.hide_locked = true
	_enter_state(State.CLOSET)


# ------------------------------------------------------------------
# State machine
# ------------------------------------------------------------------
func _enter_state(new_state: State) -> void:
	state = new_state
	_run_id += 1
	_lost_timer = 0.0
	var id := _run_id

	if new_state == State.HUNTING:
		_set_effects(true)
		_screen_shake(shake_duration, shake_strength)
		_say(detect_scream)
		_start_hunt_loop()
	else:
		_set_effects(false)
		_stop_hunt_loop()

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


# ---------- ROAMING: wanders in a ring around the PLAYER, sized by the maze ----------
func _roam_loop(id: int) -> void:
	while id == _run_id:
		var dest := _roam_target()
		if dest != cell:
			if not await _walk(dest, id, roam_steps_before_repick):
				return
		if cell == dest:
			await _wait(roam_pause)
		elif id == _run_id:
			await get_tree().process_frame  # target not reached yet: pick again from here


func _roam_target() -> Vector2i:
	var biggest := maxi(maze.width, maze.height)
	var radius := maxi(roam_min_radius + 1, roundi(biggest * roam_radius_ratio))
	return _random_cell_in_ring(_player_cell(), roam_min_radius, radius)


# ---------- HUNTING: straight at you, one step at a time ----------
func _hunt_loop(id: int) -> void:
	while id == _run_id:
		var target: Vector2i = _player_cell() if _sees_player else _last_known
		var p := _path_to(target)
		if p.is_empty():
			await get_tree().process_frame  # at the last known spot: the lose timer decides
			continue

		await _step_to(p[0], hunt_step_duration)
		if id != _run_id:
			return

		await _wait(hunt_step_cooldown)
		if id != _run_id:
			return


# ---------- CLOSET: he vanishes, then appears at the closet and does "the needed animation" ----------
func _closet_sequence(id: int) -> void:
	if _move_tween:
		_move_tween.kill()
	_moving = false
	visible = false  # he and his light disappear

	await _wait(randf_range(closet_delay_min, closet_delay_max))
	if id != _run_id:
		return

	_place_at_closet()

	if _saw_enter:
		await _closet_seen(id)
	else:
		await _closet_unseen(id)


## He saw you go in: he shows up, opens the closet, then the normal jumpscare plays.
func _closet_seen(id: int) -> void:
	visible = true
	_set_effects(true)
	closet_counter_started.emit(_closet_cell)  # e.g. for the closet door to open
	_play_once(anim_closet_opening)
	await _wait(_anim_length(anim_closet_opening, closet_counter_time))
	if id != _run_id:
		return
	_start_jumpscare()  # the same jumpscare as in the open: sound, animation, death scene


## He did not: he stays INVISIBLE, makes his sound at the closet, teleports away, and you can leave.
## You never see whether he "attacked" or not, you only hear it.
func _closet_unseen(id: int) -> void:
	closet_counter_started.emit()
	_say(counter_sound)
	await _wait(_counter_duration())
	if id != _run_id:
		return
	_teleport_away()
	player.hide_locked = false
	_enter_state(State.ROAMING)  # visible again, far away


## You stay locked in until the sound is over (its length, or the fallback if it has none).
func _counter_duration() -> float:
	if counter_sound and counter_sound.get_length() > 0.1:
		return counter_sound.get_length()
	return closet_counter_time


## In front of the hidden player, looking at the closet (= at you). Visibility is decided by the caller.
func _place_at_closet() -> void:
	cell = _closet_cell
	var wall := Vector3(_closet_dir.x, 0.0, _closet_dir.y)  # world direction of the closet wall
	var p := player.global_position
	global_position = Vector3(p.x, global_position.y, p.z) - wall * closet_stand_distance
	rotation.y = _yaw_to(p)


## After the counter attack: far away, preferably out of your line of sight.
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
	global_position = GridUtils.cell_to_world(cell, global_position.y)
	_last_known = cell


# ------------------------------------------------------------------
# Jumpscare in the open
# ------------------------------------------------------------------
func _start_jumpscare() -> void:
	if _caught:
		return
	_caught = true
	_run_id += 1  # stops every loop
	if _move_tween:
		_move_tween.kill()
	_moving = false
	player.is_busy = true  # no more input

	_stop_hunt_loop()
	AudioManager.play(jumpscare_sound)
	_play_once(anim_jumpscare)
	await _wait(_anim_length(anim_jumpscare, jumpscare_time))
	_catch()


func _catch() -> void:
	_caught = true
	_run_id += 1
	player_caught.emit()
	get_tree().change_scene_to_file(death_scene_path)


# ------------------------------------------------------------------
# Hunt reaction: red light, glitch, screen shake
# ------------------------------------------------------------------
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


## Draws the glitch shader once, invisibly, right in front of the camera. That compiles it and
## creates the screen-copy buffer it needs now, instead of in the middle of the first chase.
func _prewarm_glitch() -> void:
	var cam: Camera3D = player.camera_3d if player else null
	if cam == null:
		return
	var dummy := MeshInstance3D.new()
	dummy.mesh = QuadMesh.new()
	dummy.material_override = _glitch_mat  # intensity is 0: it draws nothing you can see
	dummy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dummy.position = Vector3(0.0, 0.0, -1.0)
	dummy.scale = Vector3.ONE * 0.05
	cam.add_child(dummy)
	for i in range(3):
		await get_tree().process_frame
	dummy.queue_free()


## Shakes the whole view (the hands too) by moving the camera frustum, so it never
## fights CameraLook, which owns the camera rotation.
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
	var s := strength * (1.0 - progress)  # fades out
	cam.h_offset = randf_range(-s, s)
	cam.v_offset = randf_range(-s, s)


func _shake_reset(cam: Camera3D) -> void:
	cam.h_offset = 0.0
	cam.v_offset = 0.0


# ------------------------------------------------------------------
# Movement (the model never turns and has no walk animation: idle, moved by code)
# ------------------------------------------------------------------
## Path to `dest` WITHOUT the start cell (works whether find_path includes it or not).
func _path_to(dest: Vector2i) -> Array[Vector2i]:
	var p: Array[Vector2i] = EnemyPathfinding.find_path(cell, dest, maze)
	if not p.is_empty() and p[0] == cell:
		p.pop_front()
	return p


## Roaming: walks the A* path to dest (at most max_steps cells). false if a state change interrupted it.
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
	_move_tween.tween_property(self, "global_position",
		GridUtils.cell_to_world(cell, global_position.y), maxf(duration, 0.01))
	await _move_tween.finished
	_moving = false


# ------------------------------------------------------------------
# Utilities
# ------------------------------------------------------------------
# ------------------------------------------------------------------
# Audio: his 3D voices follow him, so sounds pan and fade with his position
# ------------------------------------------------------------------
func _setup_audio() -> void:
	_voice = _make_voice()
	_loop_voice = _make_voice()
	_loop_voice.finished.connect(_on_hunt_loop_finished)
	_scream_timer = randf_range(roam_scream_min, roam_scream_max)


func _make_voice() -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.unit_size = sound_unit_size
	voice.max_distance = sound_max_distance
	add_child(voice)
	return voice


func _say(stream: AudioStream) -> void:
	if stream == null:
		return
	_voice.stream = stream
	_voice.play()


func _start_hunt_loop() -> void:
	if hunt_loop == null:
		return
	_loop_voice.stream = hunt_loop
	_loop_voice.play()


func _stop_hunt_loop() -> void:
	if _loop_voice:
		_loop_voice.stop()


## Keeps the chase sound going even if the audio file itself is not set to loop.
func _on_hunt_loop_finished() -> void:
	if state == State.HUNTING and not _caught:
		_loop_voice.play()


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

## The idle loop: only (re)started if it is not already running, so it never restarts mid-loop.
func _play_loop(anim_name: StringName) -> void:
	if anim and anim.has_animation(anim_name):
		if not anim.is_playing() or anim.current_animation != anim_name:
			anim.play(anim_name)


## A one-shot (jumpscare, closet animations): always from the start.
func _play_once(anim_name: StringName) -> void:
	if anim and anim.has_animation(anim_name):
		anim.play(anim_name)


func _anim_length(anim_name: StringName, fallback: float) -> float:
	if anim and anim.has_animation(anim_name):
		return anim.get_animation(anim_name).length
	return fallback


func _wait(seconds: float) -> void:
	await get_tree().create_timer(maxf(seconds, 0.0)).timeout
