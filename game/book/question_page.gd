class_name QuestionPage
extends Control
const DIR_NAMES: Array[String] = ["Nord", "Est", "Sud", "Vest"]

@export_group("Sounds")
@export var evaporate_sound: AudioStream 
@export var scribble_sound: AudioStream 

@export_group("Look")
@export var ink_material: ShaderMaterial
@export var start_threshold: float = 0.365
@export var evaporate_time: float = 0.7
@export var busy_threshold: float = 0.6

@export_group("Answer reveal")
@export var answer_fade_in: float = 0.3
@export var answer_hold: float = 1.5
@export var answer_fade_out: float = 0.4
@export var notice_hold: float = 1.2

@export_group("Ink-in when the book opens")
@export var ink_in_on_open: bool = false
@export var ink_in_time: float = 0.8
@export var ink_in_stagger: float = 0.08

@export_group("Costs")
@export var locator_cost: int = 1
@export var refill_cost: int = 1
@export var reveal_duration: float = 8.0

@export_group("How close is it? (path steps)")
@export var very_close_steps: int = 2
@export var close_steps: int = 4
@export var far_steps: int = 7

@export_group("Scene references")
@export var minimap: Minimap
@export var ink_label: Label
@export var answer_label: Label

var _maze: MazeData
var _player: Player
var _enemy: Enemy
var _options: Array[InkOption] = []
var _answer_tween: Tween
var _locked: bool = false

func _ready() -> void:
	add_to_group("question_page")

	if answer_label:
		answer_label.modulate.a = 0.0
		var ink := answer_label.material as ShaderMaterial
		if ink:
			ink = ink.duplicate() as ShaderMaterial
			ink.set_shader_parameter("hole_threshold", 1.0)
			answer_label.material = ink

	for node in find_children("*", "Control", true, false):
		if node is InkOption:
			_options.append(node)
	for option in _options:
		option.bind(ink_material, start_threshold)
		option.activated.connect(_on_option_activated)

	GameManager.ink_changed.connect(_update_ink_label)
	_update_ink_label(GameManager.ink)

func setup(maze: MazeData, player: Player, enemy: Enemy) -> void:
	_maze = maze
	_player = player
	_enemy = enemy

	if minimap:
		minimap.show_player = false
		minimap.show_enemy = false
		minimap.setup(maze, player, player.camera_3d, enemy)

	var book := get_tree().get_first_node_in_group("book") as Book
	if book and ink_in_on_open and not book.reading_started.is_connected(_play_ink_in):
		book.reading_started.connect(_play_ink_in)

func _play_ink_in() -> void:
	var i := 0
	for option in _options:
		option.ink_in(ink_in_time, i * ink_in_stagger)
		i += 1

func _update_ink_label(amount: int) -> void:
	if ink_label:
		ink_label.text = "Cerneală: %d" % amount

func _reveal(text: String, hold: float, lock: bool) -> void:
	if answer_label == null:
		return
	if _answer_tween:
		_answer_tween.kill()

	answer_label.text = text
	_set_locked(lock)

	var ink := answer_label.material as ShaderMaterial
	if ink and answer_label.modulate.a < 0.05:
		ink.set_shader_parameter("hole_threshold", 1.0)  # start fully dissolved

	_answer_tween = create_tween()
	_answer_tween.tween_property(answer_label, "modulate:a", 1.0, answer_fade_in)
	if ink:
		_answer_tween.parallel().tween_method(_set_answer_threshold, 1.0, start_threshold, answer_fade_in)
	_answer_tween.tween_interval(hold)
	_answer_tween.tween_property(answer_label, "modulate:a", 0.0, answer_fade_out)
	if ink:
		_answer_tween.parallel().tween_method(_set_answer_threshold, start_threshold, 1.0, answer_fade_out)
	_answer_tween.tween_callback(_set_locked.bind(false))

func _set_answer_threshold(value: float) -> void:
	var ink := answer_label.material as ShaderMaterial
	if ink:
		ink.set_shader_parameter("hole_threshold", value)

func _set_locked(value: bool) -> void:
	_locked = value
	for option in _options:
		option.set_locked(value)

func _say(text: String) -> void:
	_reveal(text, notice_hold, false)

func _on_option_activated(option: InkOption) -> void:
	if _locked:
		return
	match option.kind:
		InkOption.Kind.TOP_HALF, InkOption.Kind.LEFT_HALF, InkOption.Kind.FACING, InkOption.Kind.CLOSE:
			_ask(option)
		InkOption.Kind.SHOW_MY_WAY:
			_try_reveal(option, minimap.reveal_player if minimap else Callable())
		InkOption.Kind.SHOW_ITS_GAZE:
			_try_reveal(option, minimap.reveal_enemy if minimap else Callable())
		InkOption.Kind.REFILL:
			_refill(option)

func _ask(option: InkOption) -> void:
	if option.spent or _maze == null or _player == null:
		return
	_reveal(_answer(option.kind), answer_hold, true)
	AudioManager.play(evaporate_sound, -3, Vector2(0.8, 1.1))
	option.consume(evaporate_time)

func _answer(kind: InkOption.Kind) -> String:
	match kind:
		InkOption.Kind.TOP_HALF:
			return _half_answer(_player_cell().y, _maze.height)
		InkOption.Kind.LEFT_HALF:
			return _half_answer(_player_cell().x, _maze.width)
		InkOption.Kind.FACING:
			return "%s" % DIR_NAMES[_player.facing_index]
		InkOption.Kind.CLOSE:
			return _closeness_answer()
	return ""

func _half_answer(value: int, size: int) -> String:
	var mid: float = (size - 1) / 2.0
	if is_equal_approx(float(value), mid):
		return "Mijloc"
	return "Da" if float(value) < mid else "Nu"

func _closeness_answer() -> String:
	if _enemy == null:
		return "..."
	var path := EnemyPathfinding.find_path(_enemy.cell, _player_cell(), _maze)
	if path.is_empty():
		return "..."
	var steps := path.size() - 1
	if steps <= very_close_steps:
		return "<O>"
	if steps <= close_steps:
		return "Aproape"
	if steps <= far_steps:
		return "Departe"
	return "Uită până ce"

func _player_cell() -> Vector2i:
	return GridUtils.world_to_cell(_player.global_position)

func _try_reveal(option: InkOption, reveal: Callable) -> void:
	if option.busy or not reveal.is_valid():
		return
	if not GameManager.spend_ink(locator_cost):
		_say("N-ai cerneală")
		option.pulse()
		return

	reveal.call(reveal_duration)
	AudioManager.play(scribble_sound, 0, Vector2(0.8, 1.1))
	AudioManager.play(evaporate_sound, -3, Vector2(0.8, 1.1))
	option.busy = true
	option.set_threshold(busy_threshold, evaporate_time)
	await get_tree().create_timer(reveal_duration).timeout
	option.set_threshold(start_threshold, evaporate_time)
	option.busy = false

func _refill(option: InkOption) -> void:
	var used: Array[InkOption] = []
	for o in _options:
		if o.is_question() and o.threshold > start_threshold + 0.001:
			used.append(o)

	if used.is_empty():
		_say("N-ai ce umple")
		option.pulse()
		return
	if not GameManager.spend_ink(refill_cost):
		_say("N-ai cerneală")
		option.pulse()
		return

	for o in used:
		o.refill(evaporate_time)
