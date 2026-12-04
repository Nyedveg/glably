class_name AllyList
extends Control
## The player's allies at the top left of the screen (see [Ally]): name, level or tier, health with armor,
## and gloop for those who have any. Only reads.

## Health and armor, and the thinner line of gloop.
const BAR: Vector2 = Vector2(74.0, 4.0)
const GLOOP: float = 2.0
const GAP: float = 5.0
const PADDING: float = 3.0

## Moves down to make room.
@export var below: Control
@export var back_color: Color = Color(0.09, 0.07, 0.16, 0.72)
@export var bar_back: Color = Color(0.24, 0.16, 0.28)
@export var name_color: Color = Color(0.84, 0.86, 0.94)
@export var level_color: Color = Color(0.98, 0.83, 0.42)
@export var health_color: Color = Color(0.94, 0.33, 0.45)
@export var armor_color: Color = Color(0.64, 0.72, 0.87)
@export var gloop_color: Color = Color(0.42, 0.80, 0.30)
@export var down_color: Color = Color(1.0, 0.45, 0.45)

var _player: Player
var _below_top: float = 0.0
var _shown: Array[Ally] = []


func _ready() -> void:
	if below != null:
		_below_top = below.position.y


## Follows a player.
func bind(player: Player) -> void:
	_player = player


## Returns whom it shows.
func shown() -> Array[Ally]:
	return _shown


func _process(_delta: float) -> void:
	var before: int = _shown.size()
	_shown = Ally.all_of(_player) if _player != null and _player.is_inside_tree() else ([] as Array[Ally])
	if not _shown.is_empty() or before > 0:
		queue_redraw()
	if below != null:
		below.position.y = _below_top + height()


## How much room the rows take, with the gap under the last.
func height() -> float:
	var total: float = 0.0
	for ally: Ally in _shown:
		total += row_height(ally) + GAP
	return total


static func row_height(ally: Ally) -> float:
	return PADDING * 2.0 + 10.0 + BAR.y + (GLOOP + 1.0 if has_gloop(ally) else 0.0)


static func has_gloop(ally: Ally) -> bool:
	return ally.get_parent() is Player


func _draw() -> void:
	var y: float = 0.0
	for ally: Ally in _shown:
		if is_instance_valid(ally):
			_draw_row(ally, y)
			y += row_height(ally) + GAP


func _draw_row(ally: Ally, top: float) -> void:
	var stats: Stats = ally.stats()
	var is_down: bool = ally.down_left() > 0.0
	draw_rect(Rect2(0.0, top, BAR.x + PADDING * 2.0, row_height(ally)), back_color)
	var at: Vector2 = Vector2(PADDING, top + PADDING + 7.0)
	var right: float = PADDING + BAR.x
	PixelFont.draw(self, at, ally.title(), down_color if is_down else name_color)
	if is_down:
		var left: String = "%d s" % ceili(ally.down_left())
		PixelFont.draw(self, Vector2(right - PixelFont.width_of(left), at.y), left, down_color)
	elif ally.quality != null:
		TierMark.draw(self, ally.quality, Vector2(right - TierMark.width_of(ally.quality, 8.0), at.y - 3.0), 8.0, ally.quality.color)
	else:
		var level: String = str(ally.level())
		PixelFont.draw(self, Vector2(right - PixelFont.width_of(level), at.y), level, level_color)
	var bar: Rect2 = Rect2(Vector2(PADDING, top + PADDING + 10.0), BAR)
	var full: float = maxf(stats.total_max_health() + stats.total_max_armor(), 1.0)
	var health: float = ceilf(BAR.x * stats.health / full)
	draw_rect(bar, bar_back)
	draw_rect(Rect2(bar.position, Vector2(health, BAR.y)), health_color)
	draw_rect(Rect2(bar.position + Vector2(health, 0.0), Vector2(minf(roundf(BAR.x * stats.armor / full), BAR.x - health), BAR.y)), armor_color)
	if has_gloop(ally):
		var line: Rect2 = Rect2(bar.position + Vector2(0.0, BAR.y + 1.0), Vector2(BAR.x, GLOOP))
		draw_rect(line, bar_back)
		draw_rect(Rect2(line.position, Vector2(roundf(BAR.x * stats.gloop / maxf(stats.total_max_gloop(), 1.0)), GLOOP)), gloop_color)
