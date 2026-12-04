class_name CharacterPage
extends RefCounted
## Draws the inventory's Character page, under its header: the class action with its command and
## cost, what it becomes at levels 10 and 20 (reached, or in how many levels), the oozes eaten, the
## [GearScore] of what is worn, and then the stats with their four subtabs ([StatsPage]). The upper left corner of the panel is at 0.

const LEFT: float = 10.0
const RIGHT: float = 226.0
const TOP: float = 28.0
const LINE: float = 10.0
## Room between the class and the stats.
const GAP: float = 6.0
const ARROW_SIZE: float = 7.0
const ARROW_GAP: float = 1.0
const REACHED: Color = Color(0.52, 0.92, 0.42)


## Draws the page. [param origin] is where the panel's corner is on the canvas, since the stats are
## drawn from their own corner.
static func draw(canvas: CanvasItem, player: Player, group: int, mouse: Vector2, origin: Vector2) -> void:
	var stats_at: Vector2 = stats_offset(player, canvas)
	canvas.draw_set_transform(origin + stats_at)
	StatsPage.draw(canvas, player, group, mouse - stats_at)
	canvas.draw_set_transform(origin)


## Where the stats' column starts, below the class: measured, or drawn on [param canvas] if given.
static func stats_offset(player: Player, canvas: CanvasItem = null) -> Vector2:
	var y: float = TOP
	var action: ClassAction = player.character_class.action if player.character_class != null else null
	if action != null:
		y = _class_block(canvas, player, action, y)
	var oozes: String = "%d / %d" % [roundi(player.attributes.oozes.sum()), roundi(player.character_class.max_attributes.sum())]
	if canvas != null:
		PixelFont.draw(canvas, Vector2(LEFT, y), "Oozes eaten", ItemCardView.TEXT)
		PixelFont.draw_right(canvas, Vector2(RIGHT, y), oozes, StatIcon.ATTRIBUTE)
	y += LINE
	# How well geared: the mean of the ten gear slots, with the tier it reaches.
	ItemCardView.score_line(canvas, "Gear score", GearScore.of_equipment(player.inventory.equipment), Vector2(LEFT, 0.0), RIGHT - LEFT, y - 8.0)
	y += LINE + GAP
	return Vector2(0.0, y - StatsPage.TOP)


## Returns the stat row at a point of the panel, or null.
static func row_at(player: Player, point: Vector2, group: int) -> CharacterSheet.Row:
	return StatsPage.row_at(player, point - stats_offset(player), group)


## Returns the subtab of the stats at a point of the panel, or -1.
static func subtab_at(player: Player, point: Vector2) -> int:
	return StatsPage.subtab_at(point - stats_offset(player))


## Returns the line about an upgrade: reached, or how many levels away. For the page and tests.
static func milestone_text(player: Player, index: int) -> String:
	var level: int = player.character_class.action.upgrade_levels[index]
	var missing: int = level - player.progression.level
	if missing <= 0:
		return "reached"
	return "in 1 level" if missing == 1 else "in %d levels" % missing


static func _class_block(canvas: CanvasItem, player: Player, action: ClassAction, top: float) -> float:
	var y: float = top
	if canvas != null:
		PixelFont.draw(canvas, Vector2(LEFT, y), action.display_name, ItemCardView.HEADING)
		var width: float = CommandArrows.command_width(action.command, ARROW_SIZE, ARROW_GAP)
		CommandArrows.draw_command(canvas, action.command, Vector2(RIGHT - width, y - 3.0), ARROW_SIZE, ARROW_GAP, ItemCardView.TEXT)
		if action.gloop_cost > 0.0:
			var cost: String = str(roundi(action.gloop_cost))
			var end: Vector2 = Vector2(RIGHT - width - 6.0, y)
			PixelFont.draw_right(canvas, end, cost, StatIcon.GLOOP)
			StatIcon.draw(canvas, &"max_gloop", end - Vector2(PixelFont.width_of(cost) + 9.0, 7.0))
	y += LINE
	y = _paragraph(canvas, action.description, LEFT, y, ItemCardView.FAINT)
	y += 4.0
	for i: int in mini(action.upgrade_levels.size(), action.upgrade_names.size()):
		var reached: bool = player.progression.level >= action.upgrade_levels[i]
		if canvas != null:
			PixelFont.draw(canvas, Vector2(LEFT, y), "Level %d: %s" % [action.upgrade_levels[i], action.upgrade_names[i]], ItemCardView.TEXT if reached else ItemCardView.FAINT)
			PixelFont.draw_right(canvas, Vector2(RIGHT, y), milestone_text(player, i), REACHED if reached else ItemCardView.FAINT)
		y += LINE
		if i < action.upgrade_descriptions.size():
			y = _paragraph(canvas, action.upgrade_descriptions[i], LEFT + 6.0, y, ItemCardView.FAINT)
		y += 3.0
	return y


## Draws text wrapped to the page, if there is a canvas. Returns the line under it.
static func _paragraph(canvas: CanvasItem, text: String, left: float, top: float, color: Color) -> float:
	var y: float = top
	for line: String in PixelFont.wrap(text, RIGHT - left):
		if canvas != null:
			PixelFont.draw(canvas, Vector2(left, y), line, color)
		y += LINE
	return y
