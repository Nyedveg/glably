class_name EscapeMenu
extends CanvasLayer
## Opens on Escape (or Start on a gamepad): resume, records, settings, friends, main menu, quit. The game
## goes on underneath, since others may be playing; only this player's controls stop. Under the buttons
## it says who is here and, for the host, which addresses friends use. A game on Steam has a page to invite
## friends from there.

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
## The friends on Steam are shown instead of the menu's buttons.
var _is_inviting: bool = false


func _ready() -> void:
	visible = false
	for control: Control in [_backdrop, _settings, _statistics]:
		control.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(control)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.draw.connect(_draw_backdrop)
	_backdrop.add_child(_view)
	_show_entries()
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
	_show_entries()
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
		if _is_inviting:
			_show_entries()
		else:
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


func _show_entries() -> void:
	var session: NetSession = NetSession.current
	_is_inviting = false
	_view.clear()
	_view.add_button("Resume", close)
	_view.add_button("Records", _open_statistics)
	_view.add_button("Settings", _open_settings)
	if session == null:
		_view.add_button("Open to friends", _open_game)
		if SteamLink.is_there():
			_view.add_button("Open on Steam", _open_on_steam)
	else:
		if session.lobby != 0 and SteamLink.current != null:
			_view.add_button("Invite", _show_friends)
		_view.add_button("Close to friends" if session.is_hosting else "Leave friends", _close_game)
		if not session.changed.is_connected(_on_session_changed):
			session.changed.connect(_on_session_changed)
	_view.add_button("Main menu", _to_main_menu)
	_view.add_button("Quit", _quit)
	for line: String in _about(session):
		_view.add_note(line)
	_place()


## The friends online on Steam. Choosing one asks them to come.
func _show_friends() -> void:
	var steam: SteamLink = SteamLink.current
	_is_inviting = true
	_view.clear()
	var online: Dictionary[int, String] = steam.friends_online()
	if online.is_empty():
		_view.add_note("No friends online")
	for id: int in online:
		_view.add_button(("%s: invited" if steam.asked.has(id) else "%s") % online[id], steam.invite.bind(id))
	_view.add_button("Back", _show_entries)
	_place()


## Who is here, and how friends come in.
static func _about(session: NetSession) -> Array[String]:
	var lines: Array[String] = []
	if session == null:
		return lines
	for guest: NetSession.Guest in session.guests.values():
		lines.append("Here: %s" % guest.username)
	if session.is_hosting and session.lobby != 0:
		lines.append("On Steam: friends find it under Join")
	elif session.is_hosting:
		for address: String in LanFinder.home_addresses():
			lines.append("At home: %s" % address)
		if session.router != null:
			lines.append(_about_router(session.router))
	return lines


static func _about_router(router: RouterPort) -> String:
	if not router.is_done:
		return "Internet: asking the router"
	return "Internet: %s" % router.address if not router.address.is_empty() else "Internet: open UDP port %d yourself" % router.port


func _on_session_changed() -> void:
	if visible:
		var chosen: int = _view.selected
		var scrolled: float = _view.scroll
		if _is_inviting and NetSession.current != null and SteamLink.current != null:
			_show_friends()
		else:
			_show_entries()
		_view.selected = clampi(chosen, 0, _view.entries.size() - 1)
		_view.scroll_to(scrolled)


func _open_game() -> void:
	var trouble: String = NetSession.open(player.get_parent() as GameShell)
	_show_entries()
	if not trouble.is_empty():
		_view.add_note(trouble)
		_place()


## Steam takes a moment; what comes of it is said in the game and shown here.
func _open_on_steam() -> void:
	var steam: SteamLink = SteamLink.start(get_tree())
	var answer: String = steam.open(player.get_parent() as GameShell) if steam != null else "Steam does not let this game in"
	if steam != null and not steam.changed.is_connected(_on_session_changed):
		steam.changed.connect(_on_session_changed)
	_show_entries()
	_view.add_note(answer if not answer.is_empty() else "Opening the game on Steam")
	_place()


func _close_game() -> void:
	if NetSession.current != null:
		NetSession.current.leave("You play alone again")
	close()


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
	var has_notes: bool = _view.entries.any(func(entry: MenuView.Entry) -> bool: return entry.kind == MenuView.Kind.NOTE)
	_view.size = Vector2(210.0 if has_notes else 120.0, _view.height_within(_backdrop.size.y - 40.0))
	_view.position = ((_backdrop.size - _view.size) * 0.5).floor()


func _draw_backdrop() -> void:
	_backdrop.draw_rect(Rect2(Vector2.ZERO, _backdrop.size), shade)
