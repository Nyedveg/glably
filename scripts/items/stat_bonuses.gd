class_name StatBonuses
extends Resource
## Everything that can be added to a character's stats, by items or by attributes. Sums of
## these end up in [Stats].

## Text of each bonus within a sentence. Values of [constant PERCENT] are shares and shown as percent.
const LABELS: Dictionary[StringName, String] = {
	&"max_health": "%+d max health",
	&"max_armor": "%+d armor",
	&"armor_strength": "%+d%% armor strength",
	&"max_gloop": "%+d max gloop",
	&"health_regen": "%+.1f health per second",
	&"gloop_regen": "%+.1f gloop per second",
	&"damage_reduction": "%+d%% damage reduction",
	&"flat_reduction": "%+.1f flat damage reduction",
	&"physical_resistance": "%+d%% physical resistance",
	&"magic_resistance": "%+d%% magic resistance",
	&"dodge_chance": "%+d%% dodge chance",
	&"move_speed": "%+d%% move speed",
	&"attack_speed": "%+d%% attack speed",
	&"jump_height": "%+d%% jump height",
	&"wall_jump_discount": "%+d%% cheaper wall jumps",
	&"action_strength": "%+d%% class action",
	&"size": "%+d%% size and reach",
	&"unarmed_damage": "%+d unarmed damage",
	&"critical_chance": "%+d%% critical chance",
	&"critical_damage": "%+d%% critical damage",
	&"physical_damage": "%+d%% physical damage",
	&"magic_damage": "%+d%% magic damage",
	&"damage_dealt": "%+d%% damage dealt",
	&"damage_taken": "%+d%% damage taken",
	&"drop_amount": "%+d%% more drops",
	&"drop_quality": "%+d%% better drops",
}
## Name of each bonus, for lists.
const NAMES: Dictionary[StringName, String] = {
	&"max_health": "Health",
	&"max_armor": "Armor",
	&"armor_strength": "Armor strength",
	&"max_gloop": "Gloop",
	&"health_regen": "Health per second",
	&"gloop_regen": "Gloop per second",
	&"damage_reduction": "Damage reduction",
	&"flat_reduction": "Flat reduction",
	&"physical_resistance": "Physical resistance",
	&"magic_resistance": "Magic resistance",
	&"dodge_chance": "Dodge chance",
	&"move_speed": "Move speed",
	&"attack_speed": "Attack speed",
	&"jump_height": "Jump height",
	&"wall_jump_discount": "Cheaper wall jumps",
	&"action_strength": "Class action",
	&"size": "Size and reach",
	&"unarmed_damage": "Unarmed damage",
	&"critical_chance": "Critical chance",
	&"critical_damage": "Critical damage",
	&"physical_damage": "Physical damage",
	&"magic_damage": "Magic damage",
	&"damage_dealt": "Damage dealt",
	&"damage_taken": "Damage taken",
	&"drop_amount": "More drops",
	&"drop_quality": "Better drops",
}
const PERCENT: Array[StringName] = [
	&"armor_strength", &"damage_reduction", &"physical_resistance", &"magic_resistance", &"dodge_chance", &"move_speed", &"attack_speed", &"jump_height",
	&"wall_jump_discount", &"action_strength", &"size", &"critical_chance", &"critical_damage", &"physical_damage", &"magic_damage", &"damage_dealt", &"damage_taken",
	&"drop_amount", &"drop_quality",
]
## Rare and low: never on regular gear, only on set bonuses and artifacts.
const RESERVED: Array[StringName] = [&"damage_reduction", &"flat_reduction", &"drop_amount", &"drop_quality"]

@export_group("Vitals")
@export var max_health: float = 0.0
@export var max_gloop: float = 0.0
## Health per second.
@export var health_regen: float = 0.0
## Gloop per second.
@export var gloop_regen: float = 0.0

@export_group("Defence")
## Takes damage before health does.
@export var max_armor: float = 0.0
## Share added to the damage one point of armor takes.
@export_range(0.0, 5.0, 0.01) var armor_strength: float = 0.0
## Share of damage ignored, 0.02 is 2%. Reserved.
@export_range(0.0, 1.0, 0.01) var damage_reduction: float = 0.0
## Damage taken off every hit. Reserved.
@export var flat_reduction: float = 0.0
## Share of physical damage ignored.
@export_range(0.0, 1.0, 0.01) var physical_resistance: float = 0.0
## Share of magic damage ignored.
@export_range(0.0, 1.0, 0.01) var magic_resistance: float = 0.0
@export_range(0.0, 1.0, 0.01) var dodge_chance: float = 0.0

@export_group("Movement")
## Share added to walking speed, 0.05 is 5%.
@export_range(-1.0, 2.0, 0.01) var move_speed: float = 0.0
## Share added to the height of jumps and wall jumps.
@export_range(-1.0, 2.0, 0.01) var jump_height: float = 0.0
## Share taken off the gloop cost of wall jumps. 1 is free.
@export_range(0.0, 1.0, 0.05) var wall_jump_discount: float = 0.0
## Share added to the strength of the class action.
@export_range(-1.0, 5.0, 0.01) var action_strength: float = 0.0
## Share added to size and melee reach. Only looks and reach, never the collider.
@export_range(-0.9, 2.0, 0.01) var size: float = 0.0

@export_group("Offence")
@export var unarmed_damage: float = 0.0
## Share added to attack speed.
@export_range(-0.9, 5.0, 0.01) var attack_speed: float = 0.0
## Added to the chance of a critical hit, 0.05 is 5%.
@export_range(0.0, 1.0, 0.01) var critical_chance: float = 0.0
## Added to the damage of a critical hit, 0.25 is 25%.
@export_range(0.0, 5.0, 0.05) var critical_damage: float = 0.0
## Share added to physical damage dealt, 0.1 is 10%.
@export_range(-1.0, 5.0, 0.01) var physical_damage: float = 0.0
## Share added to magic damage dealt (fire, frost, lightning, arcane).
@export_range(-1.0, 5.0, 0.01) var magic_damage: float = 0.0

## Share added to all damage dealt. For statuses.
@export_range(-1.0, 5.0, 0.05) var damage_dealt: float = 0.0
## Share added to all damage taken. For statuses.
@export_range(-1.0, 5.0, 0.05) var damage_taken: float = 0.0

@export_group("Loot")
## Both are reserved.
@export_range(0.0, 10.0, 0.01) var drop_amount: float = 0.0
@export_range(0.0, 10.0, 0.01) var drop_quality: float = 0.0

@export_group("Attributes")
## Optional.
@export var attributes: AttributeValues


## Adds another set of bonuses to this one.
func add(other: StatBonuses) -> void:
	for field: StringName in LABELS:
		set(field, value_of(field) + other.value_of(field))
	if other.attributes != null:
		attributes = other.attributes.plus(attributes)


## Returns these multiplied by a factor, and percentages by another.
func scaled(factor: float, share_factor: float) -> StatBonuses:
	var result: StatBonuses = StatBonuses.new()
	for field: StringName in LABELS:
		result.set(field, value_of(field) * (share_factor if field in PERCENT else factor))
	# More than free is not possible.
	result.wall_jump_discount = clampf(result.wall_jump_discount, -1.0, 1.0)
	if attributes != null:
		result.attributes = attributes.scaled(factor)
	return result


## Returns only the percentages, or only everything else (attributes included).
func part(percent: bool) -> StatBonuses:
	var result: StatBonuses = StatBonuses.new()
	for field: StringName in LABELS:
		if (field in PERCENT) == percent:
			result.set(field, value_of(field))
	if not percent and attributes != null:
		result.attributes = attributes.scaled(1.0)
	return result


## Returns what changes from [param before] to these.
func minus(before: StatBonuses) -> StatBonuses:
	var result: StatBonuses = before.scaled(-1.0, -1.0)
	result.add(self)
	return result


## Returns one bonus by its name.
func value_of(field: StringName) -> float:
	var value: float = get(field)
	return value


## Returns the points of one attribute.
func attribute(kind: AttributeValues.Kind) -> float:
	return attributes.get_value(kind) if attributes != null else 0.0


## Returns a value as text, e.g. "+5%" or "28". Fields that are no bonus are attributes.
static func text_of(field: StringName, value: float, is_signed: bool) -> String:
	var text: String = ""
	if field in PERCENT:
		text = "%d%%" % roundi(value * 100.0)
	elif LABELS.has(field):
		text = "%.1f" % value if LABELS[field].contains(".1f") else str(roundi(value))
	else:
		text = AttributeValues.number(value, 1)
	return "+" + text if is_signed and value >= 0.0 else text


## Returns readable lines, one per bonus.
func describe() -> PackedStringArray:
	var lines: PackedStringArray = []
	for field: StringName in LABELS:
		var value: float = value_of(field)
		if not is_zero_approx(value):
			var shown: float = value * 100.0 if field in PERCENT else value
			lines.append(LABELS[field] % (shown if LABELS[field].contains(".1f") else roundf(shown)))
	if attributes != null:
		for kind: AttributeValues.Kind in AttributeValues.NAMES:
			var points: float = attributes.get_value(kind)
			if not is_zero_approx(points):
				lines.append("%s%s %s" % ["+" if points > 0.0 else "", AttributeValues.number(points, 1), AttributeValues.NAMES[kind]])
	return lines
