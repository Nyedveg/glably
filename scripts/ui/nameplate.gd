class_name Nameplate
extends WorldPanelContent
## Above another player: the statuses it carries with their time left, name and level, and a thin bar
## of health and armor. No plate, so it hardly gets in the way. The numbers only show up close.

const BAR: Vector2 = Vector2(36.0, 2.0)
## Metres within which the numbers are shown.
const NEAR: float = 6.0

@export var name_color: Color = Color(0.84, 0.86, 0.94)
@export var level_color: Color = Color(0.80, 0.74, 0.55)
@export var health_color: Color = Color(0.80, 0.36, 0.45)
@export var armor_color: Color = Color(0.62, 0.70, 0.82)
@export var bar_back: Color = Color(0.16, 0.13, 0.22)

var other: Player
## Who is looking.
var viewer: Player


## Returns name and level.
func title_text() -> String:
	return "%s %d" % [other.username, other.progression.level]


## Returns the health as text, e.g. "96 / 120". Empty from further away.
func health_text() -> String:
	if viewer == null or viewer.global_position.distance_to(other.global_position) > NEAR:
		return ""
	return "%d / %d" % [BarValue.whole(other.stats.health, other.stats.total_max_health()), roundi(other.stats.total_max_health())]


func content_size() -> Vector2:
	if other == null:
		return Vector2.ZERO
	var lines: float = 28.0 if not health_text().is_empty() else 17.0
	var count: int = other.statuses.all().size()
	var width: float = maxf(maxf(PixelFont.width_of(title_text()), BAR.x), PixelFont.width_of(health_text()))
	return Vector2(maxf(width, StatusPips.width_of(count)) + 4.0, lines + _pips_height())


## Room for the statuses above the name.
func _pips_height() -> float:
	return StatusPips.height() + 2.0 if not other.statuses.all().is_empty() else 0.0


func can_flip() -> bool:
	return false


## No stem and no plate: it hovers above.
func picture_size() -> Vector2i:
	return _even(content_size())


func offset() -> Vector2:
	return Vector2(0.0, -picture_size().y * 0.5)


func _draw() -> void:
	if other != null:
		draw_content(Vector2(content_size().x * 0.5, 0.0).floor())


## [param top] is the middle of the upper edge.
func draw_content(top: Vector2) -> void:
	var running: Array[Statuses.Running] = other.statuses.all()
	if not running.is_empty():
		StatusPips.draw(self, running, top)
		top.y += _pips_height()
	var left: Vector2 = top + Vector2(-PixelFont.width_of(title_text()) * 0.5, 8.0)
	PixelFont.draw_outlined(self, left, other.username, name_color, outline_color)
	var level_at: Vector2 = left + Vector2(PixelFont.width_of(other.username + " "), 0.0)
	PixelFont.draw_outlined(self, level_at, str(other.progression.level), level_color, outline_color)
	var stats: Stats = other.stats
	var full: float = stats.total_max_health() + stats.total_max_armor()
	var bar: Rect2 = Rect2(top + Vector2(-BAR.x * 0.5, 13.0), BAR)
	var health: float = roundf(BAR.x * stats.health / full)
	draw_rect(bar.grow(1.0), bar_back)
	draw_rect(Rect2(bar.position, Vector2(health, BAR.y)), health_color)
	draw_rect(Rect2(bar.position + Vector2(health, 0.0), Vector2(roundf(BAR.x * stats.armor / full), BAR.y)), armor_color)
	var numbers: String = health_text()
	if not numbers.is_empty():
		PixelFont.draw_outlined(self, top + Vector2(-PixelFont.width_of(numbers) * 0.5, 25.0), numbers, name_color, outline_color)
