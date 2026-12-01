class_name StatisticsPanel
extends Control
## The escape menu's Records: what the character has done. On the left its records, the row under the
## mouse explained in a tooltip; on the right its kills by kind and what dropped for it, by tier. Its
## stats are on the inventory's Character page. Values are live.

## The player wants to go back.
signal closed

const PANEL_SIZE: Vector2 = Vector2(480.0, 300.0)
## Where the kills and drops start, from the left of the panel.
const STATS_X: float = 240.0
const BACK_RECT: Rect2 = Rect2(10.0, 274.0, 60.0, 16.0)

var player: Player

## Relative to the panel's corner.
var _mouse: Vector2 = Vector2(-100.0, -100.0)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		queue_redraw()


## Upper left corner of the panel.
func corner() -> Vector2:
	return ((size - PANEL_SIZE) * 0.5).floor()


## Reacts to a key or gamepad button. Returns true if it was used.
func handle(event: InputEvent) -> bool:
	if not event.is_pressed() or event.is_echo():
		return false
	if event.is_action(&"ui_cancel") or event.is_action(&"menu"):
		closed.emit()
		return true
	return false


## Returns the row under the mouse, or null.
func hovered_row() -> CharacterSheet.Row:
	if player == null or _mouse.x >= STATS_X:
		return null
	return RecordsPage.row_at(player, _mouse)


## Where the tooltip of a row goes: over the right half of the panel, beside the row, on the screen.
func tooltip_corner(row: CharacterSheet.Row, tip: CharacterSheet.Tip) -> Vector2:
	var height: float = StatTooltip.height_of(tip)
	var top: float = clampf(row.top - 6.0, 4.0 - corner().y, size.y - corner().y - height - 4.0)
	return Vector2(STATS_X + 10.0, top).floor()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = (event as InputEventMouse).position - corner()
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if BACK_RECT.has_point(_mouse):
		closed.emit()


func _draw() -> void:
	if player == null:
		return
	var at: Vector2 = corner()
	ItemCardView.box(self, Rect2(at, PANEL_SIZE), ItemCardView.BACK, ItemCardView.LINE_COLOR, 4)
	PixelFont.draw(self, at + Vector2(10.0, 15.0), "Records", ItemCardView.HEADING)
	draw_rect(Rect2(at + Vector2(STATS_X - 2.0, 24.0), Vector2(1.0, PANEL_SIZE.y - 34.0)), ItemCardView.LINE_COLOR)
	draw_set_transform(at)
	RecordsPage.draw(self, player)
	RecordsPage.draw_tallies(self, player, STATS_X)
	draw_rect(BACK_RECT, Color(0.36, 0.40, 0.66) if BACK_RECT.has_point(_mouse) else Color(0.22, 0.20, 0.36))
	PixelFont.draw_centered(self, BACK_RECT.position + Vector2(BACK_RECT.size.x * 0.5, 11.0), "Back", ItemCardView.TEXT)
	var row: CharacterSheet.Row = hovered_row()
	if row != null:
		var tip: CharacterSheet.Tip = CharacterSheet.tip(player, row)
		StatTooltip.draw(self, tip, tooltip_corner(row, tip))
	draw_set_transform(Vector2.ZERO)
