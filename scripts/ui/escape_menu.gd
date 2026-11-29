class_name EscapeMenu
extends CanvasLayer
## Opens on Escape (or Start on a gamepad): resume, statistics, settings, main menu, quit. The game
## goes on underneath, since others may be playing; only this player's controls stop.

@export var player: Player
@export var camera: FollowCamera
@export var start_menu: StartMenu
@export var class_select: ClassSelect
@export var character_slots: CharacterSlots
@export var inventory_screen: InventoryScreen
@export var game_over: GameOverScreen
@export var shade: Color = Color(0.06, 0.05, 0.12, 0.7)

var _backdrop: Control = Control.new()
var _view: MenuView = MenuView.new()
var _settings: SettingsPanel = SettingsPanel.new()
var _statistics: StatisticsPanel = StatisticsPanel.new()


func _ready() -> void:
	visible = false
	for control: Control in [_backdrop, _settings, _statistics]:
		control.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(control)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.draw.connect(_draw_backdrop)
	_backdrop.add_child(_view)
	_view.add_button("Resume", close)
	_view.add_button("Statistics", _open_statistics)
	_view.add_button("Settings", _open_settings)
	_view.add_button("Main menu", _to_main_menu)
	_view.add_button("Quit", _quit)
	_settings.visible = false
	_settings.closed.connect(_close_settings)
	_statistics.visible = false
	_statistics.player = player
	_statistics.closed.connect(_close_settings)
	_backdrop.resized.connect(_place)
	_place()


## Opens the menu, unless another screen is up.
func open() -> void:
	if visible or _is_blocked():
		return
	visible = true
	_view.selected = 0
	_close_settings()
	ClassSelect.set_controls(player, camera, false)


func close() -> void:
	if not visible:
		return
	visible = false
	ClassSelect.set_controls(player, camera, true)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		if event.is_action_pressed(&"menu") and not _is_blocked():
			open()
			get_viewport().set_input_as_handled()
		return
	if _settings.visible:
		_settings.handle(event)
	elif _statistics.visible:
		_statistics.handle(event)
	elif event.is_action_pressed(&"menu") or event.is_action_pressed(&"ui_cancel"):
		close()
	else:
		_view.handle(event)
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()


## The title screen, the slots, the class selection, the game over screen and an open inventory take
## Escape themselves.
func _is_blocked() -> bool:
	return ((start_menu != null and start_menu.visible) or (class_select != null and class_select.visible)
		or (character_slots != null and character_slots.visible) or (game_over != null and game_over.visible)
		or (inventory_screen != null and inventory_screen.is_open))


func _to_main_menu() -> void:
	visible = false
	if character_slots != null:
		character_slots.save_current()
	start_menu.open()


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


func _open_statistics() -> void:
	_statistics.visible = true
	_view.visible = false
	_backdrop.queue_redraw()


## Back to the list, from the settings or the statistics.
func _close_settings() -> void:
	_settings.visible = false
	_statistics.visible = false
	_view.visible = true
	_backdrop.queue_redraw()


func _place() -> void:
	_view.size = Vector2(120.0, _view.content_height())
	_view.position = ((_backdrop.size - _view.size) * 0.5).floor()


func _draw_backdrop() -> void:
	_backdrop.draw_rect(Rect2(Vector2.ZERO, _backdrop.size), shade)
