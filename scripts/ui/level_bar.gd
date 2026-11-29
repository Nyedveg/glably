class_name LevelBar
extends Control
## Thin straight line of experience along the top of the hotbar, from the first slot to the last, with
## the level in its middle. At the highest level it fills towards the next point of renown, shown
## beside the level.

## Points of the line, so a share of it can be taken.
const STEPS: int = 32
const WIDTH: float = 3.0
## Above the top of the slots.
const RISE: float = 5.0

@export var slot_bar: SlotBar
@export var xp_color: Color = Color(0.98, 0.80, 0.36)
@export var full_color: Color = Color(1.0, 0.92, 0.65)
@export var back_color: Color = Color(0.09, 0.07, 0.16)
@export var text_color: Color = Color(1.0, 0.95, 0.80)

var xp: BarValue = BarValue.new()

var _level: int = 1
var _renown: int = 0
var _is_highest: bool = false
var _ends: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]


## Connects to [param progression] and shows its current values.
func bind(progression: Progression) -> void:
	progression.xp_changed.connect(_on_xp_changed.bind(progression))
	progression.renown_changed.connect(_on_renown_changed)
	_renown = progression.renown
	_on_xp_changed(progression.xp, progression.needed(), progression)


func _process(delta: float) -> void:
	var ends: Array[Vector2] = _line_ends()
	if xp.process(delta) or ends != _ends:
		_ends = ends
		queue_redraw()


## Returns the line up to a share of its length.
func line_to(share: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for i: int in STEPS + 1:
		points.append(_ends[0].lerp(_ends[1], share * i / STEPS))
	return points


## Where the level is drawn: the middle of the line.
func level_middle() -> Vector2:
	return _ends[0].lerp(_ends[1], 0.5)


## Height of the bottom of the level's text: the bottom edge of the line.
func level_baseline() -> float:
	return floorf(level_middle().y + (WIDTH + 2.0) * 0.5)


## Where the line begins and ends: over the first slot and the last.
func _line_ends() -> Array[Vector2]:
	if slot_bar == null:
		return [Vector2.ZERO, Vector2.ZERO]
	var span: Vector2 = slot_bar.slots_span()
	var y: float = slot_bar.slots_top() - RISE
	return [Vector2(span.x, y), Vector2(span.y, y)]


func _on_xp_changed(current: float, needed: float, progression: Progression) -> void:
	if progression.level != _level:
		xp.flash = 1.0
		# The bar starts anew, so nothing was lost.
		xp.ghost = 0.0
		xp.fill = 0.0
	_level = progression.level
	_is_highest = progression.is_highest()
	xp.set_value(current, maxf(needed, 1.0))
	queue_redraw()


func _on_renown_changed(renown: int) -> void:
	if renown > _renown:
		xp.flash = 1.0
		xp.ghost = 0.0
		xp.fill = 0.0
	_renown = renown
	queue_redraw()


func _draw() -> void:
	# No slots to stand over, as beside the open inventory, which shows the level itself.
	if _ends[1].x - _ends[0].x < 1.0:
		return
	draw_polyline(line_to(1.0), back_color.lerp(full_color, xp.flash), WIDTH + 2.0)
	if xp.fill > 0.002:
		draw_polyline(line_to(xp.fill), full_color if _is_highest else xp_color, WIDTH)
	# The level stands in the middle of the line, on its bottom edge, the renown beside it.
	var level: String = str(_level)
	var width: float = PixelFont.width_of(level, PixelFont.SIZE * 2)
	var middle: Vector2 = level_middle()
	var baseline: float = level_baseline()
	PixelFont.draw_outlined(self, Vector2(middle.x - width * 0.5, baseline).floor(), level, text_color, back_color, PixelFont.SIZE * 2)
	if _is_highest and _renown > 0:
		var corner: Vector2 = Vector2(middle.x + width * 0.5 + 4.0, baseline - PixelFont.ASCENT).floor()
		StatIcon.draw_in(self, &"renown", corner, xp_color)
		PixelFont.draw_outlined(self, Vector2(corner.x + 9.0, baseline).floor(), str(_renown), xp_color, back_color)
