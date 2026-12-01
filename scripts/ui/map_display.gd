class_name MapDisplay
extends CanvasLayer
## Square minimap at the top right, turning with the camera, and a large map in the middle, north up,
## that M opens and closes; + and - zoom whichever is shown. Inside a [MapFloor] they show that
## storey's map over the explored map of the level.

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
## The same for the large map.
@export var large_nearest: float = 25.0
@export var large_furthest: float = 200.0

var map: ExploredMap
## The storey the player is in, or null.
var current_floor: MapFloor

var _floor_maps: Dictionary[MapFloor, ExploredMap] = {}

@onready var _small: MapView = $Small
@onready var _large: MapView = $Large


func _ready() -> void:
	map = ExploredMap.new(bounds)
	for each: MapView in [_small, _large]:
		each.map = map
		each.player = player


func _physics_process(_delta: float) -> void:
	current_floor = MapFloor.find_at(get_tree(), player.global_position)
	map_of(current_floor).explore(Vector2(player.global_position.x, player.global_position.z), sight)
	for each: ExploredMap in [map] + _floor_maps.values():
		each.process(player.get_world_3d(), get_tree(), cells_per_frame)


func _process(_delta: float) -> void:
	var floor_map: ExploredMap = _floor_maps.get(current_floor) if current_floor != null else null
	_small.yaw = camera.yaw
	_small.floor_map = floor_map
	_large.floor_map = floor_map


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


## Opens or closes the large map.
func toggle_large() -> void:
	_large.visible = not _large.visible
	_small.visible = not _large.visible


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"map"):
		toggle_large()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"map_zoom_in"):
		_zoom(1.0 / zoom_step)
	elif event.is_action_pressed(&"map_zoom_out"):
		_zoom(zoom_step)


func _zoom(factor: float) -> void:
	if _large.visible:
		_large.reach = clampf(_large.reach * factor, large_nearest, large_furthest)
	else:
		_small.reach = clampf(_small.reach * factor, nearest, furthest)
	get_viewport().set_input_as_handled()
