class_name BuffList
extends Control
## Names of the buffs that complete sets give, and of the statuses, with the time that is left.

const LINE: float = 13.0

@export var back_color: Color = Color(0.09, 0.07, 0.16)
@export var text_color: Color = Color(0.98, 0.83, 0.42)
@export var good_color: Color = Color(0.70, 0.95, 0.55)
@export var bad_color: Color = Color(1.0, 0.55, 0.50)

var _player: Player
var _had_any: bool = false


## Follows a player.
func bind(player: Player) -> void:
	_player = player


## Returns what is shown.
func names() -> PackedStringArray:
	var result: PackedStringArray = []
	if _player != null:
		for effect: ItemEffect in _player.effects.buffs():
			result.append(effect.display_name)
		for entry: Statuses.Running in _player.statuses.all():
			result.append(entry.status.display_name)
	return result


func _process(_delta: float) -> void:
	var has_any: bool = not names().is_empty()
	if has_any or _had_any:
		queue_redraw()
	_had_any = has_any


func _draw() -> void:
	var y: float = 0.0
	for effect: ItemEffect in _player.effects.buffs() if _player != null else ([] as Array[ItemEffect]):
		_draw_entry(y, effect.display_name, text_color, 0.0, &"action_strength")
		y += LINE
	for entry: Statuses.Running in _player.statuses.all() if _player != null else ([] as Array[Statuses.Running]):
		var title: String = entry.status.display_name + (" x%d" % entry.stacks if entry.stacks > 1 else "")
		_draw_entry(y, title, good_color if entry.status.is_good else bad_color, entry.time_left / maxf(entry.duration, 0.01), StatusPips.icon_of(entry.status))
		y += LINE


## [param share] of its time is left. 0 for things without one.
func _draw_entry(y: float, title: String, color: Color, share: float, icon: StringName) -> void:
	var width: float = PixelFont.width_of(title) + 18.0
	draw_rect(Rect2(0.0, y, width, LINE - 2.0), back_color)
	draw_rect(Rect2(0.0, y + LINE - 3.0, width * share, 1.0), color)
	StatIcon.draw_in(self, icon, Vector2(4.0, y + 2.0), color)
	PixelFont.draw(self, Vector2(14.0, y + 8.0), title, color)
