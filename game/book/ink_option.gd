class_name InkOption
extends AnalogButton
signal activated(option: InkOption)
enum Kind { TOP_HALF, LEFT_HALF, FACING, CLOSE, SHOW_MY_WAY, SHOW_ITS_GAZE, REFILL }
const DEFAULTS := {
	Kind.TOP_HALF:       { "text": "Sunt în jumătatea de SUS a hărții?",  "uses": 3 },
	Kind.LEFT_HALF:      { "text": "Sunt în jumătatea de STÂNGA a hărții?", "uses": 3 },
	Kind.FACING:         { "text": "În care parte mă uit?",            "uses": 1 },
	Kind.CLOSE:          { "text": "Cât îi de aproape?",                  "uses": 1 },
	Kind.SHOW_MY_WAY:    { "text": "Arată-mi drumul.",                       "uses": 0 },
	Kind.SHOW_ITS_GAZE:  { "text": "Aratâ-i viziunea.",                     "uses": 0 },
	Kind.REFILL:         { "text": "Completează întrebarile.",              "uses": 0 },
}

@export var kind: Kind = Kind.TOP_HALF
@export var uses: int = -1

@export_group("Backdrop")
@export_range(0.0, 1.0) var ghost_alpha: float = 0.5
@export_range(0, 8) var ghost_outline: int = 3

var threshold: float = 0.0
var spent: bool = false
var locked: bool = false
var busy: bool = false
var consume_step: int = 0

var _base: float = 0.0
var _shown: float = 0.0
var _ghost: Label
var _tween: Tween

func is_question() -> bool:
	return kind <= Kind.CLOSE

func get_uses() -> int:
	return uses if uses > 0 else DEFAULTS[kind]["uses"]

func _ready() -> void:
	super()
	flat = true
	focus_mode = Control.FOCUS_NONE
	var empty := StyleBoxEmpty.new()
	for style in ["hover_pressed", "disabled", "normal_mirrored", "hover_mirrored", "pressed_mirrored",
			"disabled_mirrored", "hover_pressed_mirrored"]:
		add_theme_stylebox_override(style, empty)

	if text.is_empty():
		text = DEFAULTS[kind]["text"]

	_build_ghost()
	pressed.connect(func(): activated.emit(self))
	mouse_entered.connect(func():
		if not disabled:
			DisplayServer.cursor_set_shape(DisplayServer.CURSOR_POINTING_HAND)
	)
	mouse_exited.connect(func():
		DisplayServer.cursor_set_shape(DisplayServer.CURSOR_ARROW)
	)

func _build_ghost() -> void:
	_ghost = Label.new()
	_ghost.text = text
	_ghost.show_behind_parent = true
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.horizontal_alignment = alignment
	_ghost.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ghost.autowrap_mode = autowrap_mode
	_ghost.add_theme_font_override("font", get_theme_font("font"))
	_ghost.add_theme_font_size_override("font_size", get_theme_font_size("font_size"))
	_ghost.add_theme_color_override("font_color", Color(0, 0, 0, ghost_alpha))
	_ghost.add_theme_color_override("font_outline_color", Color(0, 0, 0, ghost_alpha))
	_ghost.add_theme_constant_override("outline_size", ghost_outline)
	add_child(_ghost)
	_ghost.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func bind(fallback: ShaderMaterial, start_threshold: float) -> void:
	_base = start_threshold
	threshold = start_threshold
	_shown = start_threshold

	var source := material as ShaderMaterial
	if source == null:
		source = fallback
	if source == null:
		return
	var m := source.duplicate() as ShaderMaterial
	m.set_shader_parameter("hole_threshold", start_threshold)
	m.set_shader_parameter("outline_thickness", 3)
	m.set_shader_parameter("outline_color", Color("e4af30ff"))
	material = m
	shader_mat = m

func set_locked(value: bool) -> void:
	locked = value
	_update_interactable()
	if value:
		DisplayServer.cursor_set_shape(DisplayServer.CURSOR_ARROW)

func _update_interactable() -> void:
	var can := not spent and not locked
	disabled = not can
	mouse_filter = Control.MOUSE_FILTER_STOP if can else Control.MOUSE_FILTER_IGNORE
	if not can and material:
		material.set_shader_parameter("is_hovered", false)


func _set_spent(value: bool) -> void:
	spent = value
	_update_interactable()

func set_threshold(to: float, time: float) -> void:
	threshold = to
	_tween_param(_shown, to, time, 0.0)

func consume(time: float) -> void:
	var max_uses = maxi(get_uses(), 1)
	var steps: Array[float] = []

	match max_uses:
		1:
			steps = [0.365, 1.0]
		3:
			steps = [0.365, 0.47, 0.553, 1.0]
		_:
			steps = [0.365, 1.0]

	consume_step = mini(consume_step + 1, steps.size() - 1)
	var target_threshold = steps[consume_step]

	set_threshold(target_threshold, time)
	_set_spent(target_threshold >= 0.999)

func refill(time: float) -> void:
	consume_step = 0
	set_threshold(_base, time)
	_set_spent(false)

func ink_in(time: float, delay: float = 0.0) -> void:
	_apply_param(1.0)
	_tween_param(1.0, threshold, time, delay)

func pulse() -> void:
	if material == null:
		return
	if _tween:
		_tween.kill()
	var peak := minf(threshold + 0.35, 1.0)
	_tween = create_tween()
	_tween.tween_method(_apply_param, _shown, peak, 0.12)
	_tween.tween_method(_apply_param, peak, threshold, 0.25)


func _tween_param(from: float, to: float, time: float, delay: float) -> void:
	if material == null:
		return
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if delay > 0.0:
		_tween.tween_interval(delay)
	_tween.tween_method(_apply_param, from, to, maxf(time, 0.01))


func _apply_param(value: float) -> void:
	_shown = value
	if material:
		material.set_shader_parameter("hole_threshold", value)
