class_name MenuView
extends Control
## A list of menu entries in the game's font: buttons, sliders, switches, choices, key bindings and lines
## to type into.
## Works with the mouse, the keys and a gamepad (through the ui_ actions). Draws nothing else.

## A setting changed.
signal changed

enum Kind { BUTTON, SLIDER, TOGGLE, CHOICE, KEY, NOTE, TEXT }

const ROW: float = 15.0
const CONTROL_X: float = 150.0
const SLIDER_WIDTH: float = 80.0
const SLIDER_STEP: float = 0.1

## Heard when the choice moves or a value changes, and when something is chosen.
@export var move_sound: ChipSound = preload("res://resources/sounds/menu_move.tres")
@export var click_sound: ChipSound = preload("res://resources/sounds/menu_click.tres")


## One line.
class Entry extends RefCounted:
	var kind: Kind = Kind.BUTTON
	var label: String = ""
	## Buttons: called when chosen.
	var action: Callable
	## Sliders (0 to 1), switches (bool), choices (index) and text.
	var get_value: Callable
	var set_value: Callable
	var options: PackedStringArray = []
	## Key bindings.
	var input_action: StringName = &""
	## Letters a text may have.
	var max_length: int = 0


var entries: Array[Entry] = []
var selected: int = 0
## How far the list is scrolled down, when it is taller than this control.
var scroll: float = 0.0
## Set while a key binding waits for the next key, or a text is typed into.
var waiting: Entry

var _is_sliding: bool = false


func _ready() -> void:
	clip_contents = true


## Adds a button.
func add_button(label: String, action: Callable) -> void:
	var entry: Entry = _entry(Kind.BUTTON, label)
	entry.action = action


## Adds a slider for a value from 0 to 1.
func add_slider(label: String, get_value: Callable, set_value: Callable) -> void:
	var entry: Entry = _entry(Kind.SLIDER, label)
	entry.get_value = get_value
	entry.set_value = set_value


## Adds an on and off switch.
func add_toggle(label: String, get_value: Callable, set_value: Callable) -> void:
	var entry: Entry = _entry(Kind.TOGGLE, label)
	entry.get_value = get_value
	entry.set_value = set_value


## Adds a choice between options, by index.
func add_choice(label: String, options: PackedStringArray, get_value: Callable, set_value: Callable) -> void:
	var entry: Entry = _entry(Kind.CHOICE, label)
	entry.options = options
	entry.get_value = get_value
	entry.set_value = set_value


## Adds a key binding of an action.
func add_key(action: StringName) -> void:
	var entry: Entry = _entry(Kind.KEY, GameSettings.ACTION_NAMES.get(action, String(action)))
	entry.input_action = action


## Adds a line to type into, after choosing it: Enter or Escape ends it, and Ctrl+V pastes.
func add_text(label: String, max_length: int, get_value: Callable, set_value: Callable) -> void:
	var entry: Entry = _entry(Kind.TEXT, label)
	entry.max_length = max_length
	entry.get_value = get_value
	entry.set_value = set_value


## Adds a line of text that cannot be chosen.
func add_note(text: String) -> void:
	_entry(Kind.NOTE, text)


## Removes all entries.
func clear() -> void:
	entries.clear()
	selected = 0
	scroll = 0.0
	waiting = null
	queue_redraw()


## Height of all entries.
func content_height() -> float:
	return entries.size() * ROW


## Height of the entries that fit into a space; the rest is scrolled to.
func height_within(space: float) -> float:
	return minf(content_height(), floorf(space / ROW) * ROW)


## Scrolls back to where it was before the entries were made anew.
func scroll_to(amount: float) -> void:
	scroll = 0.0
	_scroll_by(amount)


## Reacts to a key or gamepad button. Returns true if it was used.
func handle(event: InputEvent) -> bool:
	if waiting != null:
		return _type(event) if waiting.kind == Kind.TEXT else _bind(event)
	if not event.is_pressed() or event.is_echo() or entries.is_empty():
		return false
	if event.is_action(&"ui_down"):
		_move(1)
	elif event.is_action(&"ui_up"):
		_move(-1)
	elif event.is_action(&"ui_left"):
		_change(entries[selected], -1)
	elif event.is_action(&"ui_right"):
		_change(entries[selected], 1)
	elif event.is_action(&"ui_accept"):
		_activate(entries[selected])
	else:
		return false
	queue_redraw()
	return true


## Chooses the entry at a point of this control, as a click does. For mouse and checks.
func click(point: Vector2) -> void:
	var index: int = index_at(point)
	if index < 0:
		return
	waiting = null
	selected = index
	var entry: Entry = entries[index]
	if entry.kind == Kind.SLIDER:
		_is_sliding = true
		_slide(entry, point.x)
	elif entry.kind == Kind.CHOICE:
		_change(entry, -1 if point.x < CONTROL_X + SLIDER_WIDTH * 0.5 else 1)
	else:
		_activate(entry)
	queue_redraw()


## Returns the entry at a point, or -1.
func index_at(point: Vector2) -> int:
	var index: int = floori((point.y + scroll) / ROW)
	if point.x < 0.0 or point.x > size.x or index < 0 or index >= entries.size() or entries[index].kind == Kind.NOTE:
		return -1
	return index


func _gui_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		var index: int = index_at(motion.position)
		if index >= 0 and waiting == null:
			if index != selected:
				move_sound.play_flat(self)
			selected = index
		if _is_sliding and selected < entries.size():
			_slide(entries[selected], motion.position.x)
		queue_redraw()
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null:
		if waiting != null and waiting.kind != Kind.TEXT and button.pressed:
			_bind(button)
		elif button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
			click(button.position)
		elif button.button_index == MOUSE_BUTTON_LEFT:
			_is_sliding = false
		elif button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_scroll_by(ROW * (-1.0 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0))
		accept_event()


func _entry(kind: Kind, label: String) -> Entry:
	var entry: Entry = Entry.new()
	entry.kind = kind
	entry.label = label
	entries.append(entry)
	queue_redraw()
	return entry


func _move(step: int) -> void:
	for i: int in entries.size():
		selected = posmod(selected + step, entries.size())
		if entries[selected].kind != Kind.NOTE:
			break
	move_sound.play_flat(self)
	# Keep the chosen one in view.
	_scroll_by(minf(selected * ROW - scroll, 0.0) + maxf((selected + 1) * ROW - scroll - size.y, 0.0))


func _scroll_by(amount: float) -> void:
	scroll = clampf(scroll + amount, 0.0, maxf(content_height() - size.y, 0.0))
	queue_redraw()


func _activate(entry: Entry) -> void:
	click_sound.play_flat(self)
	match entry.kind:
		Kind.BUTTON:
			entry.action.call()
		Kind.TOGGLE:
			entry.set_value.call(not entry.get_value.call())
			changed.emit()
		Kind.CHOICE:
			_change(entry, 1)
		Kind.KEY, Kind.TEXT:
			waiting = entry


func _change(entry: Entry, step: int) -> void:
	if entry.kind == Kind.SLIDER or entry.kind == Kind.CHOICE:
		move_sound.play_flat(self)
	match entry.kind:
		Kind.SLIDER:
			var value: float = entry.get_value.call()
			entry.set_value.call(clampf(snappedf(value + step * SLIDER_STEP, SLIDER_STEP), 0.0, 1.0))
			changed.emit()
		Kind.TOGGLE:
			_activate(entry)
		Kind.CHOICE:
			var index: int = entry.get_value.call()
			entry.set_value.call(posmod(index + step, entry.options.size()))
			changed.emit()


func _slide(entry: Entry, x: float) -> void:
	if entry.kind == Kind.SLIDER:
		entry.set_value.call(clampf((x - CONTROL_X) / SLIDER_WIDTH, 0.0, 1.0))
		changed.emit()


## A key for the text being typed. All keys are its own until it ends.
func _type(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed:
		return key != null
	var text: String = waiting.get_value.call()
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_TAB]:
		waiting = null
		queue_redraw()
		return true
	if key.keycode == KEY_BACKSPACE:
		text = text.left(-1)
	elif key.keycode == KEY_V and key.is_command_or_control_pressed():
		text += DisplayServer.clipboard_get().strip_edges()
	elif key.unicode >= 32:
		text += String.chr(key.unicode)
	var kept: String = PixelFont.readable(text, waiting.max_length)
	if kept != waiting.get_value.call():
		waiting.set_value.call(kept)
		changed.emit()
	queue_redraw()
	return true


## Takes the next key or mouse button for the waiting binding. Escape cancels.
func _bind(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if not event.is_pressed() or event.is_echo() or (key == null and mouse == null):
		return false
	if key != null and key.physical_keycode != KEY_ESCAPE:
		var bound: InputEventKey = InputEventKey.new()
		bound.physical_keycode = key.physical_keycode
		GameSettings.rebind(waiting.input_action, bound)
		changed.emit()
	elif mouse != null:
		var bound_button: InputEventMouseButton = InputEventMouseButton.new()
		bound_button.button_index = mouse.button_index
		GameSettings.rebind(waiting.input_action, bound_button)
		changed.emit()
	waiting = null
	queue_redraw()
	return true


func _draw() -> void:
	for i: int in entries.size():
		var entry: Entry = entries[i]
		var top: float = i * ROW - scroll
		if top < -ROW or top > size.y:
			continue
		var is_lit: bool = i == selected and entry.kind != Kind.NOTE
		if is_lit:
			draw_rect(Rect2(0.0, top, size.x, ROW - 1.0), Color(0.36, 0.40, 0.66, 0.6))
		var baseline: float = top + 10.0
		var color: Color = ItemCardView.FAINT if entry.kind == Kind.NOTE else (ItemCardView.TEXT if is_lit else ItemCardView.LABEL)
		if entry.kind == Kind.BUTTON:
			PixelFont.draw_centered(self, Vector2(size.x * 0.5, baseline), entry.label, color)
			continue
		PixelFont.draw(self, Vector2(6.0, baseline), entry.label, color)
		_draw_control(entry, top)


func _draw_control(entry: Entry, top: float) -> void:
	var baseline: float = top + 10.0
	match entry.kind:
		Kind.SLIDER:
			var value: float = entry.get_value.call()
			var bar: Rect2 = Rect2(CONTROL_X, top + 6.0, SLIDER_WIDTH, 3.0)
			draw_rect(bar, ItemTile.CELL_COLOR)
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * value, bar.size.y)), StatIcon.ATTRIBUTE)
			draw_rect(Rect2(bar.position + Vector2(bar.size.x * value - 1.0, -2.0), Vector2(3.0, 7.0)), ItemCardView.TEXT)
			PixelFont.draw_right(self, Vector2(size.x - 4.0, baseline), "%d%%" % roundi(value * 100.0), ItemCardView.TEXT)
		Kind.TOGGLE:
			var on: bool = entry.get_value.call()
			PixelFont.draw(self, Vector2(CONTROL_X, baseline), "On" if on else "Off", ItemCardView.BETTER if on else ItemCardView.FAINT)
		Kind.CHOICE:
			var index: int = entry.get_value.call()
			PixelFont.draw_centered(self, Vector2(CONTROL_X + SLIDER_WIDTH * 0.5, baseline), "<  %s  >" % entry.options[index], ItemCardView.TEXT)
		Kind.TEXT:
			var text: String = entry.get_value.call()
			PixelFont.draw(self, Vector2(CONTROL_X, baseline), text + ("_" if entry == waiting else ""), ItemCardView.HEADING if entry == waiting else ItemCardView.TEXT)
		Kind.KEY:
			if entry == waiting:
				PixelFont.draw(self, Vector2(CONTROL_X, baseline), "Press a key", ItemCardView.HEADING)
			else:
				_draw_binding(entry.input_action, Vector2(CONTROL_X, top + 7.0))


## The key cap, or the mouse with its button.
func _draw_binding(action: StringName, left_middle: Vector2) -> void:
	var event: InputEvent = GameSettings.binding_of(action)
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse != null and mouse.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var token: StringName = InputActions.ATTACK if mouse.button_index == MOUSE_BUTTON_LEFT else InputActions.ATTACK_ALT
		CommandArrows.draw_token(self, token, left_middle + Vector2(5.0, 0.0), 10.0, ItemCardView.ARROWS)
	elif mouse != null:
		PixelFont.draw(self, left_middle + Vector2(0.0, 3.0), "Mouse %d" % mouse.button_index, ItemCardView.ARROWS)
	elif event != null:
		CommandArrows.draw_key(self, action, left_middle, ItemCardView.ARROWS)
	else:
		PixelFont.draw(self, left_middle + Vector2(0.0, 3.0), "-", ItemCardView.FAINT)
