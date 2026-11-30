class_name ItemValues
extends Resource
## What stats are worth, so that items of the same slot and tier are equally good. One attribute point
## is worth about 5, like what it gives through [AttributeConfig]; one health or gloop is worth 1.
## Percentages are per whole (1.0 is 100%), so 600 means 6 points per percent.

const PATH: String = "res://resources/item_values.tres"

## Which part of some bonuses to count.
enum Part { ALL, FLAT, PERCENT }

static var _loaded: ItemValues

## Points per unit of each bonus. Bonuses that are missing are worth nothing.
@export var points: Dictionary[StringName, float] = {
	&"max_health": 1.0, &"max_gloop": 1.0, &"max_armor": 1.0,
	&"health_regen": 25.0, &"gloop_regen": 25.0,
	&"unarmed_damage": 3.0, &"flat_reduction": 20.0,
	&"critical_chance": 600.0, &"critical_damage": 100.0,
	&"move_speed": 250.0, &"dodge_chance": 250.0, &"magic_resistance": 250.0, &"physical_resistance": 250.0,
	&"attack_speed": 200.0, &"jump_height": 200.0, &"action_strength": 200.0, &"size": 200.0,
	&"armor_strength": 100.0, &"wall_jump_discount": 100.0, &"damage_dealt": 500.0,
	&"physical_damage": 150.0, &"magic_damage": 150.0,
	&"damage_reduction": 1000.0, &"drop_amount": 300.0, &"drop_quality": 300.0,
}
## Points per attribute point.
@export var attribute_points: float = 5.0


## Returns the values every item uses.
static func get_values() -> ItemValues:
	if _loaded == null:
		_loaded = load(PATH) as ItemValues
	return _loaded


## Returns what bonuses are worth. Attributes count as flat.
func points_of(bonuses: StatBonuses, part: Part = Part.ALL) -> float:
	if bonuses == null:
		return 0.0
	var total: float = 0.0
	for field: StringName in points:
		var is_percent: bool = field in StatBonuses.PERCENT
		if part == Part.ALL or (part == Part.PERCENT) == is_percent:
			total += absf(bonuses.value_of(field)) * points[field]
	if part != Part.PERCENT and bonuses.attributes != null:
		for kind: AttributeValues.Kind in AttributeValues.NAMES:
			total += absf(bonuses.attributes.get_value(kind)) * attribute_points
	return total
