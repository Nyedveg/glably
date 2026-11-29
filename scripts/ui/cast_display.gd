class_name CastDisplay
extends Control
## In casting mode a panel slides up from the bottom: every special with its arrows and its cost. Arrows
## light up as they are entered, and what letting go would perform stands out. Afterwards the name of
## what was cast.

const LINE: float = 15.0
const PADDING: float = 6.0
const ARROW_SIZE: float = 10.0
const ARROW_GAP: float = 3.0
const WIDTH: float = 210.0

@export var panel_color: Color = Color(0.10, 0.08, 0.18, 0.94)
@export var edge_color: Color = Color(0.42, 0.40, 0.62)
@export var match_color: Color = Color(0.30, 0.33, 0.58)
@export var text_color: Color = Color(0.95, 0.96, 1.0)
@export var faint_color: Color = Color(0.62, 0.62, 0.80)
@export var arrow_color: Color = Color(0.50, 0.56, 0.72)
@export var lit_color: Color = Color(0.98, 0.83, 0.42)
@export var lacking_color: Color = Color(1.0, 0.45, 0.45)
## Seconds to slide in or out.
@export var slide_time: float = 0.12
## Seconds a spell name stays.
@export var name_time: float = 0.8

## 0 is below the screen, 1 is fully shown.
var openness: float = 0.0

var _casting: CastController
var _stats: Stats
var _spell_name: String = ""
var _name_left: float = 0.0


## Follows a player.
func bind(player: Player) -> void:
	_casting = player.casting
	_stats = player.stats
	_casting.spell_cast.connect(_on_spell_cast)


## How many of a spell's arrows have been entered: the longest end of what was entered that the spell
## begins with.
static func progress_of(spell: Spell, tokens: Array[InputRecord]) -> int:
	for length: int in range(mini(spell.command.size(), tokens.size()), 0, -1):
		var start: int = tokens.size() - length
		var fits: bool = true
		for i: int in length:
			fits = fits and tokens[start + i].action == spell.command[i]
		if fits:
			return length
	return 0


## Area of the panel when it is fully shown.
func panel_rect() -> Rect2:
	var lines: int = maxi(_casting.spells.size(), 1) if _casting != null else 1
	var box: Vector2 = Vector2(WIDTH, lines * LINE + PADDING * 2.0)
	return Rect2(Vector2((size.x - box.x) * 0.5, size.y - box.y - 2.0).floor(), box)


func _process(delta: float) -> void:
	if _casting == null:
		return
	openness = move_toward(openness, 1.0 if _casting.is_casting else 0.0, delta / slide_time)
	_name_left = maxf(_name_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if _name_left > 0.0:
		PixelFont.draw_outlined(self, Vector2((size.x - PixelFont.width_of(_spell_name, 16)) * 0.5, size.y - 46.0), _spell_name, lit_color, panel_color, 16)
	if openness <= 0.0:
		return
	var box: Rect2 = panel_rect()
	box.position.y += (box.size.y + 8.0) * (1.0 - openness)
	draw_rect(box, panel_color)
	draw_rect(box, edge_color, false, 1.0)
	if _casting.spells.is_empty():
		PixelFont.draw_centered(self, box.position + Vector2(box.size.x * 0.5, PADDING + 10.0), "Nothing to cast", faint_color)
		return
	var chosen: Spell = _casting.current_match()
	for i: int in _casting.spells.size():
		_draw_spell(_casting.spells[i], Rect2(box.position + Vector2(PADDING, PADDING + i * LINE), Vector2(box.size.x - PADDING * 2.0, LINE)), _casting.spells[i] == chosen)


func _draw_spell(spell: Spell, row: Rect2, is_chosen: bool) -> void:
	if is_chosen:
		draw_rect(row.grow_individual(3.0, 0.0, 3.0, 0.0), match_color)
	var baseline: Vector2 = row.position + Vector2(0.0, 11.0)
	StatIcon.draw_in(self, spell.icon, baseline - Vector2(0.0, 7.0), lit_color if is_chosen else text_color)
	PixelFont.draw(self, baseline + Vector2(11.0, 0.0), spell.display_name, text_color)
	var entered: int = progress_of(spell, _casting.tokens)
	var at: Vector2 = row.position + Vector2(112.0, LINE * 0.5)
	for i: int in spell.command.size():
		CommandArrows.draw_token(self, spell.command[i], at + Vector2(i * (ARROW_SIZE + ARROW_GAP), 0.0), ARROW_SIZE, lit_color if i < entered else arrow_color)
	var color: Color = StatIcon.GLOOP if _stats.gloop >= spell.gloop_cost else lacking_color
	PixelFont.draw_right(self, baseline + Vector2(row.size.x, 0.0), str(roundi(spell.gloop_cost)), color)
	StatIcon.draw_in(self, &"max_gloop", baseline + Vector2(row.size.x - PixelFont.width_of(str(roundi(spell.gloop_cost))) - 9.0, -7.0), color)


func _on_spell_cast(spell: Spell) -> void:
	_spell_name = spell.display_name
	_name_left = name_time
