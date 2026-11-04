class_name CameraLook
extends Camera3D

@export var max_yaw_deg: float = 15.0
@export var max_pitch_deg: float = 17.0
@export var dead_zone: float = 0.1
@export var smoothing: float = 8.0
@export var enabled: bool = true
## Cât durează tranziția când această cameră devine current
@export var transition_time: float = 0.45
## Dacă e false, look-ul după mouse se oprește cât rulează o animație
@export var look_during_animation: bool = true

var tilt_offset: float = 0.0

# Ultima poziție finală a camerei current (comună tuturor CameraLook)
static var _prev_xform: Transform3D = Transform3D.IDENTITY
static var _prev_fov: float = 75.0
static var _prev_id: int = 0
static var _prev_valid: bool = false

var _look: Vector2 = Vector2.ZERO
var _items: Array[ItemSway] = []
var _anim_players: Array[AnimationPlayer] = []

var _was_current: bool = false
var _has_written: bool = false
var _own_local: Transform3D
var _own_fov: float
var _last_local: Transform3D
var _last_fov: float

var _blending: bool = false
var _blend_t: float = 0.0
var _from_xform: Transform3D
var _from_fov: float


func _ready() -> void:
	# rulează ultimul în frame, după AnimationPlayer
	process_priority = 1000

	for c in get_children():
		if c is ItemSway:
			_items.append(c)

	# căutăm AnimationPlayer-ele din strămoși (ex: ClosetAnimation/AnimationPlayer)
	var n: Node = get_parent()
	while n and not (n is Window):
		for c in n.get_children():
			if c is AnimationPlayer:
				_anim_players.append(c)
		n = n.get_parent()


func _process(delta: float) -> void:
	if not is_current():
		_was_current = false
		return

	# Tocmai am devenit camera current -> pornim tranziția de la camera precedentă
	if not _was_current:
		_was_current = true
		_look = _mouse_ndc() if enabled else Vector2.ZERO
		if _prev_valid and _prev_id != get_instance_id() and transition_time > 0.0:
			_from_xform = _prev_xform
			_from_fov = _prev_fov
			_blend_t = 0.0
			_blending = true
		else:
			_blending = false

	# Dacă altcineva (animație/tween) a modificat camera, adoptăm poziția lui ca "de bază"
	if not _has_written or transform != _last_local:
		_own_local = transform
	if not _has_written or not is_equal_approx(fov, _last_fov):
		_own_fov = fov

	# Look după mouse
	var target := Vector2.ZERO
	if enabled and (look_during_animation or not _is_animating()):
		target = _mouse_ndc()
	_look = _look.lerp(target, 1.0 - exp(-smoothing * delta))

	var local := _own_local
	local.basis = _own_local.basis * Basis.from_euler(Vector3(
		-_look.y * deg_to_rad(max_pitch_deg) + tilt_offset,
		-_look.x * deg_to_rad(max_yaw_deg),
		0.0))

	var final_fov := _own_fov

	if _blending:
		var parent := get_parent() as Node3D
		var parent_xf := parent.global_transform if parent else Transform3D.IDENTITY
		var target_xf := parent_xf * local

		_blend_t += delta
		var w := clampf(_blend_t / transition_time, 0.0, 1.0)
		var e := w * w * (3.0 - 2.0 * w) # smoothstep

		global_transform = _from_xform.interpolate_with(target_xf, e)
		final_fov = lerpf(_from_fov, _own_fov, e)
		if w >= 1.0:
			_blending = false
	else:
		transform = local

	fov = final_fov

	_last_local = transform
	_last_fov = fov
	_has_written = true

	for item in _items:
		item.set_look(_look)

	_prev_xform = global_transform
	_prev_fov = fov
	_prev_id = get_instance_id()
	_prev_valid = true


func _is_animating() -> bool:
	for ap in _anim_players:
		if is_instance_valid(ap) and ap.is_playing():
			return true
	return false


func reset_look() -> void:
	_look = Vector2.ZERO
	tilt_offset = 0.0


func _mouse_ndc() -> Vector2:
	var vp := get_viewport()
	var half: Vector2 = vp.get_visible_rect().size * 0.5
	var n: Vector2 = (vp.get_mouse_position() - half) / half
	n = n.clamp(Vector2(-1, -1), Vector2(1, 1))
	return Vector2(_apply_dead_zone(n.x), _apply_dead_zone(n.y))


func _apply_dead_zone(v: float) -> float:
	return signf(v) * maxf(absf(v) - dead_zone, 0.0) / (1.0 - dead_zone)
