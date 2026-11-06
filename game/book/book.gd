class_name Book
extends Node3D
## The book has two poses, blended by a tween:
##   amount 0 = held in the hand (the transform it has in the editor): shows the pages, no interaction
##   amount 1 = in your face (the transform of the `read_pose` marker): the cursor works on the pages
##
## While it is in your face you can still walk and turn, but ink bottles and closets are blocked
## (GameManager.book_open). Mouse input reaches the SubViewports through a ray vs the BookPage quads.
##
## Put this script on a node that is a CHILD of RightHand (e.g. a Node3D "Book" holding the model
## and the page quads). Not on RightHand itself: ItemSway positions that node.

signal reading_started  # the book reached your face
signal reading_ended    # the book starts going back to the hand

@export var read_pose: Node3D        # Marker3D under Camera3D, where the book sits when you read
@export var duration: float = 0.45
@export var toggle_action: StringName = &"toggle_book"  # add it in Project Settings > Input Map
@export var pointer_ready_amount: float = 0.9           # the pages react to the cursor from this point

var amount: float = 0.0
var is_reading: bool = false

var _hand_local: Transform3D
var _tween: Tween
var _prev_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_HIDDEN
var _hover_page: BookPage
var _press_page: BookPage
var _hover_pos: Vector2 = Vector2(-1000, -1000)

const OFF_PAGE := Vector2(-1000, -1000)


func _ready() -> void:
	add_to_group("book")
	_hand_local = transform


func _process(_delta: float) -> void:
	# while away from the hand keep following the marker: hand sway / camera tilt move the parent
	if amount > 0.0:
		_apply()
	if _pointer_active():
		_update_hover()


func _pointer_active() -> bool:
	return is_reading and amount >= pointer_ready_amount


# ------------------------------------------------------------------
# Toggle (tweened)
# ------------------------------------------------------------------
func _unhandled_input(event: InputEvent) -> void:
	if InputMap.has_action(toggle_action) and event.is_action_pressed(toggle_action):
		toggle()
		get_viewport().set_input_as_handled()
	elif is_reading and event.is_action_pressed("ui_cancel"):
		close_book()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if is_reading:
		close_book()
	else:
		open_book()


func open_book() -> void:
	if is_reading:
		return
	if read_pose == null:
		push_warning("Book: assign `read_pose` (a Marker3D under the camera) in the Inspector.")
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and player.is_hiding:
		return  # the hands are hidden in the closet

	is_reading = true
	GameManager.book_open = true
	_prev_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED  # visible cursor, kept inside the window
	_go(1.0, func(): reading_started.emit())


func close_book() -> void:
	if not is_reading:
		return
	is_reading = false
	GameManager.book_open = false
	Input.mouse_mode = _prev_mouse_mode
	_clear_pointer()
	reading_ended.emit()
	_go(0.0)


func _go(target: float, on_done: Callable = Callable()) -> void:
	if _tween:
		_tween.kill()  # reversing mid-way continues from the current amount
	var time := maxf(duration * absf(target - amount), 0.01)
	_tween = create_tween()
	_tween.tween_method(_set_amount, amount, target, time)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if on_done.is_valid():
		_tween.tween_callback(on_done)


func _set_amount(value: float) -> void:
	amount = value
	_apply()


func _apply() -> void:
	var parent := get_parent() as Node3D
	if parent == null or read_pose == null:
		return
	# reading pose expressed in the parent's space, so it stays correct while the hand sways
	var read_local: Transform3D = parent.global_transform.affine_inverse() * read_pose.global_transform
	# keep the book's own scale: the marker only decides position and rotation
	read_local.basis = read_local.basis.orthonormalized() * Basis.from_scale(_hand_local.basis.get_scale())
	transform = _hand_local.interpolate_with(read_local, amount)


# ------------------------------------------------------------------
# Pointer: camera ray -> page quad -> mouse event inside the SubViewport
# ------------------------------------------------------------------
func _update_hover() -> void:
	var hit := _raycast_pages(get_viewport().get_mouse_position())
	var page: BookPage = hit.get("page")

	if _hover_page != null and page != _hover_page:
		_send_motion(_hover_page, OFF_PAGE)  # the cursor left that page: un-hover its buttons
	_hover_page = page

	if page and hit["pos"] != _hover_pos:
		_send_motion(page, hit["pos"])


func _input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not _pointer_active():
		return

	var hit := _raycast_pages(mb.position)
	var page: BookPage = hit.get("page")
	var pos: Vector2 = hit["pos"] if page else _hover_pos

	if mb.pressed:
		if page == null:
			return
		_press_page = page
	else:
		if _press_page == null:
			return
		page = _press_page  # a release always goes to the page where the press started
		_press_page = null

	var ev := mb.duplicate() as InputEventMouseButton
	ev.position = pos
	ev.global_position = pos
	page.viewport.push_input(ev)
	get_viewport().set_input_as_handled()


func _send_motion(page: BookPage, pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = Input.get_mouse_button_mask()
	page.viewport.push_input(ev)
	_hover_pos = pos


func _clear_pointer() -> void:
	if _hover_page != null:
		_send_motion(_hover_page, OFF_PAGE)
	_hover_page = null
	_press_page = null


## The nearest page quad under the cursor: { "page", "pos", "dist" } or {}.
func _raycast_pages(screen_pos: Vector2) -> Dictionary:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return {}
	var origin := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)

	var best := {}
	var best_dist := INF
	for node in get_tree().get_nodes_in_group("book_pages"):
		var hit: Dictionary = (node as BookPage).raycast(origin, dir)
		if not hit.is_empty() and hit["dist"] < best_dist:
			best_dist = hit["dist"]
			best = hit
			best["page"] = node
	return best
