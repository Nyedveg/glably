class_name StartMenu
extends CanvasLayer
## Title screen: play, join a friend's game, the graveyard, settings, quit. Loads the settings when the game starts. Comes
## back from the escape menu as the main menu. Behind it slimes surf in a world of their own ([TitleWorld]), under the
## logo ([TitleLogo]); while it shows, the map's own picture is not drawn. Play leads to the character slots. The graveyard lists
## the last characters that were gone for good, with their level or renown. Join lists the games on the same
## network and those of friends on Steam, and takes an address; with no character played yet it asks for one first.

@export var player: Player
@export var camera: FollowCamera
@export var character_slots: CharacterSlots
## Off in tests, which start from the defaults.
@export var loads_settings: bool = true
@export var shade: Color = Color(0.06, 0.05, 0.12, 0.9)
## Room round the buttons on their panel.
@export var panel_margin: Vector2 = Vector2(12.0, 10.0)

const TITLE_WORLD: PackedScene = preload("res://scenes/ui/title_world.tscn")

var _world: SubViewportContainer = SubViewportContainer.new()
var _logo: TitleLogo = TitleLogo.new()
var _backdrop: Control = Control.new()
var _view: MenuView = MenuView.new()
var _settings: SettingsPanel = SettingsPanel.new()
## The graveyard is shown instead of the title's buttons.
var _in_graveyard: bool = false
## Looks for games while the page to join one is shown.
var _finder: LanFinder
## The address typed, and what is wrong with it.
var _address: String = ""
var _trouble: String = ""
## Where to go once a character is played.
var _bound_for: String = ""


func _ready() -> void:
	add_to_group(&"start_menus")
	ChipSound.render_all()
	var viewport: SubViewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.add_child(TITLE_WORLD.instantiate())
	_world.add_child(viewport)
	_world.stretch = true
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for control: Control in [_world, _backdrop, _settings]:
		control.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(control)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.draw.connect(_draw_backdrop)
	_backdrop.add_child(_view)
	_backdrop.add_child(_logo)
	visibility_changed.connect(_on_visibility_changed)
	_on_visibility_changed()
	_show_title()
	_settings.visible = false
	_settings.closed.connect(_close_settings)
	if character_slots != null:
		character_slots.playing.connect(_on_playing)
	_backdrop.resized.connect(_place)
	_place()
	if loads_settings and GameSettings.is_loaded:
		GameSettings.apply(get_tree())
	elif loads_settings:
		GameSettings.load_and_apply(get_tree())
	if player != null:
		open()


## Shows the title screen and takes the controls away.
func open() -> void:
	visible = true
	_bound_for = ""
	_show_title()
	_close_settings()
	ClassSelect.set_controls(player, camera, false)


## Leaves the title screen for the character slots.
func play() -> void:
	_stop_looking()
	visible = false
	if character_slots != null:
		character_slots.open()
	else:
		ClassSelect.set_controls(player, camera, true)


## The games on this network, those of friends on Steam if it runs, and a line for an address.
func open_join() -> void:
	_stop_looking()
	_finder = LanFinder.new()
	_finder.heard.connect(_on_heard)
	add_child(_finder)
	var steam: SteamLink = SteamLink.start(get_tree())
	if steam != null:
		steam.is_looking = true
		if not steam.changed.is_connected(_on_heard):
			steam.changed.connect(_on_heard)
	_trouble = ""
	_show_join()


## Goes to a friend's game: at once with the character being played, else once one is chosen.
func join(address: String) -> void:
	if character_slots == null or character_slots.active < 0:
		_bound_for = address
		play()
		return
	_trouble = "Not while down" if player.is_downed() else NetSession.join(player.get_parent() as GameShell, address)
	if _trouble.is_empty():
		_stop_looking()
		visible = false
		ClassSelect.set_controls(player, camera, true)
	else:
		_show_join()


## An invitation accepted in Steam's own window, at any time.
func accept(address: String) -> void:
	if player == null:
		return
	if NetSession.current != null or Travel.is_going() or player.is_downed() or player.is_gone:
		say("Not now: Main menu, Join")
	elif visible:
		join(address)
	elif character_slots == null or character_slots.active < 0:
		# Being chosen right now.
		_bound_for = address
	else:
		say(NetSession.join(player.get_parent() as GameShell, address))


## A short notice for whoever plays here.
func say(text: String) -> void:
	if player != null:
		(player.get_parent() as GameShell).tell(text)


func _on_playing() -> void:
	if not _bound_for.is_empty():
		var address: String = _bound_for
		_bound_for = ""
		(player.get_parent() as GameShell).tell(NetSession.join(player.get_parent() as GameShell, address))


func _on_heard() -> void:
	# Never while typing: the line would be gone.
	if _finder != null and _view.waiting == null and not _settings.visible:
		_show_join()


func _show_join() -> void:
	var chosen: int = _view.selected
	var scrolled: float = _view.scroll
	_view.clear()
	_view.add_text("Address", 40, func() -> String: return _address, func(value: String) -> void: _address = value)
	_view.add_button("Join this address", func() -> void: join(_address))
	if _finder.games.is_empty():
		_view.add_note("Looking for games on this network")
	for game: LanFinder.Game in _finder.games.values():
		_view.add_button("%s's game, %d of %d" % [game.host, game.players, NetSession.MAX_PLAYERS], join.bind("%s:%d" % [game.address, game.port]))
	if SteamLink.current != null:
		if SteamLink.current.games.is_empty():
			_view.add_note("Looking for friends on Steam")
		for game: LanFinder.Game in SteamLink.current.games.values():
			_view.add_button("%s's game on Steam, %d of %d" % [game.host, game.players, NetSession.MAX_PLAYERS], join.bind(game.address))
	if not _trouble.is_empty():
		_view.add_note(_trouble)
	_view.add_button("Back", _show_title)
	_view.selected = clampi(chosen, 0, _view.entries.size() - 1)
	_place()
	_view.scroll_to(scrolled)


func _stop_looking() -> void:
	if _finder != null:
		_finder.queue_free()
		_finder = null
		if SteamLink.current != null:
			SteamLink.current.is_looking = false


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
	_stop_looking()
	_in_graveyard = false
	_view.clear()
	_view.add_button("Play", play)
	_view.add_button("Join", open_join)
	_view.add_button("Graveyard", open_graveyard)
	_view.add_button("Settings", _open_settings)
	_view.add_button("Quit", _quit)
	_place()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _settings.visible:
		_settings.handle(event)
	elif _view.waiting == null and (_in_graveyard or _finder != null) and event.is_action_pressed(&"ui_cancel"):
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


## The title's world runs only while it is seen, and the map behind is not drawn meanwhile.
func _on_visibility_changed() -> void:
	_world.process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED
	get_viewport().disable_3d = visible


func _open_settings() -> void:
	_settings.visible = true
	_view.visible = false
	_logo.visible = false
	_backdrop.queue_redraw()
	_settings.show_tab(SettingsPanel.Tab.CONTROLS)


func _close_settings() -> void:
	_settings.visible = false
	_view.visible = true
	_place()


func _place() -> void:
	_view.size = Vector2(280.0 if _finder != null else (180.0 if _in_graveyard else 120.0), _view.height_within(_backdrop.size.y - 100.0))
	_view.position = ((_backdrop.size - _view.size) * 0.5 + Vector2(0.0, 30.0)).floor()
	_logo.visible = _is_title_page() and not _settings.visible
	_logo.position = Vector2((_backdrop.size.x - _logo.size.x) * 0.5, _view.position.y - _logo.size.y - 24.0).floor()
	_backdrop.queue_redraw()


func _is_title_page() -> bool:
	return not _in_graveyard and _finder == null


func _draw_backdrop() -> void:
	if _settings.visible:
		_backdrop.draw_rect(Rect2(Vector2.ZERO, _backdrop.size), shade)
		return
	var top: float = _view.position.y if _is_title_page() else _view.position.y - 24.0
	_backdrop.draw_rect(Rect2(Vector2(_view.position.x, top) - panel_margin, Vector2(_view.size.x, _view.position.y + _view.size.y - top) + panel_margin * 2.0), shade)
	if not _is_title_page():
		var heading: Vector2 = Vector2(_backdrop.size.x * 0.5, _view.position.y - 16.0)
		PixelFont.draw_centered(_backdrop, heading, "Graveyard" if _in_graveyard else "Join friends", ItemCardView.HEADING, 16)
