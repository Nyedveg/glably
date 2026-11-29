class_name GameOverScreen
extends CanvasLayer
## Shown when a character is gone for good: the picture turns red, it says so, what the character
## was (class and level, or renown) with its records, and the way on: the main menu or quitting. The
## game goes on underneath, as it will online; only the controls stop.

@export var player: Player
@export var camera: FollowCamera
@export var start_menu: StartMenu
@export var character_slots: CharacterSlots
@export var tint: Color = Color(0.55, 0.02, 0.05, 0.55)
@export var heading_color: Color = Color(1.0, 0.36, 0.36)

## The character that is gone, or null if it could not be read.
var remains: CharacterSave

var _backdrop: Control = Control.new()
var _view: MenuView = MenuView.new()


func _ready() -> void:
	visible = false
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)
	_backdrop.draw.connect(_draw_backdrop)
	_backdrop.add_child(_view)
	_view.add_button("Main menu", to_main_menu)
	_view.add_button("Quit", _quit)
	_backdrop.resized.connect(_place)
	_place()


## Shows what was lost and takes the controls away.
func open(gone: CharacterSave) -> void:
	remains = gone
	visible = true
	_view.selected = 0
	ClassSelect.set_controls(player, camera, false)
	_backdrop.queue_redraw()


## Leaves for the title screen.
func to_main_menu() -> void:
	visible = false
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


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	_view.handle(event)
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
	_view.position = ((_backdrop.size - _view.size) * 0.5 + Vector2(0.0, 70.0)).floor()


func _draw_backdrop() -> void:
	_backdrop.draw_rect(Rect2(Vector2.ZERO, _backdrop.size), tint)
	var middle: float = _backdrop.size.x * 0.5
	var top: float = _backdrop.size.y * 0.5 - 90.0
	PixelFont.draw_centered(_backdrop, Vector2(middle, top), "Game over", heading_color, 16)
	var shown: PackedStringArray = lines()
	for i: int in shown.size():
		PixelFont.draw_centered(_backdrop, Vector2(middle, top + 22.0 + i * 12.0), shown[i], ItemCardView.TEXT if i == 0 else ItemCardView.LABEL)
