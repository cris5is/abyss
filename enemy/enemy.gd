class_name Enemy
extends Node3D

signal player_caught
signal closet_knocked(rel_dir: String)

enum State { ROAMING, DETECTING, HUNTING, SEARCHING }

const REL_NAMES: Array[String] = ["forward", "right", "back", "left"]
@export_group("Durate (fallback când lipsește animația)")
@export var step_duration: float = 1.75
@export var hunt_step_duration: float = 1.25
@export var hunt_step_cooldown: float = 0.8
@export var turn_duration: float = 0.35
@export var detect_time: float = 1.2

@export_group("Viziune")
@export var light_reaches_neighbors: bool = true
@export var lose_sight_time: float = 10.0

@export_group("Roaming")
@export var roam_min_radius: int = 2
@export var roam_max_radius: int = 3
@export var roam_pause: float = 1.0

@export_group("Searching")
@export var search_radius: int = 2
@export var search_points: int = 3
@export var look_around_time: float = 2.0
@export var check_closet_chance: float = 0.5
@export var retreat_min_distance: int = 5

var state: State = State.ROAMING
var maze: MazeData
var player: Player
var cell: Vector2i
var facing: int = 0

@onready var anim: AnimationPlayer = get_node_or_null("AnimationPlayer")

var _run_id: int = 0
var _moving: bool = false
var _caught: bool = false
var _sees_player: bool = false
var _last_known: Vector2i
var _lost_timer: float = 10.0
var _vision_timer: float = 0.0
var _closet_cell: Vector2i
var _closet_index: int = 0
var _saw_enter: bool = false


func _ready() -> void:
	pass

func setup(p_maze: MazeData, start_cell: Vector2i, p_player) -> void:
	maze = p_maze
	player = p_player
	cell = start_cell
	_last_known = start_cell
	global_position = GridUtils.cell_to_world(cell, global_position.y)
	EventBus.player_hid.connect(on_player_hid)
	_enter_state(State.ROAMING)

func _process(delta: float) -> void:
	if maze == null or _caught:
		return

	_vision_timer -= delta
	if _vision_timer <= 0.0:
		_vision_timer = 0.1
		_update_vision()

	if state == State.HUNTING and not _sees_player:
		_lost_timer += delta
		if _lost_timer >= lose_sight_time:
			_enter_state(State.ROAMING)

func _update_vision() -> void:
	_sees_player = _can_see_player()
	if not _sees_player:
		return
	_last_known = player.current_grid_pos
	_lost_timer = 0.0
	if state == State.ROAMING or state == State.SEARCHING:
		_enter_state(State.DETECTING)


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
	if state != State.HUNTING and state != State.DETECTING:
		return
	_closet_cell = closet_cell
	_closet_index = _bit_to_index(closet_dir)
	_saw_enter = _sees_player
	_enter_state(State.SEARCHING)

func _enter_state(new_state: State) -> void:
	state = new_state
	_run_id += 1
	_lost_timer = 0.0
	var id := _run_id
	match new_state:
		State.ROAMING:
			_roam_loop(id)
		State.DETECTING:
			_detect_sequence(id)
		State.HUNTING:
			_hunt_loop(id)
		State.SEARCHING:
			if _saw_enter:
				_search_seen(id)
			else:
				_search_unseen(id)

func _roam_loop(id: int) -> void:
	while id == _run_id:
		var dest := _random_cell_in_ring(cell, roam_min_radius, roam_max_radius)
		if dest != cell:
			if not await _walk(dest, id, "walk", step_duration):
				return
		_play("idle")
		await _wait(roam_pause)

func _detect_sequence(id: int) -> void:
	var p: Array[Vector2i] = EnemyPathfinding.find_path( cell, player.current_grid_pos,maze)
	if not p.is_empty():
		await _turn_to_index(_dir_index(p[0] - cell))
		if id != _run_id:
			return
	_play("detect")
	await _wait(_anim_length("detect", detect_time))
	if id != _run_id:
		return
	_enter_state(State.HUNTING)

func _hunt_loop(id: int) -> void:
	while id == _run_id:
		_check_catch()
		if _caught:
			return

		var target: Vector2i = player.current_grid_pos if _sees_player else _last_known
		var p: Array[Vector2i] = EnemyPathfinding.find_path(cell, target, maze)

		if not p.is_empty() and p[0] == cell:
			p.pop_front()
		
		if p.is_empty():
			if is_inside_tree():
				await get_tree().process_frame  
			continue
			
		await _step_to(p[0], "run", hunt_step_duration)
		if id != _run_id:
			return
			
		_check_catch()

		await _wait(hunt_step_cooldown)
		if id != _run_id:
			return

func _search_seen(id: int) -> void:
	if not await _walk(_closet_cell, id, "run", hunt_step_duration):
		return
	var rel := _closet_rel_name()
	var anim_name := "jumpscare_" + rel
	_play(anim_name)
	await _wait(_anim_length(anim_name, 1.5))
	if id != _run_id:
		return
	if player.is_hiding and player.current_grid_pos == cell:
		_catch()
	else:
		_enter_state(State.ROAMING)

func _search_unseen(id: int) -> void:
	var points: Array[Vector2i] = [_last_known]
	for i in range(search_points - 1):
		points.append(_random_cell_in_ring(_last_known, 1, search_radius))
	if randf() < check_closet_chance:
		points.insert(randi_range(1, points.size()), _closet_cell)

	for pt in points:
		if not await _walk(pt, id, "walk", step_duration):
			return
		if pt == _closet_cell:
			if player.is_hiding and player.current_grid_pos == cell:
				var rel := _closet_rel_name()
				var knock_anim := "knock_" + rel
				_play(knock_anim)
				closet_knocked.emit(rel)
				await _wait(_anim_length(knock_anim, 2.5))
				if id != _run_id:
					return
				_teleport_away()
				_enter_state(State.ROAMING)
				return
		else:
			_play("look_around")
			await _wait(look_around_time)
			if id != _run_id:
				return

	_enter_state(State.ROAMING)

func _walk(dest: Vector2i, id: int, anim_name: String, fallback: float) -> bool:
	var path: Array[Vector2i] = EnemyPathfinding.find_path( cell, dest,maze)
	for next in path:
		if id != _run_id:
			return false
		await _step_to(next, anim_name, fallback)
		if id != _run_id:
			return false
		_check_catch()
	return id == _run_id

func _step_to(next: Vector2i, anim_name: String, fallback: float) -> void:
	while _moving:
		await get_tree().process_frame
	_moving = true

	await _do_turn(_dir_index(next - cell))

	cell = next
	_play(anim_name)
	var duration := _anim_length(anim_name, fallback)
	var tween := create_tween()
	tween.tween_property(self, "global_position",
		GridUtils.cell_to_world(cell, global_position.y), duration)
	await tween.finished
	_moving = false

func _turn_to_index(target: int) -> void:
	while _moving:
		await get_tree().process_frame
	_moving = true
	await _do_turn(target)
	_moving = false

func _do_turn(target: int) -> void:
	var d: int = posmod(target - facing, 4)
	if d == 0:
		return
	var delta: int = -1 if d == 3 else d
	facing = target

	var anim_name := "turn_back"
	if delta == 1:
		anim_name = "turn_right"
	elif delta == -1:
		anim_name = "turn_left"

	_play(anim_name)
	var duration := _anim_length(anim_name, turn_duration)
	var t := create_tween()
	t.tween_property(self, "rotation:y", rotation.y - float(delta) * PI / 2.0, duration)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished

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
			if not GridBresenham.has_line_of_sight( c, pc,maze):
				hidden.append(c)

	var pool: Array[Vector2i] = hidden if not hidden.is_empty() else far
	cell = pool.pick_random() if not pool.is_empty() else farthest
	global_position = GridUtils.cell_to_world(cell, global_position.y)
	_last_known = cell


func _dir_index(d: Vector2i) -> int:
	for i in range(MazeData.DIRECTION_DATA.size()):
		if MazeData.DIRECTION_DATA[i]["dir"] == d:
			return i
	return facing


func _bit_to_index(bit: int) -> int:
	for i in range(MazeData.DIRECTION_DATA.size()):
		if MazeData.DIRECTION_DATA[i]["bit"] == bit:
			return i
	return facing


## Unde e closet-ul față de direcția în care privește inamicul: forward / left / right.
func _closet_rel_name() -> String:
	return REL_NAMES[posmod(_closet_index - facing, 4)]


func _check_catch() -> void:
	if _caught or player.is_hiding:
		return


func _catch() -> void:
	_caught = true
	_run_id += 1
	player_caught.emit()


func _play(anim_name: String) -> void:
	if anim and anim.has_animation(anim_name):
		anim.play(anim_name)
		return
		
	# --- PROTOTIP FĂRĂ ANIMAȚII DIN BLENDER ---
	var mesh = $MeshInstance3D as MeshInstance3D
	if not mesh:
		return
	
	var mat = mesh.get_active_material(0)
	if not mat:
		mat = StandardMaterial3D.new()
		mesh.set_surface_override_material(0, mat)

	match anim_name:
		"detect":
			mat.albedo_color = Color.YELLOW # Galben când te detectează
			_tween_scale(Vector3(1.2, 0.8, 1.2), 0.2)
		"run":
			mat.albedo_color = Color.RED # Roșu aprins când aleargă după tine
			_tween_scale(Vector3(0.9, 1.1, 0.9), 0.15)
		"walk":
			mat.albedo_color = Color.ORANGE # Portocaliu la roaming
			_tween_scale(Vector3(1.0, 1.0, 1.0), 0.3)
		"attack", "jumpscare_forward", "jumpscare_left", "jumpscare_right":
			mat.albedo_color = Color.DARK_RED
			_tween_scale(Vector3(1.4, 0.6, 1.4), 0.1)
		_:
			mat.albedo_color = Color.GRAY
			_tween_scale(Vector3(1, 1, 1), 0.2)

func _tween_scale(target_scale: Vector3, duration: float) -> void:
	var mesh = $MeshInstance3D
	if not mesh: return
	var t = create_tween()
	t.tween_property(mesh, "scale", target_scale, duration / 2)
	t.chain().tween_property(mesh, "scale", Vector3.ONE, duration / 2)

func _anim_length(anim_name: String, fallback: float) -> float:
	if anim and anim.has_animation(anim_name):
		return anim.get_animation(anim_name).length
	return fallback

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
