class_name MapDisplay
extends CanvasLayer
## The map in one of five modes that M goes through: the square minimap at the top right, a large map in the
## middle, a see-through one without background at the left, the same at the right, and none. All turn with
## the camera; + and - zoom what is shown. Inside a [MapFloor] they show that storey's map over the explored
## map of the level.

enum Mode { SMALL, LARGE, LEFT, RIGHT, OFF }

@export var player: Player
@export var camera: FollowCamera
## Part of the world that can be mapped.
@export var bounds: Rect2 = Rect2(-60.0, -60.0, 120.0, 120.0)
## How far the player sees for the map.
@export var sight: float = 15.0
## Cells drawn per frame.
@export var cells_per_frame: int = 40

@export_group("Zoom")
## Metres from the middle to the edge, at the closest and the furthest.
@export var nearest: float = 10.0
@export var furthest: float = 45.0
@export_range(1.05, 2.0, 0.05) var zoom_step: float = 1.2
## The same for the large and the see-through map.
@export var large_nearest: float = 25.0
@export var large_furthest: float = 200.0

@export_group("Overlay")
## From the edge of the screen to the see-through map.
@export var overlay_margin: float = 12.0

var map: ExploredMap
## The storey the player is in, or null.
var current_floor: MapFloor

## See [enum Mode]. Looks only, so it is not saved.
var mode: Mode = Mode.SMALL

var _floor_maps: Dictionary[MapFloor, ExploredMap] = {}

@onready var _small: MapView = $Small
@onready var _large: MapView = $Large
## See-through over the game, at the left or the right.
@onready var _overlay: MapView = $Overlay


func _ready() -> void:
	map = ExploredMap.new(bounds)
	for each: MapView in [_small, _large, _overlay]:
		each.map = map
	follow(player)


func _physics_process(_delta: float) -> void:
	current_floor = MapFloor.find_at(get_tree(), player.global_position)
	map_of(current_floor).explore(Vector2(player.global_position.x, player.global_position.z), sight)
	for each: ExploredMap in [map] + _floor_maps.values():
		each.process(player.get_world_3d(), get_tree(), cells_per_frame)


func _process(_delta: float) -> void:
	var floor_map: ExploredMap = _floor_maps.get(current_floor) if current_floor != null else null
	for each: MapView in [_small, _large, _overlay]:
		each.yaw = camera.yaw
		each.floor_map = floor_map


## Shows the map around a player: the own one, or the friend being watched.
func follow(whom: Player) -> void:
	player = whom
	for each: MapView in [_small, _large, _overlay]:
		each.player = whom


## Returns the map of a storey, made when first needed; the map of the level for null.
func map_of(storey: MapFloor) -> ExploredMap:
	if storey == null:
		return map
	if not _floor_maps.has(storey):
		_floor_maps[storey] = ExploredMap.new(storey.rect(), storey.top(), storey.bottom())
	return _floor_maps[storey]


## Returns the minimap.
func view() -> MapView:
	return _small


## Returns the large map.
func large_view() -> MapView:
	return _large


## Returns the see-through map.
func overlay_view() -> MapView:
	return _overlay


## Shows the map another way.
func set_mode(new_mode: Mode) -> void:
	mode = new_mode
	_small.visible = mode == Mode.SMALL
	_large.visible = mode == Mode.LARGE
	_overlay.visible = mode in [Mode.LEFT, Mode.RIGHT]
	var screen: float = get_viewport().get_visible_rect().size.x
	_overlay.position.x = overlay_margin if mode == Mode.LEFT else screen - _overlay.size.x - overlay_margin


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"map"):
		set_mode((mode + 1) % Mode.size() as Mode)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"map_zoom_in"):
		_zoom(1.0 / zoom_step)
	elif event.is_action_pressed(&"map_zoom_out"):
		_zoom(zoom_step)


func _zoom(factor: float) -> void:
	if mode in [Mode.LARGE, Mode.LEFT, Mode.RIGHT]:
		var shown: MapView = _large if mode == Mode.LARGE else _overlay
		shown.reach = clampf(shown.reach * factor, large_nearest, large_furthest)
	elif mode == Mode.SMALL:
		_small.reach = clampf(_small.reach * factor, nearest, furthest)
	get_viewport().set_input_as_handled()
