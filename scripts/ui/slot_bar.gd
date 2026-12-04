class_name SlotBar
extends Control
## At the bottom of the screen: the hotbar slots, and beside them the moves of the worn special. Those only
## appear if there are any. Slides away while casting, because nothing here can be used then. Also decides
## where the health blob (left) and the gloop blob (right) of [VitalsBar] stand, which stay while casting.

const SLOT: float = 24.0
const GAP: float = 3.0
## Between the two bars.
const SPACE: float = 14.0
## Milliseconds between two pictures while a frame in it moves.
const FRAME_STEP: float = 80.0
## From the lower edge of the screen.
const MARGIN: float = 6.0
const HEALTH_RADIUS: float = 28.0
const GLOOP_RADIUS: float = 22.0
## Between a blob and the slots.
const BLOB_GAP: float = 8.0

@export var icons: ItemIcons
## Takes its place.
@export var cast_display: CastDisplay
@export var back_color: Color = Color(0.09, 0.07, 0.16)
@export var slot_color: Color = Color(0.20, 0.18, 0.32)
@export var empty_color: Color = Color(0.30, 0.28, 0.44)
@export var text_color: Color = Color(0.95, 0.96, 1.0)
@export var faint_color: Color = Color(0.62, 0.62, 0.80)
@export var lacking_color: Color = Color(1.0, 0.45, 0.45)

## How much of the screen a menu covers on the right. The bars stay in the middle of the rest.
var covered: float = 0.0

var _player: Player
var _specials_from: Vector2 = Vector2.ZERO
var _items_from: Vector2 = Vector2.ZERO
## Left end of the slots and right end of the specials, or of the slots without them.
var _left: float = 0.0
var _right: float = 0.0
## What was drawn last.
var _drawn: Array = []


## Follows a player.
func bind(player: Player) -> void:
	_player = player


## Returns the area of a consumable slot.
func item_rect(index: int) -> Rect2:
	return Rect2(_items_from + Vector2(index * (SLOT + GAP), 0.0), Vector2.ONE * SLOT)


## Returns the area of a special slot.
func special_rect(index: int) -> Rect2:
	return Rect2(_specials_from + Vector2(index * (SLOT + GAP), 0.0), Vector2.ONE * SLOT)


## Returns true if the specials are shown.
func has_specials() -> bool:
	return _player != null and not _special_moves().is_empty()


## The moves of the worn special. Scrolls and cantrips show in the hotbar already.
func _special_moves() -> Array[Spell]:
	var special: ItemInstance = _player.inventory.equipment.get_item(Equipment.Slot.SPECIAL)
	return (special.data as SpecialData).moves if special != null else ([] as Array[Spell])


func _process(_delta: float) -> void:
	if _player == null:
		return
	_place()
	var state: Array = _state()
	if state != _drawn:
		_drawn = state
		queue_redraw()


## Middle of the health blob.
func health_center() -> Vector2:
	return Vector2(_left - BLOB_GAP - HEALTH_RADIUS, size.y - MARGIN - HEALTH_RADIUS - 1.0).floor()


## Middle of the gloop blob.
func gloop_center() -> Vector2:
	return Vector2(_right + BLOB_GAP + GLOOP_RADIUS, size.y - MARGIN - GLOOP_RADIUS - 1.0).floor()


## Left and right end of the slots and specials, as they stand when not sunk.
func slots_span() -> Vector2:
	return Vector2(_left, _right)


## Top of the slots when not sunk.
func slots_top() -> float:
	return size.y - SLOT - MARGIN


## Everything at the bottom, blobs included.
func group_rect() -> Rect2:
	var top: float = size.y - MARGIN - HEALTH_RADIUS * 2.0 - 2.0
	return Rect2(_left - BLOB_GAP - HEALTH_RADIUS * 2.0, top, _right - _left + BLOB_GAP * 2.0 + (HEALTH_RADIUS + GLOOP_RADIUS) * 2.0, size.y - top)


func _place() -> void:
	var bar: float = Hotbar.SLOTS.size() * (SLOT + GAP) - GAP
	# As many as the special has moves, at most [constant SpecialData.MAX_MOVES].
	var specials: float = _special_moves().size() * (SLOT + GAP) - GAP
	var slots: float = bar + SPACE + specials if has_specials() else bar
	var total: float = slots + BLOB_GAP * 2.0 + (HEALTH_RADIUS + GLOOP_RADIUS) * 2.0
	var sunk: float = (SLOT + MARGIN + 2.0) * cast_display.openness if cast_display != null else 0.0
	# Beside an open menu too narrow for them, the slots sink (the menu has the hotbar) and the blobs
	# stand together.
	if size.x - covered < total:
		total -= slots
		slots = 0.0
		sunk = SLOT + MARGIN + 2.0
	_left = floorf((size.x - covered - total) * 0.5 + HEALTH_RADIUS * 2.0 + BLOB_GAP)
	_right = _left + slots
	_items_from = Vector2(_left, size.y - SLOT - MARGIN + sunk).floor()
	_specials_from = _items_from + Vector2(bar + SPACE, 0.0)


## Everything the picture depends on. Drawing it anew each frame would cost a tenth of the frame.
func _state() -> Array:
	var state: Array = [_items_from, roundi(_player.hotbar.wait_left / maxf(_player.hotbar.interval, 0.01) * SLOT)]
	for i: int in Hotbar.SLOTS.size():
		var item: ItemInstance = _player.hotbar.item_in(i)
		state.append_array([item.uid, item.count] if item != null else [0, 0])
		if item != null and ItemFrame.moves(item):
			state.append(floori(Time.get_ticks_msec() / FRAME_STEP))
	for spell: Spell in _special_moves():
		state.append_array([spell, _player.stats.gloop >= spell.gloop_cost])
	return state


func _draw() -> void:
	if _player == null:
		return
	for i: int in Hotbar.SLOTS.size():
		_draw_item(i)
	for i: int in _special_moves().size():
		_draw_special(i)


func _draw_item(index: int) -> void:
	var rect: Rect2 = item_rect(index)
	_draw_box(rect)
	var item: ItemInstance = _player.hotbar.item_in(index)
	if item != null:
		draw_texture_rect(icons.get_icon(item), rect, false)
		ItemFrame.draw(self, rect.grow(-1.0), item, 0, 1.0)
		var waits: float = _player.hotbar.wait_left / maxf(_player.hotbar.interval, 0.01)
		if waits > 0.0:
			draw_rect(Rect2(rect.position + Vector2(0.0, SLOT * (1.0 - waits)), Vector2(SLOT, SLOT * waits)), Color(back_color, 0.7))
		var count: String = count_text(item)
		PixelFont.draw_outlined(self, rect.end - Vector2(PixelFont.width_of(count) + 1.0, 2.0), count, text_color, back_color)
	PixelFont.draw_outlined(self, rect.position + Vector2(2.0, 8.0), CommandArrows.key_name(InputActions.USE[index]), faint_color, back_color)


## The number drawn on a slot: none for a single item.
static func count_text(item: ItemInstance) -> String:
	return str(item.count) if item.count > 1 else ""


func _draw_special(index: int) -> void:
	var rect: Rect2 = special_rect(index)
	_draw_box(rect)
	var spell: Spell = _special_moves()[index]
	var is_payable: bool = _player.stats.gloop >= spell.gloop_cost
	StatIcon.draw_in(self, spell.icon, rect.position + Vector2(5.0, 2.0), text_color if is_payable else empty_color, 2.0)
	var cost: String = str(roundi(spell.gloop_cost))
	PixelFont.draw_outlined(self, rect.end - Vector2(PixelFont.width_of(cost) + 1.0, 1.0), cost, StatIcon.GLOOP if is_payable else lacking_color, back_color)


func _draw_box(rect: Rect2) -> void:
	draw_rect(rect.grow(1.0), back_color)
	draw_rect(rect, slot_color)
	draw_rect(rect, empty_color, false, 1.0)
