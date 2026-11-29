class_name StartMenu
extends CanvasLayer
## Title screen: play, the graveyard, settings, quit. Loads the settings when the game starts. Comes
## back from the escape menu as the main menu. Play leads to the character slots. The graveyard lists
## the last characters that were gone for good, with their level or renown.

@export var player: Player
@export var camera: FollowCamera
@export var character_slots: CharacterSlots
## Off in tests, which start from the defaults.
@export var loads_settings: bool = true
@export var shade: Color = Color(0.06, 0.05, 0.12, 0.9)

var _backdrop: Control = Control.new()
var _view: MenuView = MenuView.new()
var _settings: SettingsPanel = SettingsPanel.new()
## The graveyard is shown instead of the title's buttons.
var _in_graveyard: bool = false


func _ready() -> void:
	ChipSound.render_all()
	for control: Control in [_backdrop, _settings]:
		control.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(control)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.draw.connect(_draw_backdrop)
	_backdrop.add_child(_view)
	_show_title()
	_settings.visible = false
	_settings.closed.connect(_close_settings)
	_backdrop.resized.connect(_place)
	_place()
	if loads_settings:
		GameSettings.load_and_apply(get_tree())
	if player != null:
		open()


## Shows the title screen and takes the controls away.
func open() -> void:
	visible = true
	_show_title()
	_close_settings()
	ClassSelect.set_controls(player, camera, false)


## Leaves the title screen for the character slots.
func play() -> void:
	visible = false
	if character_slots != null:
		character_slots.open()
	else:
		ClassSelect.set_controls(player, camera, true)


## Lists the graveyard: each character that is gone, newest first, by class and level or renown.
func open_graveyard() -> void:
	_in_graveyard = true
	_view.clear()
	var dead: Array[CharacterSave] = character_slots.graveyard() if character_slots != null else ([] as Array[CharacterSave])
	if dead.is_empty():
		_view.add_note("Nobody has perished yet")
	for save: CharacterSave in dead:
		_view.add_note("%s, %s" % [save.character_class.display_name, save.standing()])
	_view.add_button("Back", _show_title)
	_view.selected = _view.entries.size() - 1
	_place()


func _show_title() -> void:
	_in_graveyard = false
	_view.clear()
	_view.add_button("Play", play)
	_view.add_button("Graveyard", open_graveyard)
	_view.add_button("Settings", _open_settings)
	_view.add_button("Quit", _quit)
	_place()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _settings.visible:
		_settings.handle(event)
	elif _in_graveyard and event.is_action_pressed(&"ui_cancel"):
		_show_title()
	else:
		_view.handle(event)
	# Nothing below this screen reacts to buttons.
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()


## Saves the character being played first.
func _quit() -> void:
	if character_slots != null:
		character_slots.quit()
	else:
		get_tree().quit()


func _open_settings() -> void:
	_settings.visible = true
	_view.visible = false
	_backdrop.queue_redraw()
	_settings.show_tab(SettingsPanel.Tab.CONTROLS)


func _close_settings() -> void:
	_settings.visible = false
	_view.visible = true
	_backdrop.queue_redraw()


func _place() -> void:
	_view.size = Vector2(180.0 if _in_graveyard else 120.0, _view.content_height())
	_view.position = ((_backdrop.size - _view.size) * 0.5 + Vector2(0.0, 30.0)).floor()
	_backdrop.queue_redraw()


func _draw_backdrop() -> void:
	_backdrop.draw_rect(Rect2(Vector2.ZERO, _backdrop.size), shade)
	if not _settings.visible:
		var heading: Vector2 = Vector2(_backdrop.size.x * 0.5, _view.position.y - 16.0 if _in_graveyard else _backdrop.size.y * 0.5 - 40.0)
		PixelFont.draw_centered(_backdrop, heading, "Graveyard" if _in_graveyard else "Glably", ItemCardView.HEADING, 16)
