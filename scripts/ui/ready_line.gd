class_name ReadyLine
extends Control
## At the top middle while someone in a game with friends is ready to go through a portal: where to, and how many of
## how many are ready, see [Party].

const TOP: float = 44.0

@export var goal_color: Color = Color(0.80, 0.62, 1.0)

var _shown: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## What it says now, or nothing.
static func text() -> String:
	var party: Party = NetSession.current.party if NetSession.current != null else null
	if party == null or party.goal.is_empty():
		return ""
	return "%s: %d of %d ready" % [party.goal, party.ready_count, party.needed]


func _process(_delta: float) -> void:
	if text() != _shown:
		_shown = text()
		queue_redraw()


func _draw() -> void:
	var left: float = floorf((size.x - PixelFont.width_of(_shown)) * 0.5)
	PixelFont.draw_outlined(self, Vector2(left, TOP), _shown, goal_color, TierMark.OUTLINE)
