class_name Attributes
extends Node
## The attributes of one character: class and level, oozes eaten, and gear.

signal changed

@export var config: AttributeConfig

## From class and level.
var own: AttributeValues = AttributeValues.new()
## Points from oozes. Each at most what the class reaches at the highest level. Lost with the
## character.
var oozes: AttributeValues = AttributeValues.new()
## From gear alone.
var gear: AttributeValues = AttributeValues.new()
## Everything together.
var total: AttributeValues = AttributeValues.new()

var _class: CharacterClass


## Works everything out anew. [param worn] may be null.
func refresh(character_class: CharacterClass, level: int, worn: AttributeValues) -> void:
	_class = character_class
	own = character_class.max_attributes.scaled(config.growth(level))
	gear = AttributeValues.new().plus(worn)
	total = own.plus(oozes).plus(gear)
	changed.emit()


## How many more oozes of an attribute the character can eat.
func ooze_room(kind: AttributeValues.Kind) -> float:
	return maxf(_class.max_attributes.get_value(kind) - oozes.get_value(kind), 0.0) if _class != null else 0.0


## Adds as many of [param points] as there is room for; the rest is lost. Returns false if there was
## no room at all. Refresh the stats afterwards.
func eat_ooze(kind: AttributeValues.Kind, points: int = 1) -> bool:
	var eaten: float = minf(float(points), floorf(ooze_room(kind)))
	if eaten < 1.0:
		return false
	oozes.set_value(kind, oozes.get_value(kind) + eaten)
	return true


## Eats every ooze the class has room for, for testing.
func fill_oozes() -> void:
	if _class != null:
		for kind: AttributeValues.Kind in AttributeValues.NAMES:
			oozes.set_value(kind, _class.max_attributes.get_value(kind))


## Forgets all oozes, for a new character.
func clear_oozes() -> void:
	oozes = AttributeValues.new()


## Returns everything the attributes give.
func bonuses() -> StatBonuses:
	return config.bonuses_for(total)
