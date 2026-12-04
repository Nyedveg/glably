class_name ItemValues
extends Resource
## What stats are worth, so that items of the same slot and tier are equally good. One attribute point
## is worth about 5, like what it gives through [AttributeConfig]; one health or gloop is worth 1, one
## armor 2 (round 25: it took half a low character's health off a single item).
## Percentages are per whole (1.0 is 100%), so 600 means 6 points per percent.

const PATH: String = "res://resources/item_values.tres"

## Which part of some bonuses to count.
enum Part { ALL, FLAT, PERCENT }

static var _loaded: ItemValues

## Points per unit of each bonus. Bonuses that are missing are worth nothing.
@export var points: Dictionary[StringName, float] = {
	&"max_health": 1.0, &"max_gloop": 1.0, &"max_armor": 2.0,
	&"health_regen": 25.0, &"gloop_regen": 25.0,
	&"unarmed_damage": 3.0, &"flat_reduction": 20.0,
	&"critical_chance": 600.0, &"critical_damage": 100.0,
	&"move_speed": 250.0, &"dodge_chance": 250.0, &"magic_resistance": 250.0, &"physical_resistance": 250.0,
	&"attack_speed": 200.0, &"jump_height": 200.0, &"action_strength": 200.0, &"size": 200.0,
	&"armor_strength": 100.0, &"wall_jump_discount": 100.0, &"damage_dealt": 500.0,
	&"physical_damage": 150.0, &"magic_damage": 150.0,
	&"damage_reduction": 1000.0, &"drop_amount": 300.0, &"drop_quality": 300.0,
	&"healing_taken": 60.0, &"magic_lifesteal": 250.0, &"physical_lifesteal": 250.0,
	&"fight_damage": 120.0, &"wounded_damage": 80.0, &"status_guard": 300.0, &"status_duration": 150.0, &"lightness": 200.0, &"kill_regen": 10.0,
	&"added_physical": 5.0, &"added_fire": 5.0, &"added_poison": 5.0,
	&"spell_discount": 150.0, &"slow_fall": 120.0, &"effect_range": 150.0, &"status_resistance": 150.0,
}
## Bonuses whose negative side is a drawback (less healing received, less health): there, a value
## counts with its sign, so a drawback is worth negative points and buys more of the rest.
const DOWNSIDES: Array[StringName] = [&"healing_taken", &"max_health"]
## Points per attribute point.
@export var attribute_points: float = 5.0

@export_group("Gear score")
## Damage per second of a normal attack that counts as a plain F weapon, without attributes: the mean of
## the regular weapons of each hold at F (see [GearScore]).
@export var one_hand_dps: float = 14.6
@export var two_hand_dps: float = 13.6
## Relics and legendary items count this many times a regular item of their tier.
@export var relic_worth: float = 1.25
@export var legendary_worth: float = 1.5
## Pets count this many times: they are about half as common, and Gobshas never gives one.
@export var pet_worth: float = 2.0


## Returns the damage per second of a plain F weapon of a hold.
func reference_dps(two_handed: bool) -> float:
	return two_hand_dps if two_handed else one_hand_dps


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
			var value: float = bonuses.value_of(field)
			total += (value if field in DOWNSIDES else absf(value)) * points[field]
	if part != Part.PERCENT and bonuses.attributes != null:
		for kind: AttributeValues.Kind in AttributeValues.NAMES:
			total += absf(bonuses.attributes.get_value(kind)) * attribute_points
	return total
