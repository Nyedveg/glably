class_name GearScore
extends RefCounted
## How well geared: an item's raw worth, 100 being a plain F item of its slot, and a character's, the
## mean of its ten gear slots (an empty one counts 0). Items are made on a value budget (see
## [ItemValues]), so a regular item of any tier scores about 100 times the tier's value.
## - Stats count by their points, against the points of one of the item's own lines (each is written
##   as its slot's budget at F).
## - A weapon's primary is its damage: the normal attack's damage per second, without attributes,
##   against [member ItemValues.reference_dps] of its hold.
## - Anything else that is the primary (an effect trinket's effect, a special's moves, a shield's block)
##   counts as one line of its tier, times [member ItemData.effect_worth].
## - Relics count [member ItemValues.relic_worth] times a regular item of their tier, and legendary items
##   [member ItemValues.legendary_worth] times: they have something beyond their budget.
## - Pets count [member ItemValues.pet_worth] times: they are rarer, and cannot be combined.
## So it is arbitrary in the end, but every item is measured the same way.

const SLOTS: Array[Equipment.Slot] = [
	Equipment.Slot.ACCESSORY_1, Equipment.Slot.ACCESSORY_2, Equipment.Slot.ACCESSORY_3, Equipment.Slot.HAT,
	Equipment.Slot.ARMOR, Equipment.Slot.WEAPON_RIGHT, Equipment.Slot.WEAPON_LEFT, Equipment.Slot.SPECIAL,
	Equipment.Slot.HANDS, Equipment.Slot.PET,
]


## Returns an item's score; 0 for consumables, which are no gear.
static func of_item(item: ItemInstance) -> float:
	var data: ItemData = item.data
	if data is ConsumableData:
		return 0.0
	var values: ItemValues = ItemValues.get_values()
	var budget: float = values.points_of(data.bonuses if data.bonuses != null else data.secondary)
	var worth: float = values.points_of(item.bonuses()) / budget if budget > 0.0 else 0.0
	var weapon: WeaponData = data as WeaponData
	if weapon != null and weapon.style != WeaponData.Style.SHIELD and weapon.primary != null:
		worth += base_dps(item) / values.reference_dps(weapon.is_two_handed())
	elif data.bonuses == null:
		# Its primary is no stat: an effect, moves, a block.
		worth += data.effect_worth * item.quality.multiplier
	return worth * 100.0 * _factor_of(data, values)


static func _factor_of(data: ItemData, values: ItemValues) -> float:
	var factor: float = values.pet_worth if data.kind == ItemData.Kind.PET else 1.0
	match data.category:
		ItemData.Category.RELIC:
			factor *= values.relic_worth
		ItemData.Category.LEGENDARY:
			factor *= values.legendary_worth
	return factor


## Returns the damage per second of a weapon's normal attack at its tier, without the wearer.
static func base_dps(item: ItemInstance) -> float:
	var weapon: WeaponData = item.data as WeaponData
	if weapon == null or weapon.primary == null:
		return 0.0
	var count: int = weapon.primary.projectile_count if weapon.primary.projectile != null else 1
	return weapon.primary.total_damage() * item.quality.multiplier * CombatController.damage_factor_of(item) * count * weapon.hit_rate()


## Returns the score of what is worn: the mean of [constant SLOTS]. A two-handed weapon fills both hands.
static func of_equipment(equipment: Equipment) -> float:
	var total: float = 0.0
	for slot: Equipment.Slot in SLOTS:
		var item: ItemInstance = equipment.get_item(slot)
		if item == null and slot == Equipment.Slot.WEAPON_LEFT and equipment.is_two_handed():
			item = equipment.get_item(Equipment.Slot.WEAPON_RIGHT)
		total += of_item(item) if item != null else 0.0
	return total / SLOTS.size()


## Returns the score of what a saved character wears.
static func of_save(save: CharacterSave) -> float:
	var equipment: Equipment = Equipment.new()
	equipment.restore(save.worn)
	return of_equipment(equipment)


## Returns the tier a score reaches: the best whose regular items score at most 3% above it.
static func tier_of(score: float) -> ItemQuality:
	var reached: ItemQuality = ItemQuality.lowest()
	for quality: ItemQuality in ItemQuality.all():
		if score >= quality.value * 100.0 * 0.97:
			reached = quality
	return reached
