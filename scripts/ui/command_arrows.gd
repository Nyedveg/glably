class_name CommandArrows
extends RefCounted
## Draws button sequences: arrows for movement keys, chevrons for jump and crouch, a mouse with
## its button for attacks, key caps for the rest. Used wherever a command is shown, so it always looks
## like what you enter.

## Actions drawn as a key cap with the letter they are bound to.
const KEYS: Array[StringName] = [InputActions.INTERACT, InputActions.TRADE, InputActions.EQUIP]
const KEY_HEIGHT: float = 11.0
const KEY_TEXT: Color = Color(0.10, 0.09, 0.18)


## Draws a sequence, starting at its left middle. Returns the width used.
static func draw(canvas: CanvasItem, actions: Array[StringName], left_middle: Vector2, size: float, gap: float, color: Color) -> float:
	for i: int in actions.size():
		draw_token(canvas, actions[i], left_middle + Vector2(size * 0.5 + i * (size + gap), 0.0), size, color)
	return width_of(actions.size(), size, gap)


## Draws a key cap with the letter an action is bound to, starting at its left middle. Returns the
## width used.
static func draw_key(canvas: CanvasItem, action: StringName, left_middle: Vector2, color: Color) -> float:
	var letter: String = key_name(action)
	var width: float = key_width(action)
	var cap: Rect2 = Rect2((left_middle - Vector2(0.0, KEY_HEIGHT * 0.5)).floor(), Vector2(width, KEY_HEIGHT))
	canvas.draw_rect(cap, color.darkened(0.45))
	canvas.draw_rect(Rect2(cap.position, cap.size - Vector2(0.0, 2.0)), color)
	PixelFont.draw(canvas, cap.position + Vector2(3.0, 8.0), letter, KEY_TEXT)
	return width


## Width of a key cap.
static func key_width(action: StringName) -> float:
	return PixelFont.width_of(key_name(action)) + 5.0


## Returns the key an action is bound to, e.g. "E". Follows the input map.
static func key_name(action: StringName) -> String:
	if InputMap.has_action(action):
		for event: InputEvent in InputMap.action_get_events(action):
			var key: InputEventKey = event as InputEventKey
			if key != null:
				return OS.get_keycode_string(key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode)
	return "?"


## Draws a command that may mix keys and buttons, like Shift and a click: key caps for keys (those
## of [constant KEYS] and casting), the usual pictures for the rest. Returns the width used.
static func draw_command(canvas: CanvasItem, actions: Array[StringName], left_middle: Vector2, size: float, gap: float, color: Color) -> float:
	var left: float = left_middle.x
	for action: StringName in actions:
		if is_key(action):
			left += draw_key(canvas, action, Vector2(left, left_middle.y), color) + gap
		else:
			draw_token(canvas, action, Vector2(left + size * 0.5, left_middle.y), size, color)
			left += size + gap
	return maxf(left - left_middle.x - gap, 0.0)


## Width of a command drawn by [method draw_command].
static func command_width(actions: Array[StringName], size: float, gap: float) -> float:
	var width: float = 0.0
	for action: StringName in actions:
		width += (key_width(action) if is_key(action) else size) + gap
	return maxf(width - gap, 0.0)


## Returns true for actions drawn as a key cap with their key.
static func is_key(action: StringName) -> bool:
	return action in KEYS or action == InputActions.CAST


## Width of a sequence with this many entries.
static func width_of(count: int, size: float, gap: float) -> float:
	return count * size + maxi(count - 1, 0) * gap


## Draws one entry around its centre.
static func draw_token(canvas: CanvasItem, action: StringName, center: Vector2, size: float, color: Color) -> void:
	var radius: float = size * 0.45
	match action:
		InputActions.JUMP:
			_draw_chevron(canvas, center, Vector2.UP * radius, color)
		InputActions.CROUCH:
			_draw_chevron(canvas, center, Vector2.DOWN * radius, color)
		InputActions.ATTACK:
			_draw_mouse(canvas, center, radius, 0.0, color)
		InputActions.ATTACK_ALT:
			_draw_mouse(canvas, center, radius, 1.0, color)
		_:
			_draw_arrow(canvas, action, center, radius, color)


static func _draw_arrow(canvas: CanvasItem, action: StringName, center: Vector2, radius: float, color: Color) -> void:
	if action not in InputActions.DIRECTION_OF:
		canvas.draw_circle(center, radius * 0.6, color)
		return
	var tip: Vector2 = InputActions.DIRECTION_OF[action] * radius
	var side: Vector2 = tip.orthogonal()
	canvas.draw_colored_polygon(PackedVector2Array([center + tip, center - tip * 0.6 + side, center - tip * 0.6 - side]), color)


## Two open corners above each other.
static func _draw_chevron(canvas: CanvasItem, center: Vector2, tip: Vector2, color: Color) -> void:
	var side: Vector2 = tip.orthogonal() * 0.8
	for shift: float in [0.0, 0.9]:
		var top: Vector2 = center + tip * (0.9 - shift)
		canvas.draw_polyline(PackedVector2Array([top - tip * 0.8 + side, top, top - tip * 0.8 - side]), color, 1.5)


## A mouse seen from above. [param column] is 0 for the left button and 1 for the right one.
static func _draw_mouse(canvas: CanvasItem, center: Vector2, radius: float, column: float, color: Color) -> void:
	var body: Rect2 = Rect2(center - Vector2(radius * 0.75, radius), Vector2(radius * 1.5, radius * 2.0))
	canvas.draw_rect(body, color, false, 1.0)
	canvas.draw_rect(Rect2(body.position + Vector2(body.size.x * 0.5 * column, 0.0), body.size * 0.5), color)
