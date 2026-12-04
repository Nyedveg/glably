class_name DownedDisplay
extends Control
## Middle of the screen while the player is down: the seconds left, how far a revive has got, and
## that holding interact gives up. Also shows the bar while the player helps someone up.

@export var back_color: Color = Color(0.10, 0.09, 0.18, 0.85)
@export var fill_color: Color = Color(0.55, 0.95, 0.60)
@export var warn_color: Color = Color(1.0, 0.45, 0.45)

var _player: Player


## Follows a player.
func bind(player: Player) -> void:
	_player = player


func _process(_delta: float) -> void:
	var helped: Player = _helped()
	visible = _player != null and not _player.is_gone and (_player.is_downed() or helped != null)
	if visible:
		queue_redraw()


## Whoever this player is helping up now, or null.
func _helped() -> Player:
	var other: Player = _player.interactor.partner() if _player != null else null
	return other if other != null and other.is_downed() and not other.is_gone and other.revive_progress > 0.0 else null


func _draw() -> void:
	var middle: float = size.x * 0.5
	if _player.is_downed():
		var text: String = "Giving up  %d s" % ceili(_player.down_left) if _player.is_giving_up else "Down  %d s" % ceili(_player.down_left)
		PixelFont.draw_centered(self, Vector2(middle, 10.0), text, warn_color, 16)
		_key_line(24.0, "An ally can hold ", " on you")
		_bar(36.0, _player.revive_progress / _player.revive_time)
		_key_line(52.0, "Hold ", " to give up")
	elif _helped() != null:
		var other: Player = _helped()
		PixelFont.draw_centered(self, Vector2(middle, 24.0), "Reviving %s" % other.username, ItemCardView.LABEL)
		_bar(36.0, other.revive_progress / other.revive_time)


## A line with the interact key in it, in the middle.
func _key_line(baseline: float, before: String, after: String) -> void:
	var width: float = PixelFont.width_of(before) + CommandArrows.key_width(InputActions.INTERACT) + PixelFont.width_of(after)
	var left: float = size.x * 0.5 - width * 0.5
	PixelFont.draw(self, Vector2(left, baseline), before, ItemCardView.LABEL)
	left += PixelFont.width_of(before)
	left += CommandArrows.draw_key(self, InputActions.INTERACT, Vector2(left, baseline - 3.0), ItemCardView.ARROWS)
	PixelFont.draw(self, Vector2(left, baseline), after, ItemCardView.LABEL)


func _bar(top: float, share: float) -> void:
	var rect: Rect2 = Rect2(size.x * 0.5 - 50.0, top, 100.0, 5.0)
	draw_rect(rect, back_color)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * clampf(share, 0.0, 1.0), rect.size.y)), fill_color)
