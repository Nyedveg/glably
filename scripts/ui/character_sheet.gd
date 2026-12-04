class_name CharacterSheet
extends RefCounted
## Current values of a character for the stats page, with the part that comes from gear, and what
## each one is made of for its tooltip.


## Names of the subtabs of the Attributes page, by group of [method rows].
const GROUP_NAMES: Dictionary[int, String] = {1: "Vitals", 2: "Defensive", 3: "Movement", 4: "Offensive"}


## One line. [member gear] is empty if nothing worn changes the value.
class Row extends RefCounted:
	var group: int = 0
	var icon: StringName = &""
	var label: String = ""
	var value: String = ""
	## Goes with the value, e.g. regeneration.
	var extra: String = ""
	var gear: String = ""
	## Attributes are drawn with a bar: share of the class maximum, -1 for none.
	var share: float = -1.0
	## What the tooltip is about: a bonus, or &"level", &"weapon_right", &"weapon_left", &"unarmed".
	var key: StringName = &""
	## For attribute rows, else -1.
	var kind: int = -1
	## Where it is drawn, set by [StatsPage].
	var top: float = 0.0


## One line of a tooltip. A total gets a line above it.
class Part extends RefCounted:
	var label: String = ""
	var value: String = ""
	## The number behind [member value], for checks. NAN for none.
	var amount: float = NAN
	var is_total: bool = false


## What a tooltip says.
class Tip extends RefCounted:
	var title: String = ""
	var parts: Array[Part] = []
	var text: String = ""

	func add(label: String, value: String, amount: float = NAN, is_total: bool = false) -> void:
		var line: Part = Part.new()
		line.label = label
		line.value = value
		line.amount = amount
		line.is_total = is_total
		parts.append(line)

	## Returns the part with a label, or null.
	func part(label: String) -> Part:
		for each: Part in parts:
			if each.label == label:
				return each
		return null


## Returns every line of the Attributes page, in order: the six attributes (group 0), then the
## groups of [constant GROUP_NAMES].
static func rows(player: Player) -> Array[Row]:
	var result: Array[Row] = []
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		result.append(_attribute_row(player, kind))
	_append_group(result, 1, _vital_rows(player))
	_append_group(result, 2, _defence_rows(player))
	_append_group(result, 3, _movement_rows(player))
	_append_group(result, 4, _offence_rows(player))
	return result


static func _append_group(result: Array[Row], group: int, more: Array[Row]) -> void:
	for row: Row in more:
		row.group = group
		result.append(row)


## Returns every line of the Stats page: level and what the character has done.
static func record_rows(player: Player) -> Array[Row]:
	var records: Records = player.records
	var damage: Row = _row(&"damage", "Damage dealt", str(roundi(records.damage_dealt)))
	damage.key = &"record_damage"
	var monsters: Row = _row(&"physical", "Monsters killed", str(records.monsters_killed))
	monsters.key = &"record_monsters"
	var bosses: Row = _row(&"spirit", "Bosses killed", str(records.bosses_killed))
	bosses.key = &"record_bosses"
	var metres: float = records.distance_walked
	var distance: Row = _row(&"move_speed", "Distance walked", "%d m" % roundi(metres) if metres < 1000.0 else "%.2f km" % (metres / 1000.0))
	distance.key = &"record_distance"
	var oozes: Row = _row(&"consumable", "Oozes eaten", "%d / %d" % [roundi(player.attributes.oozes.sum()), roundi(player.character_class.max_attributes.sum())])
	oozes.key = &"record_oozes"
	var renown: Row = _row(&"renown", "Renown", str(player.progression.renown))
	renown.key = &"record_renown"
	return [_level_row(player.progression), renown, damage, monsters, bosses, distance, oozes]


static func _level_row(progression: Progression) -> Row:
	var needed: float = progression.needed()
	var experience: String = "%d / %d xp" % [floori(progression.xp), roundi(needed)] if needed > 0.0 else "highest"
	var row: Row = _row(&"person", "Level %d" % progression.level, experience)
	row.key = &"level"
	return row


## Attributes from class and level as a share of what the class can reach.
static func _attribute_row(player: Player, kind: AttributeValues.Kind) -> Row:
	var attributes: Attributes = player.attributes
	var maximum: float = player.character_class.max_attributes.get_value(kind)
	var row: Row = _row(StatIcon.of_attribute(kind), AttributeValues.NAMES[kind], "%d / %d" % [roundi(attributes.own.get_value(kind)), roundi(maximum)])
	row.gear = _signed(StatIcon.of_attribute(kind), attributes.gear.get_value(kind))
	row.share = attributes.own.get_value(kind) / maxf(maximum, 1.0)
	row.kind = kind
	return row


static func _vital_rows(player: Player) -> Array[Row]:
	var stats: Stats = player.stats
	var gear: StatBonuses = player.inventory.total_bonuses()
	var health: Row = _bonus_row(&"max_health", "%d / %d" % [BarValue.whole(stats.health, stats.total_max_health()), roundi(stats.total_max_health())], gear)
	health.extra = "+%.1f/s" % stats.health_regen_rate()
	var armor: Row = _bonus_row(&"max_armor", "%d / %d" % [BarValue.whole(stats.armor, stats.total_max_armor()), roundi(stats.total_max_armor())], gear)
	armor.extra = "x%.2f" % stats.total_armor_strength()
	var gloop: Row = _bonus_row(&"max_gloop", "%d / %d" % [BarValue.whole(stats.gloop, stats.total_max_gloop()), roundi(stats.total_max_gloop())], gear)
	gloop.extra = "+%.1f/s" % stats.gloop_regen_rate()
	return [health, armor, gloop,
		_bonus_row(&"physical_lifesteal", _percent(stats.lifesteal_of(DamageType.Kind.PHYSICAL)), gear),
		_bonus_row(&"magic_lifesteal", _percent(stats.total_magic_lifesteal()), gear)]


static func _defence_rows(player: Player) -> Array[Row]:
	var stats: Stats = player.stats
	var gear: StatBonuses = player.inventory.total_bonuses()
	return [
		_bonus_row(&"damage_reduction", _percent(stats.total_damage_reduction()), gear),
		_bonus_row(&"flat_reduction", "%.1f" % stats.total_flat_reduction(), gear),
		_bonus_row(&"physical_resistance", _percent(stats.total_physical_resistance()), gear),
		_bonus_row(&"magic_resistance", _percent(stats.total_magic_resistance()), gear),
		_bonus_row(&"dodge_chance", _percent(stats.total_dodge_chance()), gear),
		_bonus_row(&"status_resistance", _percent(stats.bonus(&"status_resistance")), gear),
	]


static func _movement_rows(player: Player) -> Array[Row]:
	var stats: Stats = player.stats
	var gear: StatBonuses = player.inventory.total_bonuses()
	var action: Row = _bonus_row(&"action_strength", _percent(stats.total_action_strength()), gear)
	if player.action.action != null:
		action.label = player.action.action.display_name
	return [
		_bonus_row(&"move_speed", "%.1f m/s" % player.movement.motor.walk_speed(), gear),
		_bonus_row(&"jump_height", _percent(stats.total_jump_height()), gear),
		action,
		_bonus_row(&"effect_range", _percent(stats.total_effect_range()), gear),
		_bonus_row(&"size", _percent(stats.total_size()), gear),
	]


static func _offence_rows(player: Player) -> Array[Row]:
	var stats: Stats = player.stats
	var gear: StatBonuses = player.inventory.total_bonuses()
	var drops: Row = _bonus_row(&"drop_amount", "+" + _percent(stats.total_drop_amount()), gear)
	var better: Row = _bonus_row(&"drop_quality", "+" + _percent(stats.total_drop_quality()), gear)
	var unarmed: Row = _damage_row("Unarmed", player, player.combat.unarmed, null)
	unarmed.gear = _signed(&"unarmed_damage", gear.unarmed_damage)
	unarmed.key = &"unarmed"
	return [
		_weapon_row(player, "Right hand", CombatController.Hand.RIGHT),
		_weapon_row(player, "Left hand", CombatController.Hand.LEFT),
		unarmed,
		_bonus_row(&"attack_speed", _percent(stats.total_attack_speed()), gear),
		_bonus_row(&"physical_damage", _percent(stats.total_physical_damage()), gear),
		_bonus_row(&"magic_damage", _percent(stats.total_magic_damage()), gear),
		_bonus_row(&"critical_chance", _percent(stats.total_critical_chance()), gear),
		_bonus_row(&"critical_damage", _percent(stats.total_critical_damage()), gear),
		drops,
		better,
	]


static func _row(icon: StringName, label: String, value: String) -> Row:
	var row: Row = Row.new()
	row.icon = icon
	row.label = label
	row.value = value
	return row


static func _bonus_row(field: StringName, value: String, gear: StatBonuses) -> Row:
	var row: Row = _row(field, StatBonuses.NAMES[field], value)
	row.gear = _signed(field, gear.value_of(field))
	row.key = field
	return row


static func _signed(field: StringName, value: float) -> String:
	return "" if is_zero_approx(value) else StatBonuses.text_of(field, value, true)


static func _percent(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)


static func _weapon_row(player: Player, label: String, hand: CombatController.Hand) -> Row:
	var weapon: WeaponData = player.combat.weapon_in(hand)
	var row: Row = null
	if weapon == null:
		row = _row(&"damage", label, "-")
	elif weapon.primary == null:
		row = _row(&"shield", label, "blocks")
	else:
		row = _damage_row(label, player, weapon.primary, player.combat.item_in(hand))
	row.key = &"weapon_right" if hand == CombatController.Hand.RIGHT else &"weapon_left"
	return row


# --- Tooltips ---

## What a row is made of. Only worked out for the row under the mouse.
static func tip(player: Player, row: Row) -> Tip:
	if row.kind >= 0:
		return _attribute_tip(player, row.kind as AttributeValues.Kind)
	match row.key:
		&"level":
			return _level_tip(player)
		&"record_oozes":
			return _ooze_tip(player)
		&"record_damage", &"record_monsters", &"record_bosses", &"record_distance", &"record_renown":
			return _record_tip(row)
		&"weapon_right":
			return _weapon_tip(player, CombatController.Hand.RIGHT, row)
		&"weapon_left":
			return _weapon_tip(player, CombatController.Hand.LEFT, row)
		&"unarmed":
			return _unarmed_tip(player, row)
		&"move_speed":
			return _speed_tip(player, row)
	var result: Tip = _bonus_tip(player, row.key, row.label, row.value)
	match row.key:
		&"max_health":
			_add_section(player, result, &"health_regen", "Per second", "%.1f/s" % player.stats.health_regen_rate())
		&"max_gloop":
			_add_section(player, result, &"gloop_regen", "Per second", "%.1f/s" % player.stats.gloop_regen_rate())
		&"max_armor":
			_add_section(player, result, &"armor_strength", "Strength", "x%.2f" % player.stats.total_armor_strength())
			result.text = "Armor takes damage before health. It grows back after %d s without being hit or hitting." % roundi(player.stats.combat_time)
		&"status_resistance":
			result.text = "Harmful statuses on you end sooner: 50% makes 3 seconds last 2."
	return result


## Base, then every source, then the limit and the total.
static func _bonus_tip(player: Player, field: StringName, label: String, shown: String) -> Tip:
	var result: Tip = Tip.new()
	result.title = label
	_add_parts(player, result, field)
	result.add("Total", shown, NAN, true)
	var half: float = _half_of(player.stats, field)
	if not is_nan(half):
		var raw: float = 0.0
		for part: StatBonuses in player.bonus_sources().values():
			raw += part.value_of(field)
		result.add("Before the curve", StatBonuses.text_of(field, raw, false), raw)
		result.text = "The more there is, the less each part adds: %s before the curve gives 50%%." % StatBonuses.text_of(field, half, false)
	return result


## A second value of the same row, e.g. regeneration under health.
static func _add_section(player: Player, result: Tip, field: StringName, label: String, shown: String) -> void:
	result.add(label, "", NAN, true)
	_add_parts(player, result, field)
	result.add("Total", shown, NAN, true)


static func _add_parts(player: Player, result: Tip, field: StringName) -> void:
	var base: float = _base_of(player, field)
	if not is_zero_approx(base):
		result.add("Base", StatBonuses.text_of(field, base, false), base)
	var sources: Dictionary[String, StatBonuses] = player.bonus_sources()
	for source: String in sources:
		if source == "attributes":
			_add_attribute_parts(player, result, field)
			continue
		var value: float = sources[source].value_of(field)
		if not is_zero_approx(value):
			result.add("From " + source, StatBonuses.text_of(field, value, true), value)


## What each attribute adds, by its name. Attributes add up, so the parts sum to what all give.
static func _add_attribute_parts(player: Player, result: Tip, field: StringName) -> void:
	var config: AttributeConfig = player.attributes.config
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		var only: AttributeValues = AttributeValues.new()
		only.set_value(kind, player.attributes.total.get_value(kind))
		var value: float = config.bonuses_for(only).value_of(field)
		if field == &"size":
			# Its base is part of what attributes give.
			value -= config.base_size - 1.0
		if not is_zero_approx(value):
			result.add("From " + AttributeValues.NAMES[kind], StatBonuses.text_of(field, value, true), value)


## What a value is before anything adds to it.
static func _base_of(player: Player, field: StringName) -> float:
	var stats: Stats = player.stats
	match field:
		&"max_health":
			return stats.max_health
		&"health_regen":
			return stats.health_regen
		&"max_gloop":
			return stats.max_gloop
		&"gloop_regen":
			return stats.gloop_regen
		&"critical_chance":
			return stats.critical_chance
		&"critical_damage":
			return stats.critical_damage
		&"size":
			return player.attributes.config.base_size
		&"attack_speed", &"jump_height", &"action_strength", &"armor_strength", &"physical_damage", &"magic_damage":
			return 1.0
	return 0.0


## Returns what gives 50% of a stat with diminishing returns, or NAN for the others.
static func _half_of(stats: Stats, field: StringName) -> float:
	match field:
		&"damage_reduction":
			return stats.damage_reduction_half
		&"dodge_chance":
			return stats.dodge_half
		&"physical_resistance":
			return stats.physical_resistance_half
		&"magic_resistance":
			return stats.magic_resistance_half
	return NAN


static func _speed_tip(player: Player, row: Row) -> Tip:
	var result: Tip = Tip.new()
	result.title = row.label
	var base: float = player.movement.config.walk_speed
	result.add("Base", "%.1f m/s" % base, base)
	_add_parts(player, result, &"move_speed")
	result.add("Total", row.value, player.movement.motor.walk_speed(), true)
	return result


## What a record counts.
static func _record_tip(row: Row) -> Tip:
	var result: Tip = Tip.new()
	result.title = "%s: %s" % [row.label, row.value]
	match row.key:
		&"record_damage":
			result.text = "Health and armor taken from others by your hits, shots, spells, builds and poison."
		&"record_monsters":
			result.text = "Everything you finished off that is not a player or a boss."
		&"record_bosses":
			result.text = "Bosses you finished off, like the Novice Necromancer."
		&"record_distance":
			result.text = "Metres on the ground: walking, crouching and sliding."
		&"record_renown":
			result.text = "Past the highest level, experience still counts: each time it is as much as the last level took, renown grows by one."
	result.text += " The character loses it when it is gone for good."
	return result


## Oozes eaten of each attribute, and how many fit.
static func _ooze_tip(player: Player) -> Tip:
	var result: Tip = Tip.new()
	result.title = "Oozes eaten"
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		var eaten: float = player.attributes.oozes.get_value(kind)
		result.add(AttributeValues.NAMES[kind], "%d / %d" % [roundi(eaten), roundi(player.character_class.max_attributes.get_value(kind))], eaten)
	result.text = "Every ooze adds one point for good, up to what the class reaches at level %d. Bosses drop them, like the Novice Necromancer. The character loses them when it is gone for good." % player.attributes.config.max_level
	return result


static func _level_tip(player: Player) -> Tip:
	var progression: Progression = player.progression
	var config: AttributeConfig = player.attributes.config
	var result: Tip = Tip.new()
	result.title = "Level %d of %d" % [progression.level, config.max_level]
	if progression.is_highest():
		result.add("Renown", str(progression.renown), progression.renown)
		result.add("Experience", "%d / %d" % [floori(progression.xp), roundi(progression.needed())], progression.xp)
	else:
		result.add("Experience", "%d / %d" % [floori(progression.xp), roundi(progression.needed())], progression.xp)
		result.add("Next level adds", "", NAN, true)
		var step: float = config.growth(progression.level + 1) - config.growth(progression.level)
		for kind: AttributeValues.Kind in AttributeValues.NAMES:
			var gain: float = player.character_class.max_attributes.get_value(kind) * step
			if gain > 0.0:
				result.add(AttributeValues.NAMES[kind], "+" + AttributeValues.number(gain, 1), gain)
	result.text = "Enemies give experience. Being revived keeps it; a character that is gone starts again at level 1, without renown."
	return result


## What the points give this character now, and what grows with them.
static func _attribute_tip(player: Player, kind: AttributeValues.Kind) -> Tip:
	var attributes: Attributes = player.attributes
	var config: AttributeConfig = attributes.config
	var points: float = attributes.total.get_value(kind)
	var result: Tip = Tip.new()
	result.title = "%s %s" % [AttributeValues.NAMES[kind], AttributeValues.number(points, 1)]
	result.add("From class and level", AttributeValues.number(attributes.own.get_value(kind), 1), attributes.own.get_value(kind))
	var most: float = player.character_class.max_attributes.get_value(kind)
	result.add("From oozes", "%d of %d" % [roundi(attributes.oozes.get_value(kind)), roundi(most)], attributes.oozes.get_value(kind))
	if not is_zero_approx(attributes.gear.get_value(kind)):
		result.add("From gear and buffs", "%+.1f" % attributes.gear.get_value(kind), attributes.gear.get_value(kind))
	if player.progression.level < config.max_level:
		result.add("At level %d" % config.max_level, AttributeValues.number(player.character_class.max_attributes.get_value(kind), 1))
	result.add("Gives now", "", NAN, true)
	var only: AttributeValues = AttributeValues.new()
	only.set_value(kind, points)
	var gives: StatBonuses = config.bonuses_for(only)
	gives.size -= config.base_size - 1.0
	for field: StringName in StatBonuses.LABELS:
		var value: float = gives.value_of(field)
		if not is_zero_approx(value):
			var label: String = StatBonuses.NAMES[field]
			if field == &"action_strength" and player.action.action != null:
				label = player.action.action.display_name
			result.add(label, StatBonuses.text_of(field, value, true), value)
	for hand: CombatController.Hand in [CombatController.Hand.RIGHT, CombatController.Hand.LEFT]:
		var weapon: WeaponData = player.combat.weapon_in(hand)
		if weapon != null and weapon.primary != null:
			var item: ItemInstance = player.combat.item_in(hand)
			var extra: float = weapon.primary.scaling_damage(weapon.scaling, only) * item.quality.multiplier * weapon.damage_factor
			if extra > 0.0:
				result.add(item.title(), "+%d damage" % roundi(extra), extra)
	result.text = AttributeValues.DESCRIPTIONS[kind]
	match kind:
		AttributeValues.Kind.HARDNESS:
			result.text += " 200 points give 50% physical resistance, each further one less."
		AttributeValues.Kind.DEXTERITY:
			result.text += " 200 points give 50% dodge, each further one less."
		AttributeValues.Kind.MIGHT:
			result.text += " A hit always keeps %d%%." % roundi(player.stats.min_hit_share * 100.0)
		AttributeValues.Kind.ELASTICITY:
			result.text += " 200 points give 50% magic resistance, each further one less."
	return result


static func _weapon_tip(player: Player, hand: CombatController.Hand, row: Row) -> Tip:
	var result: Tip = Tip.new()
	result.title = row.label
	var weapon: WeaponData = player.combat.weapon_in(hand)
	if weapon == null:
		result.text = "Nothing in this hand."
		return result
	var item: ItemInstance = player.combat.item_in(hand)
	result.title = "%s: %s" % [row.label, item.title()]
	if weapon.primary == null:
		result.text = "Blocks with the right button."
		return result
	_add_damage_parts(player, result, weapon.primary, item)
	if weapon.scaling != null:
		var names: PackedStringArray = []
		for kind: AttributeValues.Kind in AttributeValues.NAMES:
			if weapon.scaling.get_value(kind) > 0.0:
				names.append(AttributeValues.NAMES[kind])
		result.text = "Grows with %s." % ", ".join(names)
	return result


static func _unarmed_tip(player: Player, row: Row) -> Tip:
	var result: Tip = Tip.new()
	result.title = row.label
	_add_damage_parts(player, result, player.combat.unarmed, null)
	return result


## Base, tier, gear and attributes of an attack, and the total.
static func _add_damage_parts(player: Player, result: Tip, attack: AttackData, item: ItemInstance) -> void:
	var base: float = attack.total_damage() * CombatController.damage_factor_of(item)
	result.add("Base", str(roundi(base)), base)
	if item != null and item.quality.multiplier != 1.0:
		var tier: float = base * (item.quality.multiplier - 1.0)
		result.add("From tier", "+%d" % roundi(tier), tier)
	var gear: float = player.combat.base_damage(attack, item) - base * (item.quality.multiplier if item != null else 1.0)
	if not is_zero_approx(gear):
		result.add("From gear", "%+d" % roundi(gear), gear)
	var scaled: float = player.combat.scaling_damage(attack, item)
	if not is_zero_approx(scaled):
		result.add("From attributes", "+%d" % roundi(scaled), scaled)
	var bonus: float = player.combat.shown_damage(attack, item) - player.combat.total_damage(attack, item)
	if not is_zero_approx(bonus):
		result.add("From damage bonuses", "%+d" % roundi(bonus), bonus)
	result.add("Total", str(roundi(player.combat.shown_damage(attack, item))), player.combat.shown_damage(attack, item), true)


## The damage and, if it scales, its parts.
static func _damage_row(label: String, player: Player, attack: AttackData, weapon: ItemInstance) -> Row:
	var bonus: float = player.stats.lasting_factor(attack.total_type())
	var base: float = player.combat.base_damage(attack, weapon) * bonus
	var extra: float = player.combat.scaling_damage(attack, weapon) * bonus
	var row: Row = _row(StatIcon.of_damage(attack.total_type()), label, str(roundi(base + extra)))
	if not is_zero_approx(extra):
		row.extra = "%d + %d" % [roundi(base), roundi(extra)]
	return row
