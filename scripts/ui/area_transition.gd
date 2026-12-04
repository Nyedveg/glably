class_name AreaTransition
extends CanvasLayer
## The way from one map to the next, over everything: the screen goes dark, the next map loads in the
## background and takes over under the dark, and the dark fades out with the map's name in large
## letters at the top (see [Travel] and [member GameShell.area_name]). Only looks, but in a game with friends the
## dark stays, and the controls wait, until all are there (see [Party]). It lives under the tree's root, so it
## outlasts the map it began in, and frees itself once the name has faded.

signal went_dark

enum Phase { DARKENING, DARK, ARRIVING }

@export var fade_out_time: float = 0.35
@export var fade_in_time: float = 0.6
## Seconds the name stays, and the last of them it fades.
@export var title_time: float = 2.5
@export var title_fade: float = 0.6
## Size 16 draws the pixel font twice as large.
@export var title_size: int = 16
@export var title_baseline: float = 44.0
@export var title_color: Color = Color(0.92, 1.0, 0.9)
@export var outline_color: Color = Color(0.04, 0.06, 0.05)
@export var waiting_text: String = "Waiting for friends"

var phase: Phase = Phase.DARKENING
## How dark the screen is, 0 to 1.
var darkness: float = 0.0
var title: String = ""

var _title_left: float = 0.0
var _canvas: Control


## Starts darkening the screen over the map being played.
static func begin(tree: SceneTree) -> AreaTransition:
	var transition: AreaTransition = AreaTransition.new()
	tree.root.add_child(transition)
	return transition


func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The pixel font drawn four times as large stays sharp only without filtering.
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_canvas)
	add_child(_canvas)


func _process(delta: float) -> void:
	if phase == Phase.DARKENING:
		darkness = minf(darkness + delta / fade_out_time, 1.0)
		if darkness >= 1.0:
			phase = Phase.DARK
			went_dark.emit()
	elif phase == Phase.ARRIVING:
		darkness = maxf(darkness - delta / fade_in_time, 0.0)
		_title_left -= delta
		if darkness <= 0.0 and _title_left <= 0.0:
			queue_free()
	_canvas.queue_redraw()


## Loads [param scene_path] in the background and changes to it under the dark, then arrives there.
func switch_to(scene_path: String) -> void:
	var tree: SceneTree = get_tree()
	ResourceLoader.load_threaded_request(scene_path)
	while ResourceLoader.load_threaded_get_status(scene_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await tree.process_frame
	tree.change_scene_to_packed(ResourceLoader.load_threaded_get(scene_path) as PackedScene)
	# The map builds itself, and a dungeon rolls its enemies on its first tick: all under the dark.
	for i: int in 3:
		await tree.process_frame
	await tree.physics_frame
	var shell: GameShell = tree.current_scene.get_node_or_null("Shell") as GameShell if tree.current_scene != null else null
	await _wait_for_friends(shell)
	arrive(shell.area_name if shell != null else "")


## Nobody moves about in the dark.
func _wait_for_friends(shell: GameShell) -> void:
	var source: LocalInputSource = shell.get_player().input_source as LocalInputSource if shell != null and Party.is_waiting() else null
	var could_move: bool = source != null and source.input_enabled
	if could_move:
		source.input_enabled = false
	while Party.is_waiting():
		await get_tree().process_frame
	if could_move and is_instance_valid(source):
		source.input_enabled = true


## No menu opens there either.
func _input(event: InputEvent) -> void:
	if phase == Phase.DARK and Party.is_waiting() and not event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()


## Fades the dark out under [param area_name].
func arrive(area_name: String) -> void:
	title = area_name
	_title_left = title_time if not area_name.is_empty() else 0.0
	phase = Phase.ARRIVING


func _draw_canvas() -> void:
	var screen: Vector2 = _canvas.size
	_canvas.draw_rect(Rect2(Vector2.ZERO, screen), Color(0.0, 0.0, 0.0, darkness))
	if phase == Phase.DARK and Party.is_waiting():
		PixelFont.draw_centered(_canvas, (screen * 0.5).floor(), waiting_text, title_color)
	if phase != Phase.ARRIVING or _title_left <= 0.0:
		return
	var alpha: float = clampf(_title_left / title_fade, 0.0, 1.0)
	var left: float = (screen.x - PixelFont.width_of(title, title_size)) * 0.5
	PixelFont.draw_outlined(_canvas, Vector2(left, title_baseline), title, Color(title_color, alpha), Color(outline_color, alpha), title_size)
