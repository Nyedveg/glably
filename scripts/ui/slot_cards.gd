class_name SlotCards
extends Control
## The cards of the character slots: each saved character turning in its full look, its level (or its
## renown, past the highest level), what it wears and its records, or room for a new one. Click a card to play or make one; its Delete
## button asks once more. In the world (the estate's pedestals show the characters) the cards are
## shorter, without pictures, and stand at the bottom of the screen with the world above them.

signal chosen(index: int)
signal delete_pressed(index: int)

const CARD_SIZE: Vector2 = Vector2(176.0, 252.0)
const GAP: float = 8.0
const PREVIEW_HEIGHT: float = 92.0
const TITLE_BASELINE: float = 42.0
const TILE: float = 18.0
const MARK_SIZE: float = 5.0
const DELETE_SIZE: Vector2 = Vector2(48.0, 14.0)
const RECORD_GAP: float = 10.0
## Worn gear in the first row, in this order; the consumables in the second.
const GEAR_SLOTS: Array[Equipment.Slot] = [
	Equipment.Slot.HAT, Equipment.Slot.ARMOR, Equipment.Slot.HANDS, Equipment.Slot.WEAPON_RIGHT,
	Equipment.Slot.WEAPON_LEFT, Equipment.Slot.SPECIAL, Equipment.Slot.ACCESSORY_1,
	Equipment.Slot.ACCESSORY_2, Equipment.Slot.ACCESSORY_3,
]

@export var shade: Color = Color(0.06, 0.05, 0.12, 0.82)
@export var card_color: Color = Color(0.20, 0.18, 0.33)
@export var empty_color: Color = Color(0.14, 0.12, 0.24)
@export var preview_color: Color = Color(0.40, 0.42, 0.62)
@export var selected_color: Color = Color(0.36, 0.40, 0.66)
@export var text_color: Color = Color(0.90, 0.92, 1.0)
@export var faint_color: Color = Color(0.68, 0.68, 0.86)
@export var active_color: Color = Color(0.98, 0.80, 0.36)
@export var delete_color: Color = Color(0.46, 0.10, 0.14)
@export var delete_lit_color: Color = Color(0.78, 0.18, 0.22)
@export var click_sound: ChipSound = preload("res://resources/sounds/menu_click.tres")

## The card under the mouse or chosen with the keys.
var selected: int = 0
## The card whose Delete was pressed once, or -1.
var deleting: int = -1
## The characters stand in the world, above the cards.
var in_world: bool = false

var _saves: Array[CharacterSave] = []
var _unreadable: Array[bool] = []
var _active: int = -1
var _previews: Array[ClassPreview] = []
var _icons: ItemIcons = ItemIcons.new()


func _ready() -> void:
	chosen.connect(func(_index: int) -> void: click_sound.play_flat(self))
	delete_pressed.connect(func(_index: int) -> void: click_sound.play_flat(self, 0.7))
	add_child(_icons)


## Shows what the slots hold. [param unreadable] marks slots that hold something that cannot be read.
func show_slots(saves: Array[CharacterSave], unreadable: Array[bool], active: int) -> void:
	_saves = saves
	_unreadable = unreadable
	_active = active
	for preview: ClassPreview in _previews:
		if preview != null:
			preview.queue_free()
	_previews.clear()
	for save: CharacterSave in saves:
		var preview: ClassPreview = null
		if save != null and not in_world:
			preview = ClassPreview.new()
			preview.size = Vector2i(int(CARD_SIZE.x) - 8, int(PREVIEW_HEIGHT))
			preview.background = preview_color
			add_child(preview)
			preview.show_character(save)
		_previews.append(preview)
	queue_redraw()


func _process(_delta: float) -> void:
	var is_shown: bool = is_visible_in_tree()
	for preview: ClassPreview in _previews:
		if preview != null:
			preview.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_shown else SubViewport.UPDATE_DISABLED
	if is_shown:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var point: Vector2 = (event as InputEventMouse).position
		var index: int = _card_at(point)
		if index >= 0:
			selected = index
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and index >= 0:
			if has_delete(index) and delete_rect(index).has_point(point):
				delete_pressed.emit(index)
			else:
				chosen.emit(index)
		accept_event()


## Area of a card on the screen.
func card_rect(index: int) -> Rect2:
	var count: int = SaveSlots.COUNT
	var card: Vector2 = card_size()
	var total: float = count * card.x + (count - 1) * GAP
	var top: float = size.y - card.y - 6.0 if in_world else (size.y - card.y) * 0.5 + 12.0
	var corner: Vector2 = Vector2((size.x - total) * 0.5 + index * (card.x + GAP), top)
	return Rect2(corner.floor(), card)


## Size of a card: without the picture in the world.
func card_size() -> Vector2:
	return CARD_SIZE - Vector2(0.0, _picture_room()) if in_world else CARD_SIZE


## How much less a card's lines go down than with a picture.
func _picture_room() -> float:
	return PREVIEW_HEIGHT - 12.0 if in_world else 0.0


## Area of the Delete button of a card.
func delete_rect(index: int) -> Rect2:
	var rect: Rect2 = card_rect(index)
	return Rect2(Vector2(rect.get_center().x - DELETE_SIZE.x * 0.5, rect.end.y - DELETE_SIZE.y - 6.0).floor(), DELETE_SIZE)


## Returns true if a card holds something that can be deleted.
func has_delete(index: int) -> bool:
	return index < _saves.size() and (_saves[index] != null or _unreadable[index])


func _card_at(point: Vector2) -> int:
	for i: int in SaveSlots.COUNT:
		if card_rect(i).has_point(point):
			return i
	return -1


func _draw() -> void:
	if in_world:
		# Only behind the title, so the pedestals are seen.
		draw_rect(Rect2(0.0, TITLE_BASELINE - 16.0, size.x, 22.0), shade)
	else:
		draw_rect(Rect2(Vector2.ZERO, size), shade)
	_centered("Choose a character", Vector2(0.0, TITLE_BASELINE), size.x, 16, text_color)
	for i: int in mini(_saves.size(), SaveSlots.COUNT):
		var rect: Rect2 = card_rect(i)
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = card_color if _saves[i] != null else empty_color
		style.set_corner_radius_all(6)
		style.set_border_width_all(2)
		style.border_color = selected_color if i == selected else style.bg_color
		draw_style_box(style, rect)
		if _saves[i] != null:
			_draw_character(i, rect)
		elif _unreadable[i]:
			_centered("Cannot be read", rect.position + Vector2(0.0, rect.size.y * 0.5), rect.size.x, 10, faint_color)
		else:
			_centered("+", rect.position + Vector2(0.0, rect.size.y * 0.5 - 8.0), rect.size.x, 32, faint_color)
			_centered("New character", rect.position + Vector2(0.0, rect.size.y * 0.5 + 20.0), rect.size.x, 16, text_color)
			_centered("Empty slot", rect.position + Vector2(0.0, rect.size.y * 0.5 + 34.0), rect.size.x, 9, faint_color)
		if has_delete(i):
			_draw_delete(i)


func _draw_character(index: int, rect: Rect2) -> void:
	var save: CharacterSave = _saves[index]
	if _previews[index] != null:
		draw_texture_rect(_previews[index].get_texture(), Rect2(rect.position + Vector2(4.0, 4.0), Vector2(CARD_SIZE.x - 8.0, PREVIEW_HEIGHT)), false)
	if index == _active:
		PixelFont.draw_outlined(self, rect.position + Vector2(8.0, 15.0), "Playing", active_color, TierMark.OUTLINE)
	# The lines below the picture move up when there is none.
	var corner: Vector2 = rect.position - Vector2(0.0, _picture_room())
	_centered(save.character_class.display_name, corner + Vector2(0.0, 114.0), CARD_SIZE.x, 16, text_color)
	_centered(save.standing(), corner + Vector2(0.0, 127.0), CARD_SIZE.x, 10, faint_color)
	_draw_row(save, GEAR_SLOTS, corner.y + 133.0, rect)
	_draw_row(save, Hotbar.SLOTS, corner.y + 133.0 + TILE + 2.0, rect)
	var records: float = corner.y + 133.0 + TILE * 2.0 + 14.0
	_draw_records([&"damage", &"physical", &"spirit"], [str(roundi(save.damage_dealt)), str(save.monsters_killed), str(save.bosses_killed)], records, rect)
	var metres: float = save.distance_walked
	var walked: String = "%d m" % roundi(metres) if metres < 1000.0 else "%.2f km" % (metres / 1000.0)
	var eaten: String = "%d / %d" % [roundi(save.oozes.sum()), roundi(save.character_class.max_attributes.sum())]
	_draw_records([&"move_speed", &"consumable"], [walked, eaten], records + 12.0, rect)


## One row of slots in the middle of the card, empty ones as dark cells.
func _draw_row(save: CharacterSave, slots: Array[Equipment.Slot], top: float, card: Rect2) -> void:
	var left: float = floorf(card.get_center().x - slots.size() * TILE * 0.5)
	for i: int in slots.size():
		var cell: Rect2 = Rect2(Vector2(left + i * TILE, top), Vector2.ONE * TILE)
		var item: ItemInstance = save.worn.get(slots[i])
		draw_rect(cell, ItemTile.CELL_EDGE)
		draw_rect(cell.grow(-1.0), ItemTile.CELL_COLOR if item == null else ItemTile.BACK)
		if item != null:
			_draw_item(save, item, cell.grow(-1.0))


func _draw_item(save: CharacterSave, item: ItemInstance, rect: Rect2) -> void:
	draw_texture_rect(_icons.get_portrait(item, int(rect.size.x)), rect, false)
	var item_set: ItemSet = ItemSetRegistry.find_for(item.data.id)
	var worn: int = 0
	if item_set != null:
		for other: ItemInstance in save.worn.values():
			worn += 1 if other.data.id in item_set.pieces else 0
	ItemFrame.draw(self, rect, item, worn, 1.0)
	if item.count > 1:
		PixelFont.draw_outlined(self, rect.position + Vector2(2.0, 8.0), str(item.count), Color.WHITE, TierMark.OUTLINE, 8)
	if item.has_tier():
		var mark: Vector2 = rect.end - Vector2(TierMark.width_of(item.quality, MARK_SIZE) + 2.0, MARK_SIZE * 0.5 + 2.0)
		TierMark.draw(self, item.quality, mark.floor(), MARK_SIZE, item.quality.color)


## Icons with their numbers, side by side in the middle of the card.
func _draw_records(icons: Array[StringName], texts: Array[String], baseline: float, card: Rect2) -> void:
	var widths: Array[float] = []
	var total: float = (texts.size() - 1) * RECORD_GAP
	for text: String in texts:
		var width: float = StatIcon.PIXELS + 3.0 + PixelFont.width_of(text, 9)
		widths.append(width)
		total += width
	var x: float = floorf(card.get_center().x - total * 0.5)
	for i: int in texts.size():
		StatIcon.draw(self, icons[i], Vector2(x, baseline - StatIcon.PIXELS))
		draw_string(PixelFont.font(), Vector2(x + StatIcon.PIXELS + 3.0, baseline), texts[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, faint_color)
		x += widths[i] + RECORD_GAP


func _draw_delete(index: int) -> void:
	var rect: Rect2 = delete_rect(index)
	var is_asking: bool = deleting == index
	draw_rect(rect, delete_lit_color if is_asking else delete_color)
	_centered("Sure?" if is_asking else "Delete", Vector2(rect.position.x, rect.end.y - 4.0), rect.size.x, 9, text_color)


func _centered(text: String, baseline: Vector2, width: float, font_size: int, color: Color) -> void:
	draw_string(PixelFont.font(), baseline, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, color)
