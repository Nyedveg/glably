class_name ItemCards
extends Control
## The card of the item under the mouse. It stands in the free screen left of the inventory, its top
## level with the item, and stays there until another item is hovered, so it never covers the menu.
## Its rows show what would change. Holding the cast button (Shift) adds the cards of what it would
## replace beside it on the left, with the same top (on the right, over a trade or merchant, where the
## left has no room), and on every card the long form of its abilities ([SpellDetails]); a line under the card
## says so. Nothing shows while an item is dragged.

const GAP: float = 5.0
## The line under the card that says how to compare.
const HINT_HEIGHT: float = 14.0

@export var panel: InventoryPanel
@export var icons: ItemIcons

## Seconds between two pictures of cards that move, like those of relics.
@export var animation_step: float = 0.12

## Card of the item under the mouse, or null.
var card: ItemCard

var _worn: Array[ItemCard] = []
var _item: ItemInstance
## The hovered item on the screen when the hover began.
var _anchor: Rect2 = Rect2()
var _is_stale: bool = true
var _was_comparing: bool = false
var _step_left: float = 0.0
var _player: Player


func _process(delta: float) -> void:
	if not is_visible_in_tree() or panel.player == null:
		return
	if _player != panel.player:
		_player = panel.player
		_player.inventory.changed.connect(_mark_stale)
		_player.attributes.changed.connect(_mark_stale)
	var item: ItemInstance = null if panel.is_dragging() else panel.hovered_item()
	if item != _item:
		_anchor = panel.hovered_rect()
	if item != _item or _is_stale:
		_collect(item)
		queue_redraw()
	if is_comparing() != _was_comparing:
		_was_comparing = is_comparing()
		queue_redraw()
	_step_left -= delta
	if _step_left <= 0.0 and _is_moving():
		_step_left = animation_step
		queue_redraw()


## Upper left corners of the hovered card and of the first worn one beside [param anchor], the item
## on a screen this large, with one top for both. A [param worn_height] of 0 means no worn card. For
## cards that may stand on either side, like those of the creative menu.
static func place(anchor: Rect2, hovered_height: float, worn_height: float, screen: Vector2) -> PackedVector2Array:
	var width: float = ItemCardView.WIDTH
	var needed: float = width * 2.0 + GAP if worn_height > 0.0 else width
	var right: float = anchor.end.x + GAP
	var left: float = anchor.position.x - GAP - width
	var columns: Vector2 = Vector2(right if right + width <= screen.x else left, left)
	if right + needed <= screen.x:
		columns = Vector2(right, right + width + GAP)
	elif left + width - needed >= 0.0:
		columns = Vector2(left, left - width - GAP)
	# Its tab stands above it.
	var lowest: float = ItemCardView.TAB_HEIGHT + 2.0
	var top: float = clampf(anchor.position.y, lowest, maxf(screen.y - maxf(hovered_height, worn_height) - 2.0, lowest))
	return PackedVector2Array([Vector2(columns.x, top).floor(), Vector2(columns.y, top).floor()])


## Returns true while the cards of what the hovered item would replace are wanted.
func is_comparing() -> bool:
	return Input.is_action_pressed(InputActions.CAST)


## Returns true if the hovered item would replace something it can be compared with.
func can_compare() -> bool:
	return card != null and not _worn.is_empty()


## Returns true if the hovered item has abilities with more to say.
func has_details() -> bool:
	return card != null and not card.details.is_empty()


## Where the card of the hovered item stands now.
func card_rect() -> Rect2:
	if card == null:
		return Rect2()
	return Rect2(_corner(), Vector2(ItemCardView.WIDTH, _height(card)))


## Where the first worn card stands now, or an empty rect while not comparing.
func worn_rect() -> Rect2:
	if not can_compare() or not is_comparing():
		return Rect2()
	var corner: Vector2 = _corner() - Vector2(ItemCardView.WIDTH + GAP, 0.0)
	if corner.x < 2.0:
		corner.x += (ItemCardView.WIDTH + GAP) * 2.0
	return Rect2(corner, Vector2(ItemCardView.WIDTH, _height(_worn[0])))


## Left of the whole inventory, level with the item, inside the screen with room for the tab above
## and the hint below.
func _corner() -> Vector2:
	var tallest: float = _height(card) + (HINT_HEIGHT if not is_comparing() and (can_compare() or has_details()) else 0.0)
	if can_compare() and is_comparing():
		tallest = maxf(tallest, _height(_worn[0]))
	var lowest: float = ItemCardView.TAB_HEIGHT + 2.0
	var top: float = clampf(_anchor.position.y, lowest, maxf(size.y - tallest - 2.0, lowest))
	var left: float = maxf(panel.free_width() - GAP - ItemCardView.WIDTH, 2.0)
	return Vector2(left, top).floor()


func _height(shown: ItemCard) -> float:
	return ItemCardView.height_of(shown, is_comparing())


func _mark_stale() -> void:
	_is_stale = true


func _collect(item: ItemInstance) -> void:
	_item = item
	_is_stale = false
	_worn = []
	card = ItemCard.of(item, _player) if item != null else null
	if card != null and not item.data is ConsumableData:
		for other: ItemInstance in card.replaced:
			_worn.append(ItemCard.of(other, _player))


## Some frames move, and Void marks look around.
func _is_moving() -> bool:
	for shown: ItemCard in _worn + ([card] if card != null else [] as Array[ItemCard]):
		if ItemFrame.moves(shown.item) or shown.item.quality.symbol == ItemQuality.Symbol.VOID:
			return true
	return false


func _draw() -> void:
	if card == null:
		return
	var corner: Vector2 = _corner()
	var height: float = ItemCardView.draw(self, card, corner, icons, _tab(), is_comparing())
	if not is_comparing() and (can_compare() or has_details()):
		_draw_hint(corner + Vector2(0.0, height + 2.0))
	if not is_comparing() or not can_compare():
		return
	var worn_corner: Vector2 = worn_rect().position
	for worn: ItemCard in _worn:
		var worn_height: float = _height(worn)
		if worn_corner.y + worn_height > size.y and worn_corner.y > worn_rect().position.y:
			return
		worn_corner.y += ItemCardView.draw(self, worn, worn_corner.floor(), icons, "Worn now", true) + ItemCardView.TAB_HEIGHT + GAP


## Hold the cast button to compare, or for the details of abilities.
func _draw_hint(corner: Vector2) -> void:
	var width: float = CommandArrows.draw_command(self, [InputActions.CAST], corner + Vector2(7.0, 6.0), 10.0, 2.0, ItemCardView.ARROWS)
	PixelFont.draw_outlined(self, corner + Vector2(11.0 + width, 10.0), "hold for details" if has_details() else "hold to compare", ItemCardView.LABEL, ItemCardView.BACK)


func _tab() -> String:
	if not card.is_worn:
		return ""
	return "Hotbar" if card.item.data is ConsumableData else "Worn"
