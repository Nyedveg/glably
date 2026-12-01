class_name ClassSelect
extends CanvasLayer
## The class of a new character and then its special, opened from an empty character slot. F5 opens
## it for testing: the character being played becomes a new one of the chosen class. Escape goes back
## from the specials to the classes, and from the classes out.

## A class was chosen and asked for.
signal picked(id: StringName)
## Left without choosing.
signal cancelled

@export var player: Player
@export var camera: FollowCamera

@onready var _cards: ClassCards = $Cards


func _ready() -> void:
	_cards.chosen.connect(_on_chosen)
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_class_select") and not visible:
		open()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed(&"ui_cancel") and _cards.back():
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed(&"ui_cancel"):
		visible = false
		set_controls(player, camera, true)
		cancelled.emit()
		get_viewport().set_input_as_handled()
	elif visible and (event is InputEventKey or event is InputEventJoypadButton):
		# Nothing below this screen reacts to buttons.
		_cards.handle_button(event)
		get_viewport().set_input_as_handled()


## Shows the screen and takes the controls away.
func open() -> void:
	_cards.show_classes()
	visible = true
	set_controls(player, camera, false)


func _on_chosen(id: StringName, special: StringName) -> void:
	if not visible or not player.queue_class(id, special):
		return
	visible = false
	set_controls(player, camera, true)
	picked.emit(id)


## Gives a player its controls back, or takes them away for a screen. Also frees or grabs the mouse.
static func set_controls(who: Player, view: FollowCamera, enabled: bool) -> void:
	if who == null:
		return
	var source: LocalInputSource = who.input_source as LocalInputSource
	if source != null:
		source.input_enabled = enabled
		source.actions_enabled = enabled
	if view != null:
		view.look_enabled = enabled
		view.grab_mouse(enabled)
