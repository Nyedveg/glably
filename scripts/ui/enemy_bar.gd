class_name EnemyBar
extends WorldPanelContent
## Above an enemy: a bar of health and armor, and over it the statuses it carries with the time they
## have left. No plate. Shown while it is hurt or carries a status, and always for
## bosses and familiars (in green). Only reads.

const BAR: Vector2 = Vector2(36.0, 3.0)
const BOSS_BAR: Vector2 = Vector2(64.0, 4.0)

@export var health_color: Color = Color(0.86, 0.32, 0.36)
## For a player's familiar, which always shows its bar.
@export var friend_color: Color = Color(0.45, 0.90, 0.50)
@export var armor_color: Color = Color(0.62, 0.70, 0.82)
@export var bar_back: Color = Color(0.16, 0.13, 0.22)

## What it belongs to, with a [Stats] and perhaps a [Statuses] as direct children.
var target: Node3D
var stats: Stats
var statuses: Statuses


## Shows the bar of a target. Returns null if it has no [Stats].
static func of(new_target: Node3D) -> EnemyBar:
	var found: Stats = Stats.find_in(new_target)
	if found == null:
		return null
	var bar: EnemyBar = EnemyBar.new()
	bar.target = new_target
	bar.stats = found
	for child: Node in new_target.get_children():
		if child is Statuses:
			bar.statuses = child as Statuses
	return bar


## Returns true if there is something worth showing.
func is_shown() -> bool:
	if not is_instance_valid(target) or stats.is_dead():
		return false
	return is_boss() or target is Familiar or stats.health < stats.total_max_health() or not running().is_empty()


func is_boss() -> bool:
	return target.is_in_group(Records.BOSS_GROUP)


## The statuses with their time left.
func running() -> Array[Statuses.Running]:
	return statuses.all() if statuses != null else ([] as Array[Statuses.Running])


func content_size() -> Vector2:
	var bar: Vector2 = BOSS_BAR if is_boss() else BAR
	var count: int = running().size()
	var pips: float = StatusPips.height() + 2.0 if count > 0 else 0.0
	return Vector2(maxf(bar.x, StatusPips.width_of(count)) + 2.0, pips + bar.y + 2.0)


func can_flip() -> bool:
	return false


## No stem and no plate: it hovers above.
func picture_size() -> Vector2i:
	return _even(content_size())


func offset() -> Vector2:
	return Vector2(0.0, -picture_size().y * 0.5)


func _draw() -> void:
	if stats == null:
		return
	var middle: float = floorf(content_size().x * 0.5)
	var found: Array[Statuses.Running] = running()
	var top: float = 1.0
	if not found.is_empty():
		StatusPips.draw(self, found, Vector2(middle, top))
		top += StatusPips.height() + 2.0
	var bar: Vector2 = BOSS_BAR if is_boss() else BAR
	var full: float = maxf(stats.total_max_health() + stats.total_max_armor(), 1.0)
	var box: Rect2 = Rect2(Vector2(middle - bar.x * 0.5, top), bar)
	var health: float = roundf(bar.x * stats.health / full)
	draw_rect(box.grow(1.0), outline_color)
	draw_rect(box, bar_back)
	draw_rect(Rect2(box.position, Vector2(health, bar.y)), friend_color if target is Familiar else health_color)
	draw_rect(Rect2(box.position + Vector2(health, 0.0), Vector2(roundf(bar.x * stats.armor / full), bar.y)), armor_color)
