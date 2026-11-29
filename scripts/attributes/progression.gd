class_name Progression
extends Node
## Level and experience of one character. At the highest level experience keeps counting: every
## [method AttributeConfig.renown_cost] of it is one point of renown, until the character is gone.

signal level_changed(level: int)
## Experience within the level, or towards the next renown, and how much that needs.
signal xp_changed(xp: float, needed: float)
signal renown_changed(renown: int)

@export var config: AttributeConfig

var level: int = 1
## Experience within the current level, or towards the next renown at the highest level.
var xp: float = 0.0
## Points past the highest level. Never lost, except with the character.
var renown: int = 0

var _queued_level: int = 0


## Processes one tick.
func step() -> void:
	if _queued_level > 0:
		var wanted: int = _queued_level
		_queued_level = 0
		_change(wanted, 0.0)


## Gives experience. Beyond the highest level it counts towards renown.
func add_xp(amount: float) -> void:
	if amount <= 0.0:
		return
	var new_level: int = level
	var rest: float = xp + amount
	while new_level < config.max_level and rest >= config.xp_for_level(new_level):
		rest -= config.xp_for_level(new_level)
		new_level += 1
	var gained: int = 0
	if new_level >= config.max_level and config.renown_cost() > 0.0:
		gained = floori(rest / config.renown_cost())
		rest -= gained * config.renown_cost()
	if gained > 0:
		renown += gained
		renown_changed.emit(renown)
	_change(new_level, rest)


## Asks for a level, for testing. Applied in the next tick.
func queue_level(wanted: int) -> void:
	_queued_level = clampi(wanted, 1, config.max_level)


## Returns the experience needed to leave the current level, or for the next renown at the highest.
func needed() -> float:
	return config.xp_for_level(level) if level < config.max_level else config.renown_cost()


## Returns true at the highest level.
func is_highest() -> bool:
	return level >= config.max_level


## Back to level 1 without experience or renown, for a new character.
func reset() -> void:
	_queued_level = 0
	if renown != 0:
		renown = 0
		renown_changed.emit(renown)
	_change(1, 0.0)


## Takes on the level, experience and renown of a saved character, kept within what they can be.
func restore(saved_level: int, saved_xp: float, saved_renown: int) -> void:
	_queued_level = 0
	var new_level: int = clampi(saved_level, 1, config.max_level)
	var is_highest_level: bool = new_level >= config.max_level
	var cap: float = config.renown_cost() if is_highest_level else config.xp_for_level(new_level)
	renown = maxi(saved_renown, 0) if is_highest_level else 0
	renown_changed.emit(renown)
	_change(new_level, clampf(saved_xp, 0.0, cap))


## Returns the Progression that is a direct child of [param node], or null.
static func find_in(node: Node) -> Progression:
	for child: Node in node.get_children():
		if child is Progression:
			return child as Progression
	return null


func _change(new_level: int, new_xp: float) -> void:
	var has_new_level: bool = new_level != level
	level = new_level
	xp = new_xp
	if has_new_level:
		level_changed.emit(level)
	xp_changed.emit(xp, needed())
