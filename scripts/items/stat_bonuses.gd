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
	&"healing_taken": "%+d%% healing received",
	&"magic_lifesteal": "Heal %d%% of the magic damage you deal",
	&"physical_lifesteal": "Heal %d%% of the physical damage you deal",
	&"fight_damage": "Up to %+d%% physical damage, growing over 10 s of fighting",
	&"wounded_damage": "Up to %+d%% damage, the more health you are missing",
	&"status_guard": "%d%% less damage from an enemy for each status it carries",
	&"status_duration": "Statuses you give last %d%% longer",
	&"lightness": "%d%% less gravity: you jump higher and fly further",
	&"kill_regen": "After a kill, %+.1f health and gloop per second for 5 s",
	&"bleed_chance": "Physical hits: %d%% chance to cause bleeding",
	&"burn_chance": "Physical hits: %d%% chance to set burning",
	&"poison_chance": "Physical hits: %d%% chance to poison",
	&"added_physical": "Physical hits deal %+.1f more physical damage",
	&"added_fire": "Physical hits deal %+.1f fire damage too",
	&"added_poison": "Physical hits deal %+.1f poison damage too",
	&"spell_discount": "Spells cost %d%% less gloop",
	&"slow_fall": "You fall %d%% slower",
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
	&"healing_taken": "Healing received",
	&"magic_lifesteal": "Magic lifesteal",
	&"physical_lifesteal": "Physical lifesteal",
	&"fight_damage": "Damage in long fights",
	&"wounded_damage": "Damage when hurt",
	&"status_guard": "Guard from cursed foes",
	&"status_duration": "Longer statuses",
	&"lightness": "Less gravity",
	&"kill_regen": "Regen after a kill",
	&"bleed_chance": "Bleeding chance",
	&"burn_chance": "Burning chance",
	&"poison_chance": "Poison chance",
	&"added_physical": "Physical per hit",
	&"added_fire": "Fire per hit",
	&"added_poison": "Poison per hit",
	&"spell_discount": "Cheaper spells",
	&"slow_fall": "Slower falls",
	&"drop_amount": "More drops",
	&"drop_quality": "Better drops",
}
const PERCENT: Array[StringName] = [
	&"armor_strength", &"damage_reduction", &"physical_resistance", &"magic_resistance", &"dodge_chance", &"move_speed", &"attack_speed", &"jump_height",
	&"wall_jump_discount", &"action_strength", &"size", &"critical_chance", &"critical_damage", &"physical_damage", &"magic_damage", &"damage_dealt", &"damage_taken",
	&"healing_taken", &"magic_lifesteal", &"physical_lifesteal", &"fight_damage", &"wounded_damage", &"status_guard", &"status_duration", &"lightness",
	&"bleed_chance", &"burn_chance", &"poison_chance", &"spell_discount", &"slow_fall", &"drop_amount", &"drop_quality",
]
## What these do is said in a whole sentence on item cards (see [method sentence]), not as a name and
## a number: they are no plain stats.
const WRITTEN: Array[StringName] = [
	&"magic_lifesteal", &"physical_lifesteal", &"fight_damage", &"wounded_damage", &"status_guard", &"status_duration", &"lightness", &"kill_regen",
	&"bleed_chance", &"burn_chance", &"poison_chance", &"added_physical", &"added_fire", &"added_poison", &"spell_discount", &"slow_fall",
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
## Share added to every heal received (jellies, posts, statuses); negative heals less. Not regeneration.
@export_range(-1.0, 5.0, 0.01) var healing_taken: float = 0.0
## Share of the magic damage dealt that comes back as health, whatever [member healing_taken] says.
@export_range(0.0, 1.0, 0.01) var magic_lifesteal: float = 0.0
## The same for physical damage.
@export_range(0.0, 1.0, 0.01) var physical_lifesteal: float = 0.0
## Share added to physical damage dealt once in combat for [member Stats.fight_ramp_time], growing to it.
@export_range(0.0, 5.0, 0.01) var fight_damage: float = 0.0
## Share added to all damage dealt at no health left, less the more there is.
@export_range(0.0, 5.0, 0.01) var wounded_damage: float = 0.0
## Share of a hit ignored for every status its attacker carries, up to [member Stats.status_guard_cap].
@export_range(0.0, 1.0, 0.01) var status_guard: float = 0.0
## Share added to the time of every status the wearer gives (buffs and debuffs).
@export_range(0.0, 5.0, 0.01) var status_duration: float = 0.0
## Share taken off gravity, down to [member Stats.lightest]. Throws fly further, never shorter.
@export_range(0.0, 1.0, 0.01) var lightness: float = 0.0
## Health and gloop per second for [member Stats.feast_time] after a kill.
@export var kill_regen: float = 0.0
## Share taken off the gloop cost of spells, up to [member Stats.spell_discount_cap].
@export_range(0.0, 1.0, 0.01) var spell_discount: float = 0.0
## Share taken off gravity while falling and off the highest fall speed, down to [member Stats.lightest].
## Rising and throws are left alone.
@export_range(0.0, 1.0, 0.01) var slow_fall: float = 0.0

@export_group("Physical attacks")
## Chances that a physical attack's hit gives bleeding, burning or poison.
@export_range(0.0, 1.0, 0.01) var bleed_chance: float = 0.0
@export_range(0.0, 1.0, 0.01) var burn_chance: float = 0.0
@export_range(0.0, 1.0, 0.01) var poison_chance: float = 0.0
## Damage added to every hit of a physical attack: physical in the hit itself, fire and poison as a
## second hit that lands with it.
@export var added_physical: float = 0.0
@export var added_fire: float = 0.0
@export var added_poison: float = 0.0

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


## Returns one bonus as its line, e.g. "+5% move speed" or "Statuses you give last 15% longer".
static func sentence(field: StringName, value: float) -> String:
	var shown: float = value * 100.0 if field in PERCENT else value
	return LABELS[field] % (shown if LABELS[field].contains(".1f") else roundf(shown))


## Returns readable lines, one per bonus.
func describe() -> PackedStringArray:
	var lines: PackedStringArray = []
	for field: StringName in LABELS:
		var value: float = value_of(field)
		if not is_zero_approx(value):
			lines.append(sentence(field, value))
	if attributes != null:
		for kind: AttributeValues.Kind in AttributeValues.NAMES:
			var points: float = attributes.get_value(kind)
			if not is_zero_approx(points):
				lines.append("%s%s %s" % ["+" if points > 0.0 else "", AttributeValues.number(points, 1), AttributeValues.NAMES[kind]])
	return lines
