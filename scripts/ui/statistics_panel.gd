class_name StatisticsPanel
extends Control
## The character's records on the left and its stats on the right, in the escape menu. Values are live,
## and the row under the mouse explains itself in a tooltip.

## The player wants to go back.
signal closed

const PANEL_SIZE: Vector2 = Vector2(480.0, 300.0)
## Where the stats start, from the left of the panel.
const STATS_X: float = 240.0
const BACK_RECT: Rect2 = Rect2(10.0, 274.0, 60.0, 16.0)

var player: Player
## Open subtab of the stats, see [constant StatsPage.SUBTABS].
var group: int = 1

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
	if event.is_action(&"ui_focus_next") or event.is_action(&"ui_right"):
		group = group % StatsPage.SUBTABS.size() + 1
		return true
	if event.is_action(&"ui_left"):
		group = (group + StatsPage.SUBTABS.size() - 2) % StatsPage.SUBTABS.size() + 1
		return true
	return false


## Returns the row under the mouse, or null.
func hovered_row() -> CharacterSheet.Row:
	if player == null:
		return null
	if _mouse.x < STATS_X:
		return RecordsPage.row_at(player, _mouse)
	return StatsPage.row_at(player, _mouse - Vector2(STATS_X, 0.0), group)


## Where the tooltip of a row goes: over the other half of the panel, beside the row, on the screen.
func tooltip_corner(row: CharacterSheet.Row, tip: CharacterSheet.Tip) -> Vector2:
	var height: float = StatTooltip.height_of(tip)
	var top: float = clampf(row.top - 6.0, 4.0 - corner().y, size.y - corner().y - height - 4.0)
	var left: float = STATS_X + 10.0 if _mouse.x < STATS_X else STATS_X - StatTooltip.WIDTH - 10.0
	return Vector2(left, top).floor()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = (event as InputEventMouse).position - corner()
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if BACK_RECT.has_point(_mouse):
		closed.emit()
		return
	var tab: int = StatsPage.subtab_at(_mouse - Vector2(STATS_X, 0.0))
	if tab >= 0:
		group = tab


func _draw() -> void:
	if player == null:
		return
	var at: Vector2 = corner()
	ItemCardView.box(self, Rect2(at, PANEL_SIZE), ItemCardView.BACK, ItemCardView.LINE_COLOR, 4)
	PixelFont.draw(self, at + Vector2(10.0, 15.0), "Statistics", ItemCardView.HEADING)
	draw_rect(Rect2(at + Vector2(STATS_X - 2.0, 24.0), Vector2(1.0, PANEL_SIZE.y - 34.0)), ItemCardView.LINE_COLOR)
	draw_set_transform(at)
	RecordsPage.draw(self, player)
	draw_rect(BACK_RECT, Color(0.36, 0.40, 0.66) if BACK_RECT.has_point(_mouse) else Color(0.22, 0.20, 0.36))
	PixelFont.draw_centered(self, BACK_RECT.position + Vector2(BACK_RECT.size.x * 0.5, 11.0), "Back", ItemCardView.TEXT)
	draw_set_transform(at + Vector2(STATS_X, 0.0))
	StatsPage.draw(self, player, group, _mouse - Vector2(STATS_X, 0.0))
	var row: CharacterSheet.Row = hovered_row()
	if row != null:
		var tip: CharacterSheet.Tip = CharacterSheet.tip(player, row)
		draw_set_transform(at)
		StatTooltip.draw(self, tip, tooltip_corner(row, tip))
	draw_set_transform(Vector2.ZERO)
