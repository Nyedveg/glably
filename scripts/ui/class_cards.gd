class_name ClassCards
extends Control
## The cards of the class selection. Click one, or use left, right and Enter, the number keys, or
## a gamepad.

signal chosen(id: StringName)

const CARD_SIZE: Vector2 = Vector2(121.0, 278.0)
const GAP: float = 5.0
const PREVIEW_HEIGHT: float = 104.0
const TITLE_BASELINE: float = 42.0
## Bars of the attributes, relative to the card.
const BAR_RECT: Rect2 = Rect2(60.0, 152.0, 52.0, 5.0)
const BAR_STEP: float = 12.0
## Attribute value that fills a bar.
const BAR_FULL: float = 50.0
const ARROW_SIZE: float = 9.0
const ARROW_GAP: float = 2.0

@export var shade: Color = Color(0.06, 0.05, 0.12, 0.82)
@export var card_color: Color = Color(0.20, 0.18, 0.33)
@export var preview_color: Color = Color(0.40, 0.42, 0.62)
@export var selected_color: Color = Color(0.36, 0.40, 0.66)
@export var text_color: Color = Color(0.90, 0.92, 1.0)
@export var faint_color: Color = Color(0.68, 0.68, 0.86)
@export var bar_color: Color = Color(0.98, 0.80, 0.36)
@export var bar_back_color: Color = Color(0.12, 0.10, 0.20)
@export var arrow_color: Color = Color(0.75, 0.90, 1.0)
@export var click_sound: ChipSound = preload("res://resources/sounds/menu_click.tres")

var _classes: Array[CharacterClass] = []
var _previews: Array[ClassPreview] = []
var _selected: int = 0


func _ready() -> void:
	chosen.connect(func(_id: StringName) -> void: click_sound.play_flat(self))
	_classes = ClassRegistry.all()
	for character_class: CharacterClass in _classes:
		var preview: ClassPreview = ClassPreview.new()
		preview.size = Vector2i(int(CARD_SIZE.x) - 8, int(PREVIEW_HEIGHT))
		preview.background = preview_color
		add_child(preview)
		preview.show_class(character_class)
		_previews.append(preview)


func _process(_delta: float) -> void:
	var is_shown: bool = is_visible_in_tree()
	for preview: ClassPreview in _previews:
		preview.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_shown else SubViewport.UPDATE_DISABLED
	if is_shown:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var index: int = _card_at((event as InputEventMouse).position)
		if index >= 0:
			_selected = index
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and index >= 0:
			chosen.emit(_classes[index].id)
		accept_event()


## Reacts to a key or gamepad button. Called by [ClassSelect].
func handle_button(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: InputEventKey = event as InputEventKey
	var number: int = key.keycode - KEY_1 if key != null else -1
	# Space also counts as accept, but a stray jump must not choose a class.
	var accepts: bool = event.is_action(&"ui_accept") and (key == null or key.keycode != KEY_SPACE)
	if event.is_action(&"ui_left"):
		_selected = posmod(_selected - 1, _classes.size())
	elif event.is_action(&"ui_right"):
		_selected = posmod(_selected + 1, _classes.size())
	elif accepts:
		chosen.emit(_classes[_selected].id)
	elif number >= 0 and number < _classes.size():
		chosen.emit(_classes[number].id)


## Area of a card on the screen.
func card_rect(index: int) -> Rect2:
	var total: float = _classes.size() * CARD_SIZE.x + (_classes.size() - 1) * GAP
	var corner: Vector2 = Vector2((size.x - total) * 0.5 + index * (CARD_SIZE.x + GAP), (size.y - CARD_SIZE.y) * 0.5 + 12.0)
	return Rect2(corner.floor(), CARD_SIZE)


func _card_at(point: Vector2) -> int:
	for i: int in _classes.size():
		if card_rect(i).has_point(point):
			return i
	return -1


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), shade)
	_centered("Choose your class", Vector2(0.0, TITLE_BASELINE), size.x, 16, text_color)
	for i: int in _classes.size():
		_draw_card(i)


func _draw_card(index: int) -> void:
	var rect: Rect2 = card_rect(index)
	var character_class: CharacterClass = _classes[index]
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = card_color
	style.set_corner_radius_all(6)
	style.set_border_width_all(2)
	style.border_color = selected_color if index == _selected else card_color
	draw_style_box(style, rect)
	draw_texture_rect(_previews[index].get_texture(), Rect2(rect.position + Vector2(4.0, 4.0), Vector2(CARD_SIZE.x - 8.0, PREVIEW_HEIGHT)), false)
	_centered("%d  %s" % [index + 1, character_class.display_name], rect.position + Vector2(0.0, 126.0), rect.size.x, 16, text_color)
	_centered(character_class.description, rect.position + Vector2(0.0, 140.0), rect.size.x, 9, faint_color)
	_draw_attributes(character_class.max_attributes, rect.position)
	_draw_action(character_class.action, rect.position + Vector2(0.0, 230.0))
	var names: PackedStringArray = []
	for starting: StartingItem in character_class.starting_items:
		if not starting.in_bag:
			names.append(starting.item.display_name)
	_lines(", ".join(names), rect.position + Vector2(0.0, 264.0), faint_color)


## What each attribute can reach.
func _draw_attributes(values: AttributeValues, corner: Vector2) -> void:
	var y: float = 0.0
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		var bar: Rect2 = Rect2(corner + BAR_RECT.position + Vector2(0.0, y), BAR_RECT.size)
		draw_string(PixelFont.font(), Vector2(corner.x + 7.0, bar.end.y), AttributeValues.NAMES[kind], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, faint_color)
		draw_rect(bar, bar_back_color)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(values.get_value(kind) / BAR_FULL, 0.0, 1.0), bar.size.y)), bar_color)
		y += BAR_STEP


## The class action and its buttons, in the middle of the card.
func _draw_action(action: ClassAction, baseline: Vector2) -> void:
	var text_width: float = PixelFont.font().get_string_size(action.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10).x
	var arrows_width: float = CommandArrows.width_of(action.command.size(), ARROW_SIZE, ARROW_GAP)
	var left: float = baseline.x + (CARD_SIZE.x - text_width - 8.0 - arrows_width) * 0.5
	draw_string(PixelFont.font(), Vector2(left, baseline.y), action.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, text_color)
	CommandArrows.draw(self, action.command, Vector2(left + text_width + 8.0, baseline.y - 4.0), ARROW_SIZE, ARROW_GAP, arrow_color)
	_lines(action.description, baseline + Vector2(0.0, 11.0), faint_color)


## At most two lines in the middle of a card.
func _lines(text: String, baseline: Vector2, color: Color) -> void:
	for line: String in PixelFont.wrap(text, CARD_SIZE.x - 8.0):
		_centered(line, baseline, CARD_SIZE.x, 8, color)
		baseline.y += 10.0


func _centered(text: String, baseline: Vector2, width: float, font_size: int, color: Color) -> void:
	draw_string(PixelFont.font(), baseline, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)
