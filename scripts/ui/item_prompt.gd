class_name ItemPrompt
extends WorldPanelContent
## Beside an item on the ground: everything it gives and what it would change, and the keys that take
## it or put it on. Red if the own class cannot wear it.

const KEYS_HEIGHT: float = 15.0
const GAP: float = 4.0

@export var unusable_color: Color = Color(0.40, 0.09, 0.13)

var item: ItemInstance

var _card: ItemCard


## Shows an item, as seen by a player.
func show_item(new_item: ItemInstance, player: Player) -> void:
	item = new_item
	_card = ItemCard.of(item, player)


## Returns what is shown.
func card() -> ItemCard:
	return _card


## Returns what can be done, by its button.
func entries() -> Dictionary[StringName, String]:
	var result: Dictionary[StringName, String] = {InputActions.INTERACT: "Take"}
	if _card != null and _card.is_usable:
		result[InputActions.EQUIP] = "Equip"
	return result


func content_size() -> Vector2:
	if _card == null:
		return Vector2.ZERO
	var inside: float = ItemCardView.WIDTH - ItemCardView.PADDING * 2.0
	return Vector2(inside, ItemCardView.compact_height_of(_card) - ItemCardView.PADDING + KEYS_HEIGHT)


func plate_color() -> Color:
	return unusable_color if _card != null and not _card.is_usable else back_color


func plate_edge() -> Color:
	return item.color() if item != null else edge_color


func draw_content(corner: Vector2) -> void:
	if _card == null:
		return
	# The plate has its own padding.
	ItemCardView.draw_compact(self, _card, corner - Vector2.ONE * ItemCardView.PADDING)
	var at: Vector2 = corner + Vector2(0.0, content_size().y - 6.0)
	for action: StringName in entries():
		at.x += CommandArrows.draw_key(self, action, at, text_color) + GAP
		PixelFont.draw(self, at + Vector2(0.0, 3.0), entries()[action], text_color)
		at.x += PixelFont.width_of(entries()[action]) + GAP * 3.0
