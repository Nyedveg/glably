class_name SettingsPanel
extends Control
## Settings in three tabs: controls, audio, graphics. Every change is applied and saved at once.

## The player wants to leave the settings.
signal closed

enum Tab { CONTROLS, AUDIO, GRAPHICS }

const PANEL_SIZE: Vector2 = Vector2(300.0, 290.0)
const TAB_NAMES: Dictionary[Tab, String] = {Tab.CONTROLS: "Controls", Tab.AUDIO: "Audio", Tab.GRAPHICS: "Graphics"}
const TAB_TOP: float = 24.0
const LIST_TOP: float = 46.0

var tab: Tab = Tab.CONTROLS
## Where to save; tests use another file.
var path: String = GameSettings.PATH

var _view: MenuView = MenuView.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_view)
	_view.changed.connect(_on_changed)
	resized.connect(_place)
	_place()
	show_tab(Tab.CONTROLS)


## Shows a tab and builds its entries.
func show_tab(new_tab: Tab) -> void:
	tab = new_tab
	_view.clear()
	match tab:
		Tab.CONTROLS:
			_view.add_slider("Mouse sensitivity", func() -> float: return (GameSettings.mouse_factor - 0.25) / 1.75,
				func(value: float) -> void: GameSettings.mouse_factor = 0.25 + value * 1.75)
			_view.add_text("Your name for friends", NetSession.MAX_NAME, func() -> String: return GameSettings.player_name,
				func(value: String) -> void: GameSettings.player_name = value)
			for action: StringName in GameSettings.REBINDABLE:
				_view.add_key(action)
			_view.add_button("Reset keys", _reset_keys)
		Tab.AUDIO:
			_view.add_slider("Master", func() -> float: return GameSettings.master_volume, func(value: float) -> void: GameSettings.master_volume = value)
			_view.add_slider("Music", func() -> float: return GameSettings.music_volume, func(value: float) -> void: GameSettings.music_volume = value)
			_view.add_slider("Effects", func() -> float: return GameSettings.effects_volume, func(value: float) -> void: GameSettings.effects_volume = value)
			_view.add_note("The game has no music yet.")
		Tab.GRAPHICS:
			_view.add_choice("Window", ["Windowed", "Fullscreen"], func() -> int: return 1 if GameSettings.fullscreen else 0,
				func(value: int) -> void: GameSettings.fullscreen = value == 1)
			_view.add_toggle("V-sync", func() -> bool: return GameSettings.vsync, func(value: bool) -> void: GameSettings.vsync = value)
			_view.add_choice("Frame limit", ["30", "60", "120", "None"], func() -> int: return GameSettings.frame_cap,
				func(value: int) -> void: GameSettings.frame_cap = value)
			_view.add_toggle("PS1 dither", func() -> bool: return GameSettings.dither, func(value: bool) -> void: GameSettings.dither = value)
			_view.add_toggle("Vertex wobble", func() -> bool: return GameSettings.wobble, func(value: bool) -> void: GameSettings.wobble = value)
			_view.add_choice("Shadows", ["Low", "Medium", "High", "Highest"], func() -> int: return GameSettings.shadows,
				func(value: int) -> void: GameSettings.shadows = value)
	_view.add_button("Back", closed.emit)
	_place()
	queue_redraw()


## Reacts to a key or gamepad button. Returns true if it was used.
func handle(event: InputEvent) -> bool:
	if _view.waiting == null and event.is_pressed() and not event.is_echo():
		if event.is_action(&"ui_cancel"):
			closed.emit()
			return true
		if event.is_action(&"ui_focus_next"):
			show_tab(((tab + 1) % Tab.size()) as Tab)
			return true
	return _view.handle(event)


## Area of a tab, relative to the panel.
func tab_rect(which: Tab) -> Rect2:
	var width: float = (PANEL_SIZE.x - 20.0) / Tab.size()
	return Rect2(10.0 + which * width, TAB_TOP, width - 4.0, 16.0)


## The list, for checks.
func view() -> MenuView:
	return _view


func _place() -> void:
	var corner: Vector2 = ((size - PANEL_SIZE) * 0.5).floor()
	_view.position = corner + Vector2(10.0, LIST_TOP)
	_view.size = Vector2(PANEL_SIZE.x - 20.0, minf(_view.content_height(), PANEL_SIZE.y - LIST_TOP - 8.0))


func _gui_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		var corner: Vector2 = ((size - PANEL_SIZE) * 0.5).floor()
		for which: Tab in TAB_NAMES:
			if tab_rect(which).has_point(button.position - corner):
				show_tab(which)
				accept_event()


func _on_changed() -> void:
	GameSettings.apply(get_tree())
	GameSettings.save(path)
	queue_redraw()


func _reset_keys() -> void:
	GameSettings.reset_bindings()
	_on_changed()
	show_tab(Tab.CONTROLS)


func _draw() -> void:
	var corner: Vector2 = ((size - PANEL_SIZE) * 0.5).floor()
	ItemCardView.box(self, Rect2(corner, PANEL_SIZE), ItemCardView.BACK, ItemCardView.LINE_COLOR, 4)
	PixelFont.draw(self, corner + Vector2(10.0, 15.0), "Settings", ItemCardView.HEADING)
	for which: Tab in TAB_NAMES:
		var rect: Rect2 = tab_rect(which)
		rect.position += corner
		draw_rect(rect, Color(0.36, 0.40, 0.66) if which == tab else Color(0.22, 0.20, 0.36))
		PixelFont.draw_centered(self, rect.position + Vector2(rect.size.x * 0.5, 11.0), TAB_NAMES[which], ItemCardView.TEXT if which == tab else ItemCardView.FAINT)
