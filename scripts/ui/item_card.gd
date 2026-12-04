class_name ItemCard
extends RefCounted
## Everything the card of an item says, as seen by a player: what it is, what it gives, and what would
## change if it was worn. Only reads. [ItemCardView] draws it.


## One value.
class Row extends RefCounted:
	var icon: StringName = &""
	var label: String = ""
	var value: String = ""
	## How the value came about, e.g. "14 + 8".
	var note: String = ""
	## Difference to what is worn now, without a sign. Empty for none.
	var change: String = ""
	## 1 if the change is for the better, -1 for the worse.
	var direction: int = 0
	## Drawn large, with [member parts] beside it, like the damage of a weapon.
	var is_large: bool = false
	## Lines beside a large value: per attribute, the damage a point adds ("×0.45") and what the
	## wearer's points add now ("(+9)").
	var parts: Array[Row] = []


## What a button does.
class Move extends RefCounted:
	var buttons: Array[StringName] = []
	var title: String = ""
	var icon: StringName = &""
	var value: String = ""
	var gloop: float = 0.0
	## Gloop each second while it is held, like a tome's stream.
	var gloop_per_second: float = 0.0
	## Tier of the scroll it comes from. Null if it is the item's own.
	var tier: ItemQuality


## A part of the card with a title of its own, like one attack of a pet.
class Section extends RefCounted:
	var title: String = ""
	## Drawn instead of the title, if set.
	var move: Move
	var rows: Array[Row] = []


## One bonus of a set.
class SetLine extends RefCounted:
	var pieces: int = 0
	var text: String = ""
	var is_active: bool = false


const KIND_NAMES: Dictionary[ItemData.Kind, String] = {
	ItemData.Kind.ACCESSORY: "Accessory",
	ItemData.Kind.HAT: "Hat",
	ItemData.Kind.ARMOR: "Armor",
	ItemData.Kind.WEAPON: "Weapon",
	ItemData.Kind.SPECIAL: "Special",
	ItemData.Kind.HANDS: "Hands",
	ItemData.Kind.CONSUMABLE: "Consumable",
	ItemData.Kind.PET: "Pet",
}

var item: ItemInstance
## E.g. "Two-handed weapon, relic" or "Legendary accessory".
var kind_text: String = ""
var skin_text: String = ""
var is_rare_skin: bool = false
var rows: Array[Row] = []
var moves: Array[Move] = []
## Parts with a title of their own, after the buttons.
var sections: Array[Section] = []
## The long form of its abilities ([SpellDetails]), shown while the cast button is held.
var details: Array[Section] = []
## What a relic, an effect trinket or a special does.
var effect_lines: PackedStringArray = []
## Its [GearScore], shown last; 0 for consumables.
var gear_score: float = 0.0
## Statuses already listed, so two moves with the same one do not list it twice.
var _statuses_shown: Array[StatusData] = []
## Null if it belongs to none.
var item_set: ItemSet
var set_worn: int = 0
var set_lines: Array[SetLine] = []
## What else would change: bonuses of sets.
var other_changes: Array[Row] = []
## Who can wear it. Empty for everyone.
var class_text: String = ""
var is_usable: bool = true
var is_worn: bool = false
## What it would replace.
var replaced: Array[ItemInstance] = []

var _player: Player


## Collects the card of an item. It may belong to someone else.
static func of(shown: ItemInstance, player: Player) -> ItemCard:
	var card: ItemCard = ItemCard.new()
	card.item = shown
	card._player = player
	card._collect()
	return card


## Returns 1 if wearing an item of the bag would raise the wearer's gear score ([GearScore], as the Character
## page shows it), -1 if it would lower it, 0 if nothing changes or it cannot be compared: consumables, what is
## worn and what is for other classes.
static func upgrade_direction(shown: ItemInstance, player: Player) -> int:
	var inventory: Inventory = player.inventory
	if shown.data is ConsumableData or inventory.equipment.slot_of(shown) >= 0 or not shown.data.allows_class(inventory.character_class):
		return 0
	var after: Inventory.Preview = inventory.preview_wearing(shown)
	if after == null:
		return 0
	var change: float = after.gear_score - GearScore.of_equipment(inventory.equipment)
	# A tenth of a point less than the page would show does not count.
	return 0 if absf(change) < 0.05 else int(signf(change))


## Returns the row with a label, or null.
func row(label: String) -> Row:
	for found: Row in rows:
		if found.label == label:
			return found
	return null


func _collect() -> void:
	var inventory: Inventory = _player.inventory
	is_worn = inventory.equipment.slot_of(item) >= 0
	is_usable = item.data.allows_class(inventory.character_class)
	class_text = item.data.class_names()
	kind_text = _kind_text()
	skin_text = item.skin_title()
	is_rare_skin = not skin_text.is_empty() and item.data.skin.is_rare(item.version)
	if not is_worn and is_usable:
		replaced = inventory.replaced_by(item)
	if item.data is WeaponData:
		_collect_weapon(item.data as WeaponData)
	elif item.data is SpecialData:
		_collect_special(item.data as SpecialData)
	elif item.data is ConsumableData:
		_collect_consumable(item.data as ConsumableData)
	_collect_bonuses()
	if item.data.effect is PetEffect:
		_collect_pet(item.data.effect as PetEffect)
	if item.data.effect is CritStatusEffect:
		_collect_status((item.data.effect as CritStatusEffect).status)
	if item.data.effect != null:
		effect_lines.append_array(item.data.effect.describe(item.quality, _player.attributes.total))
	_collect_set()
	_collect_other_changes()
	gear_score = GearScore.of_item(item)
	details = SpellDetails.of(item, _player, moves)
	# A pet's attacks have it in lines of their own.


func _kind_text() -> String:
	var text: String = KIND_NAMES[item.data.kind]
	var weapon: WeaponData = item.data as WeaponData
	if weapon != null:
		text = "Shield" if weapon.style == WeaponData.Style.SHIELD else ("Two-handed weapon" if weapon.is_two_handed() else "One-handed weapon")
	var scroll: ConsumableData = item.data as ConsumableData
	if scroll != null and scroll.spell != null:
		text = "Cantrip" if scroll.keeps else "Scroll"
	var special: SpecialData = item.data as SpecialData
	if special != null and not special.subclass.is_empty():
		text += ", " + special.subclass
	match item.data.category:
		ItemData.Category.SET:
			text += ", set piece"
		ItemData.Category.RELIC:
			text += ", relic"
		ItemData.Category.LEGENDARY:
			text = "Legendary " + text.left(1).to_lower() + text.substr(1)
	return text


# --- Values ---

func _collect_bonuses() -> void:
	var own: StatBonuses = _bonuses_of(item)
	var before: StatBonuses = StatBonuses.new()
	for other: ItemInstance in replaced:
		before.add(_bonuses_of(other))
	var is_compared: bool = not is_worn and is_usable
	for field: StringName in StatBonuses.LABELS:
		if field in StatBonuses.WRITTEN:
			if not is_zero_approx(own.value_of(field)):
				effect_lines.append(StatBonuses.sentence(field, own.value_of(field)) + ".")
			continue
		_add_bonus(field, StatBonuses.NAMES[field], own.value_of(field), before.value_of(field), is_compared)
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		_add_bonus(StatIcon.of_attribute(kind), AttributeValues.NAMES[kind], own.attribute(kind), before.attribute(kind), is_compared)


func _bonuses_of(instance: ItemInstance) -> StatBonuses:
	var bonuses: StatBonuses = instance.bonuses()
	return bonuses if bonuses != null else StatBonuses.new()


func _add_bonus(field: StringName, label: String, value: float, before: float, is_compared: bool) -> void:
	if is_zero_approx(value) and is_zero_approx(before):
		return
	var new_row: Row = make_row(field, label, "-" if is_zero_approx(value) else StatBonuses.text_of(field, value, true))
	if is_compared:
		_set_change(new_row, StatBonuses.text_of(field, absf(value - before), false), value - before)
	rows.append(new_row)


func _collect_weapon(weapon: WeaponData) -> void:
	if weapon.style == WeaponData.Style.SHIELD:
		rows.append(make_row(&"shield", "Covers", "%d°" % roundi(weapon.block_arc)))
		rows.append(make_row(&"attack_speed", "Broken for", "%s s" % AttributeValues.number(weapon.break_cooldown, 1)))
		rows.append(make_row(&"damage", "Bash", AttributeValues.number(ClassActionRunner.bash_definition().damage * weapon.bash_ratio_for(item.quality), 1)))
		moves.append(_make_move([InputActions.ATTACK_ALT], "Block"))
		moves.append(_make_move(ClassActionRunner.bash_definition().command, ClassActionRunner.bash_definition().display_name))
		return
	var combat: CombatController = _player.combat
	var total: float = combat.shown_damage(weapon.primary, item)
	# Several shots at once, like pellets, show one shot and "x7"; comparisons count all of them.
	var count: int = weapon.primary.projectile_count if weapon.primary.projectile != null else 1
	var damage: Row = make_row(StatIcon.of_damage(weapon.primary.total_type()), "Damage", str(roundi(total)))
	damage.is_large = true
	if count > 1:
		damage.note = "x%d" % count
	damage.parts = _scaling_parts(weapon.primary, weapon.scaling)
	var bonus: float = _player.stats.lasting_factor(weapon.primary.total_type())
	if not is_equal_approx(bonus, 1.0):
		var field: StringName = &"magic_damage" if DamageType.is_magic(weapon.primary.total_type()) else &"physical_damage"
		damage.parts.append(make_row(field, StatBonuses.NAMES[field], "×%s" % AttributeValues.number(bonus, 2)))
	var speed: Row = make_row(&"attack_speed", "Attacks per second", "%.1f" % _speed_of(weapon))
	var other: ItemInstance = _replaced_weapon()
	if other != null:
		var other_attack: AttackData = (other.data as WeaponData).primary
		var other_count: int = other_attack.projectile_count if other_attack.projectile != null else 1
		var before: int = roundi(combat.shown_damage(other_attack, other)) * other_count
		var change: int = roundi(total) * count - before
		_set_change(damage, str(absi(change)), change)
		var faster: float = _speed_of(weapon) - _speed_of(other.data as WeaponData)
		_set_change(speed, "%.1f" % absf(faster), faster)
	rows.append(damage)
	rows.append(speed)
	rows.append(make_row(&"attack_speed", "Pace", WeaponData.PACE_NAMES[weapon.pace]))
	moves.append(_attack_move(InputActions.ATTACK, weapon.primary, weapon.primary.display_name, false))
	_add_traits(weapon.primary)
	if weapon.fallback != null:
		moves.append(_attack_move(InputActions.ATTACK, weapon.fallback, "%s, no gloop" % weapon.fallback.display_name, true))
		_add_traits(weapon.fallback)
	if weapon.style == WeaponData.Style.MELEE and weapon.special != null:
		moves.append(_attack_move(InputActions.ATTACK_ALT, weapon.special, weapon.special.display_name, true))
		_add_traits(weapon.special)
	else:
		moves.append(_make_move([InputActions.ATTACK_ALT], "Zoom"))


func _collect_consumable(consumable: ConsumableData) -> void:
	if consumable.spell != null:
		_collect_spell(consumable.spell)
		effect_lines.append("Cast from the hotbar. Never used up" if consumable.keeps else "Cast from the hotbar, then it is gone")
		return
	if not consumable.is_scrap:
		moves.append(_make_move([InputActions.CAST, InputActions.ATTACK], "Use it from the bag"))
	if consumable.health > 0.0:
		rows.append(make_row(&"max_health", "Health", "+%d" % roundi(consumable.health * consumable.factor_of(item.quality))))
	if consumable.gloop > 0.0:
		rows.append(make_row(&"max_gloop", "Gloop", "+%d" % roundi(consumable.gloop * consumable.factor_of(item.quality))))
	_collect_status(consumable.status, consumable.factor_of(item.quality))
	if consumable.is_ooze:
		var kind: AttributeValues.Kind = consumable.attribute
		var eaten: float = _player.attributes.oozes.get_value(kind)
		var most: float = _player.character_class.max_attributes.get_value(kind)
		rows.append(make_row(StatIcon.of_attribute(kind), AttributeValues.NAMES[kind], "+%d for good" % ConsumableData.points_of(item.quality)))
		rows.append(make_row(StatIcon.of_attribute(kind), "Eaten", "%d / %d" % [roundi(eaten), roundi(most)]))


## What a status gives, and for how long. [param duration_scale] for longer ones, e.g. of a larger jelly.
func _collect_status(status: StatusData, duration_scale: float = 1.0) -> void:
	if status == null or status in _statuses_shown:
		return
	_statuses_shown.append(status)
	if status.bonuses != null:
		for field: StringName in StatBonuses.LABELS:
			if not is_zero_approx(status.bonuses.value_of(field)):
				rows.append(make_row(field, StatBonuses.NAMES[field], StatBonuses.text_of(field, status.bonuses.value_of(field), true)))
		for kind: AttributeValues.Kind in AttributeValues.NAMES:
			if not is_zero_approx(status.bonuses.attribute(kind)):
				rows.append(make_row(StatIcon.of_attribute(kind), AttributeValues.NAMES[kind], StatBonuses.text_of(StatIcon.of_attribute(kind), status.bonuses.attribute(kind), true)))
	if status.damage > 0.0:
		rows.append(make_row(StatIcon.of_damage(status.damage_type), "Damage per second", AttributeValues.number(status.damage * item.quality.multiplier, 1)))
	if status.healing > 0.0:
		rows.append(make_row(&"health_regen", "Health per second", AttributeValues.number(status.healing * item.quality.multiplier, 1)))
	rows.append(make_row(&"attack_speed", "%s for" % status.display_name, "%s s" % AttributeValues.number(status.duration * duration_scale, 1)))


func _speed_of(weapon: WeaponData) -> float:
	return _player.stats.total_attack_speed() * weapon.hit_rate()


## One line per attribute an attack grows with: the damage a point adds at this tier and what the
## wearer's points add now. Together they make [method CombatController.scaling_damage].
func _scaling_parts(attack: AttackData, weapon_scaling: AttributeValues) -> Array[Row]:
	var attributes: AttributeValues = _player.attributes.total
	# What combat multiplies the attack's scaling by. The big number comes from combat itself.
	var factor: float = item.quality.multiplier * CombatController.damage_factor_of(item)
	var parts: Array[Row] = []
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		var per_point: float = attack.scaling_per_point(weapon_scaling, kind) * factor
		if not is_zero_approx(per_point):
			var part: Row = make_row(StatIcon.of_attribute(kind), AttributeValues.NAMES[kind], "×%s" % AttributeValues.number(per_point, 2))
			part.note = "(+%d)" % roundi(per_point * attributes.get_value(kind))
			parts.append(part)
	return parts


## The weapon with the most damage of those it replaces, or null.
func _replaced_weapon() -> ItemInstance:
	var best: ItemInstance = null
	var most: float = -1.0
	for other: ItemInstance in replaced:
		var weapon: WeaponData = other.data as WeaponData
		if weapon != null and weapon.primary != null:
			var damage: float = _player.combat.total_damage(weapon.primary, other)
			if damage > most:
				best = other
				most = damage
	return best


## What a status a pet gives its wearer does, in a part of the card.
func _add_given_status(section: Section, status: StatusData, quality: ItemQuality) -> void:
	section.rows.append(make_row(&"attack_speed", "You get %s for" % status.display_name, "%s s" % AttributeValues.number(status.duration, 1)))
	if status.bonuses != null:
		for field: StringName in StatBonuses.LABELS:
			var value: float = status.bonuses.value_of(field)
			if not is_zero_approx(value):
				section.rows.append(make_row(field, StatBonuses.NAMES[field], StatBonuses.text_of(field, value, true)))
	if status.healing > 0.0:
		section.rows.append(make_row(&"health_regen", "Health per second", AttributeValues.number(status.healing * quality.multiplier, 1)))


## Each attack of a pet in a part of its own: what it deals, how often or how likely, and what of the
## wearer it grows with.
func _collect_pet(pet: PetEffect) -> void:
	var attributes: AttributeValues = _player.attributes.total
	var quality: ItemQuality = item.quality
	var normal: Section = make_section("Normal: %s" % pet.attack_name)
	normal.rows.append(_damage_row(pet.damage_type, pet.damage * quality.multiplier, pet.damage_for(quality, attributes)))
	var speed: float = _player.stats.total_attack_speed()
	var rate: Row = make_row(&"attack_speed", "Rate", AttributeValues.number(pet.attack_rate * speed, 2))
	rate.note = "%s x %d%%" % [AttributeValues.number(pet.attack_rate, 1), roundi(speed * 100.0)]
	normal.rows.append(rate)
	normal.rows.append(make_row(&"size", "Reach", "%s m" % AttributeValues.number(pet.reach, 1)))
	_add_scaling(normal, pet.scaling, quality)
	sections.append(normal)
	var special: Section = make_section("Special: %s" % pet.special_name)
	if pet.special_status != null:
		_add_given_status(special, pet.special_status, quality)
	else:
		special.rows.append(_damage_row(pet.special_type, pet.special_damage * quality.multiplier, pet.special_damage_for(quality, attributes)))
	var viscosity: AttributeValues.Kind = AttributeValues.Kind.VISCOSITY
	var chance: Row = make_row(StatIcon.of_attribute(viscosity), "Chance", "%d%%" % roundi(pet.special_chance(attributes) * 100.0))
	chance.note = "%d %s" % [roundi(attributes.get_value(viscosity)), AttributeValues.NAMES[viscosity]]
	special.rows.append(chance)
	if pet.special_radius > 0.0:
		special.rows.append(make_row(&"size", "Hits around", "%s m" % AttributeValues.number(pet.special_radius, 1)))
	if pet.special_knockback > 0.0:
		special.rows.append(make_row(&"move_speed", "Throws", "%s m/s" % AttributeValues.number(pet.special_knockback, 1)))
	_add_scaling(special, pet.special_scaling, quality)
	sections.append(special)


## Damage, and how much of it comes from attributes.
func _damage_row(type: DamageType.Kind, base: float, total: float) -> Row:
	var damage: Row = make_row(StatIcon.of_damage(type), "Damage", str(roundi(total)))
	if roundi(total) != roundi(base):
		damage.note = "%d + %d" % [roundi(base), roundi(total) - roundi(base)]
	return damage


## Damage per point of each attribute, at this tier.
func _add_scaling(section: Section, scaling: AttributeValues, quality: ItemQuality) -> void:
	if scaling == null:
		return
	var mix: AttributeValues = scaling.scaled(quality.multiplier)
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		if not is_zero_approx(mix.get_value(kind)):
			section.rows.append(make_row(StatIcon.of_attribute(kind), "Per %s" % AttributeValues.NAMES[kind], AttributeValues.number(mix.get_value(kind), 2)))


# --- Buttons ---

func _attack_move(button: StringName, attack: AttackData, title: String, has_value: bool) -> Move:
	var move: Move = _make_move([button], title)
	move.gloop = attack.gloop_cost
	move.gloop_per_second = attack.gloop_per_second
	if has_value:
		move.icon = StatIcon.of_damage(attack.total_type())
		move.value = str(roundi(_player.combat.total_damage(attack, item)))
	return move


## Short lines without a button under an attack, for what else it does: hits several times, gives a
## status or chains (perhaps by chance), or must wait before the next. What the status gives is listed
## with the values.
func _add_traits(attack: AttackData) -> void:
	var chance: String = "" if attack.status_chance >= 1.0 else "%d%% chance: " % roundi(attack.status_chance * 100.0)
	var lines: PackedStringArray = []
	if attack.hits > 1:
		lines.append("Hits %d times" % attack.hits)
	if attack.status != null:
		lines.append(chance + attack.status.display_name)
	if attack.chain_count > 0:
		lines.append(chance + "chains to %d" % attack.chain_count)
	if attack.cooldown > 0.0:
		lines.append("Cooldown %s s" % AttributeValues.number(attack.cooldown, 1))
	for line: String in lines:
		moves.append(_make_move([], "  " + line))
	_collect_status(attack.status)


func _collect_special(special: SpecialData) -> void:
	for spell: Spell in special.moves:
		_collect_spell(spell)


## A move of the item: its command, what it says it does, and what its status and attack give.
func _collect_spell(spell: Spell) -> void:
	moves.append(_spell_move(spell, item))
	if not spell.description.is_empty():
		effect_lines.append(spell.description)
	var gives: StatusSpell = spell as StatusSpell
	if gives != null:
		_collect_status(gives.status, gives.duration_scale(item.quality))
		if gives.target != StatusSpell.Target.SELF:
			rows.append(make_row(&"size", "Reaches", "%s m" % AttributeValues.number(gives.reach, 1)))
	var primes: PrimeAttackSpell = spell as PrimeAttackSpell
	if primes != null:
		_collect_status(primes.attack.status)
		if primes.attack.projectile != null and primes.attack.projectile.zone != null:
			_collect_status(primes.attack.projectile.zone.status)


func _spell_move(spell: Spell, source: ItemInstance) -> Move:
	var move: Move = _make_move(spell.command, spell.display_name)
	move.gloop = spell.gloop_cost
	var primes: PrimeAttackSpell = spell as PrimeAttackSpell
	if primes != null:
		move.icon = StatIcon.of_damage(primes.attack.total_type())
		var amount: float = _player.combat.total_damage(primes.attack, source)
		move.value = str(roundi(amount)) if amount >= 1.0 else ""
	return move


# --- Sets ---

func _collect_set() -> void:
	item_set = ItemSetRegistry.find_for(item.data.id)
	if item_set == null:
		return
	var inventory: Inventory = _player.inventory
	set_worn = inventory.worn_pieces(item_set).size()
	var quality: ItemQuality = inventory.set_quality(item_set) if set_worn > 0 else item.quality
	for bonus: SetBonus in item_set.bonuses:
		for text: String in bonus.bonuses.scaled(quality.multiplier, quality.share_multiplier).describe():
			_add_set_line(bonus.pieces, text)
	if item_set.buff != null:
		_add_set_line(item_set.pieces.size(), item_set.buff.display_name)
		for text: String in item_set.buff.describe(quality, _player.attributes.total):
			_add_set_line(0, text)
			set_lines.back().is_active = set_worn >= item_set.pieces.size()
	if item_set.appearance != null:
		_add_set_line(item_set.pieces.size(), "Changes your looks")


## Without a number of pieces it goes on with the line before.
func _add_set_line(pieces: int, text: String) -> void:
	var line: SetLine = SetLine.new()
	line.pieces = pieces
	line.text = text
	line.is_active = pieces > 0 and set_worn >= pieces
	set_lines.append(line)


## What wearing it changes beyond the items themselves.
func _collect_other_changes() -> void:
	if is_worn or not is_usable:
		return
	var inventory: Inventory = _player.inventory
	var after: Inventory.Preview = inventory.preview_wearing(item)
	if after == null:
		return
	var rest: StatBonuses = after.bonuses.minus(inventory.total_bonuses())
	rest = rest.minus(_bonuses_of(item))
	for other: ItemInstance in replaced:
		rest.add(_bonuses_of(other))
	for field: StringName in StatBonuses.LABELS:
		var value: float = rest.value_of(field)
		if not is_zero_approx(value):
			var changed: Row = make_row(field, StatBonuses.NAMES[field], "")
			_set_change(changed, StatBonuses.text_of(field, absf(value), false), value)
			other_changes.append(changed)
	var buff_before: ItemEffect = _buff_of(inventory.complete_set())
	var buff_after: ItemEffect = _buff_of(after.complete_set)
	if buff_before != buff_after:
		for effect: ItemEffect in [buff_before, buff_after]:
			if effect != null:
				var changed: Row = make_row(&"action_strength", effect.display_name, "")
				_set_change(changed, "lost" if effect == buff_before else "gained", -1.0 if effect == buff_before else 1.0)
				other_changes.append(changed)


func _buff_of(worn_set: ItemSet) -> ItemEffect:
	return worn_set.buff if worn_set != null else null


# --- Helpers ---

## Makes a line of a card.
static func make_row(icon: StringName, label: String, value: String) -> Row:
	var made: Row = Row.new()
	made.icon = icon
	made.label = label
	made.value = value
	return made


## Makes a part of a card with a title.
static func make_section(title: String) -> Section:
	var made: Section = Section.new()
	made.title = title
	return made


func _make_move(buttons: Array[StringName], title: String) -> Move:
	var move: Move = Move.new()
	move.buttons = buttons
	move.title = title
	return move


## Sets a change, unless it is too small to be seen.
func _set_change(target: Row, text: String, amount: float) -> void:
	if is_zero_approx(amount) or text in ["0", "0.0", "0%"]:
		return
	target.change = text
	target.direction = 1 if amount > 0.0 else -1
