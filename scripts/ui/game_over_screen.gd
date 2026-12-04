class_name GameOverScreen
extends CanvasLayer
## Shown when a character is gone for good, a moment after it died: the picture turns a little red, it says
## so at the top, what the character was (class and level, or renown) with its records at the left, and the
## way on at the bottom: the main menu or quitting. The middle stays free: the game goes on underneath, round what
## is left of the character; only the controls stop. While friends play on, they can be watched instead, one after
## the other, until all go home (see [Party]); the main menu is only there for whoever leaves them.

@export var player: Player
@export var camera: FollowCamera
@export var start_menu: StartMenu
@export var character_slots: CharacterSlots
@export var tint: Color = Color(0.45, 0.02, 0.05, 0.2)
## Seconds it takes to come up: the character melts first.
@export var delay: float = 1.2
@export var fade: float = 0.8
@export var heading_color: Color = Color(1.0, 0.36, 0.36)

## Hidden meanwhile: there is nothing left to show.
@export var hud: CanvasLayer
@export var map_display: MapDisplay
@export var watch_color: Color = Color(0.92, 1.0, 0.9)

## The character that is gone, or null if it could not be read.
var remains: CharacterSave
## The friend being watched, or null. May have left: a freed one looks like null, so ask [member is_watching].
var watched: Variant = null
var is_watching: bool = false

var _backdrop: Control = Control.new()
var _view: MenuView = MenuView.new()
var _age: float = 0.0
## The ways on are those of someone whose friends play on.
var _has_friends: bool = false


func _ready() -> void:
	visible = false
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)
	_backdrop.draw.connect(_draw_backdrop)
	_backdrop.add_child(_view)
	_backdrop.resized.connect(_place)
	_show_ways()


## Shows what was lost and takes the controls away.
func open(gone: CharacterSave) -> void:
	remains = gone
	visible = true
	_age = 0.0
	_show_ways()
	if hud != null:
		hud.visible = false
	ClassSelect.set_controls(player, camera, false)
	_backdrop.queue_redraw()


## Watches the next friend who still lives, but not [param leaving]. Returns false if there is none.
func watch_next(leaving: Player = null) -> bool:
	var living: Array[Player] = NetSession.friends().filter(func(friend: Player) -> bool: return not friend.is_gone and friend != leaving)
	if living.is_empty():
		return false
	var next: Player = living[(living.find(watched) + 1) % living.size() if is_watching and is_instance_valid(watched) else 0]
	_look_at(next)
	camera.look_enabled = true
	camera.grab_mouse(true)
	return true


## Back to what is left of the own character.
func stop_watching() -> void:
	_look_at(null)
	ClassSelect.set_controls(player, camera, false)


func _look_at(friend: Player) -> void:
	watched = friend
	is_watching = friend != null
	if friend != null and not friend.tree_exiting.is_connected(_on_leaves.bind(friend)):
		friend.tree_exiting.connect(_on_leaves.bind(friend))
	camera.target = friend if friend != null else player
	camera.snap_to_target()
	if map_display != null:
		map_display.follow(friend if friend != null else player)
	_view.visible = friend == null
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP if friend == null else Control.MOUSE_FILTER_IGNORE
	_backdrop.queue_redraw()


## Someone who was watched leaves the game: the camera and the map must not follow what is gone.
func _on_leaves(friend: Player) -> void:
	if is_watching and is_same(watched, friend) and not watch_next(friend):
		stop_watching()


func _show_ways() -> void:
	_has_friends = not NetSession.friends().is_empty()
	_view.clear()
	if _has_friends:
		_view.add_button("Watch", watch_next)
		_view.add_button("Leave friends" if NetSession.is_guest() else "Close to friends", _leave_friends)
	else:
		_view.add_button("Main menu", to_main_menu)
	_view.add_button("Quit", _quit)
	_view.selected = 0
	_place()


## Leaves them for the own estate, or ends the game for them and stays.
func _leave_friends() -> void:
	NetSession.current.leave()
	if not Travel.is_going():
		to_main_menu()


## Leaves for the title screen.
func to_main_menu() -> void:
	if is_watching:
		stop_watching()
	visible = false
	if hud != null:
		hud.visible = true
	start_menu.open()


## The lines under the heading: what the character was, and its records.
func lines() -> PackedStringArray:
	if remains == null:
		return []
	var metres: float = remains.distance_walked
	return [
		"%s, %s" % [remains.character_class.display_name, remains.standing()],
		"Damage dealt  %d" % roundi(remains.damage_dealt),
		"Monsters killed  %d" % remains.monsters_killed,
		"Bosses killed  %d" % remains.bosses_killed,
		"Distance walked  " + ("%d m" % roundi(metres) if metres < 1000.0 else "%.2f km" % (metres / 1000.0)),
		"Oozes eaten  %d" % roundi(remains.oozes.sum()),
	]


func _process(delta: float) -> void:
	if visible and _age < delay + fade:
		_age += delta
		_backdrop.modulate.a = clampf((_age - delay) / fade, 0.0, 1.0)
	if not visible:
		return
	if is_watching and (not is_instance_valid(watched) or (watched as Player).is_gone) and not watch_next():
		stop_watching()
	if not is_watching and _has_friends != not NetSession.friends().is_empty():
		_show_ways()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if not is_watching:
		_view.handle(event)
	elif event.is_action_pressed(&"menu") or event.is_action_pressed(&"ui_cancel"):
		stop_watching()
	elif event.is_action_pressed(InputActions.JUMP):
		watch_next()
	# Nothing below this screen reacts to buttons.
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()


func _quit() -> void:
	if character_slots != null:
		character_slots.quit()
	else:
		get_tree().quit()


func _place() -> void:
	_view.size = Vector2(120.0, _view.content_height())
	_view.position = Vector2((_backdrop.size.x - _view.size.x) * 0.5, _backdrop.size.y - _view.size.y - 14.0).floor()


func _draw_backdrop() -> void:
	if is_instance_valid(watched):
		_draw_watching("Watching %s" % (watched as Player).username)
		return
	_backdrop.draw_rect(Rect2(Vector2.ZERO, _backdrop.size), tint)
	PixelFont.draw_outlined(_backdrop, Vector2((_backdrop.size.x - PixelFont.width_of("Game over", 16)) * 0.5, 34.0).floor(), "Game over", heading_color, TierMark.OUTLINE, 16)
	var shown: PackedStringArray = lines()
	for i: int in shown.size():
		PixelFont.draw_outlined(_backdrop, Vector2(14.0, _backdrop.size.y - 14.0 - (shown.size() - 1 - i) * 12.0), shown[i], ItemCardView.TEXT if i == 0 else ItemCardView.LABEL, TierMark.OUTLINE)


## Whom it watches, and the keys for the next one and back.
func _draw_watching(text: String) -> void:
	var line: Vector2 = Vector2((_backdrop.size.x - PixelFont.width_of(text)) * 0.5, _backdrop.size.y - 28.0).floor()
	PixelFont.draw_outlined(_backdrop, line, text, watch_color, TierMark.OUTLINE)
	var width: float = CommandArrows.key_width(InputActions.JUMP) + CommandArrows.key_width(&"menu") + PixelFont.width_of("NextBack") + 22.0
	var at: Vector2 = Vector2((_backdrop.size.x - width) * 0.5, _backdrop.size.y - 14.0).floor()
	for way: Array in [[InputActions.JUMP, "Next"], [&"menu", "Back"]]:
		at.x += CommandArrows.draw_key(_backdrop, way[0] as StringName, at - Vector2(0.0, 3.0), watch_color) + 4.0
		PixelFont.draw_outlined(_backdrop, at, way[1] as String, ItemCardView.LABEL, TierMark.OUTLINE)
		at.x += PixelFont.width_of(way[1] as String) + 14.0
