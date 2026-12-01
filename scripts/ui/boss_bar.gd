class_name BossBar
extends Control
## The health of a boss that stands in the map, at the top middle of the screen: its name and a long bar.
## Every player in the map sees it, from its [Stats]. Hidden while no boss stands.

const BAR: Vector2 = Vector2(220.0, 6.0)
const TOP: float = 14.0

@export var back_color: Color = Color(0.08, 0.06, 0.14, 0.9)
@export var lost_color: Color = Color(0.3, 0.1, 0.14)
@export var health_color: Color = Color(0.86, 0.24, 0.3)
@export var name_color: Color = Color(0.98, 0.83, 0.42)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


## The boss whose bar shows: the first one standing in the map, or null.
func shown_boss() -> Enemy:
	for node: Node in get_tree().get_nodes_in_group(Records.BOSS_GROUP):
		var boss: Enemy = node as Enemy
		if boss != null and boss.is_inside_tree() and not boss.is_down():
			return boss
	return null


func _draw() -> void:
	var boss: Enemy = shown_boss()
	if boss == null:
		return
	var stats: Stats = Stats.find_in(boss)
	var share: float = clampf(stats.health / maxf(stats.total_max_health(), 1.0), 0.0, 1.0)
	var bar: Rect2 = Rect2(Vector2((size.x - BAR.x) * 0.5, TOP).floor(), BAR)
	PixelFont.draw_centered(self, Vector2(size.x * 0.5, TOP - 3.0).floor(), boss.record_name, name_color)
	draw_rect(bar.grow(1.0), back_color)
	draw_rect(bar, lost_color)
	draw_rect(Rect2(bar.position, Vector2(floorf(bar.size.x * share), bar.size.y)), health_color)
