class_name ItemData
extends Resource
## Definition of an item. Shared by all copies; a copy someone owns is an [ItemInstance].

enum Kind { ACCESSORY, HAT, ARMOR, WEAPON, SPECIAL, HANDS, CONSUMABLE, PET }

## Where it comes from and how it is shown. See [ItemFrame]. Nothing to do with the tier.
enum Category {
	## Dropped by anything.
	REGULAR,
	## Part of an [ItemSet].
	SET,
	## From bosses and events, with an [member effect] and usually a [member skin].
	ARTIFACT,
	## A boss's own, at its [member boss_tier] only; a swirling frame.
	BOSS,
}

## Rank of the best tier gear other than accessories drops at (S), until it has its SS+ looks; see
## [method top_rank].
const GEAR_TOP_RANK: int = 6

## Sizes in bag cells (columns x rows) each kind may have.
const ALLOWED_SIZES: Dictionary[Kind, Array] = {
	Kind.ACCESSORY: [Vector2i(1, 1)],
	Kind.HAT: [Vector2i(2, 2)],
	Kind.ARMOR: [Vector2i(2, 2), Vector2i(2, 3)],
	Kind.WEAPON: [Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3), Vector2i(2, 2)],
	Kind.SPECIAL: [Vector2i(1, 1)],
	Kind.HANDS: [Vector2i(1, 1)],
	Kind.CONSUMABLE: [Vector2i(1, 1)],
	Kind.PET: [Vector2i(3, 3)],
}

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var kind: Kind = Kind.ACCESSORY
@export var category: Category = Category.REGULAR
## For a boss's own item: the one tier it ever exists at, whatever drops or makes it.
@export var boss_tier: ItemQuality
@export var grid_size: Vector2i = Vector2i.ONE
## Classes that can wear it, the only limit there is. Empty for everyone.
@export var classes: Array[StringName] = []
## Optional bonuses while equipped, in three lines: the primary from F, the secondary from C, the
## tertiary from S. Each is written as what the item's whole value at F would buy of it; the tier says
## how much of each there is (see [ItemQuality]). Weapons and specials have their damage or effect as
## primary and only the other two.
@export var bonuses: StatBonuses
@export var secondary: StatBonuses
@export var tertiary: StatBonuses
## Optional. Changes how something works while equipped. The tier never changes it.
@export var effect: ItemEffect

@export_group("Looks")
## Shown on the ground, in icons and (except armor and specials) on the player. Weapons point
## along -Z with the grip at the origin.
@export var model: PackedScene
## Rotation of the model in its icon, in degrees.
@export var icon_rotation: Vector3 = Vector3.ZERO
## Optional. Every copy gets its own piece of this pattern.
@export var skin: ArtifactSkin


## Returns the rank of the best tier this item drops at or is combined to: S for gear, except accessories
## and consumables, which go up to Void+. The creative menu and the tests may still make any tier.
func top_rank() -> int:
	if kind == Kind.ACCESSORY or kind == Kind.CONSUMABLE:
		return ItemQuality.all().size() - 1
	return GEAR_TOP_RANK


## Returns true if the size is allowed for this kind of item.
func has_valid_size() -> bool:
	return grid_size in ALLOWED_SIZES[kind]


## Returns the bonuses of a copy of a tier, or null if it has none. Percentages grow no faster than
## [member ItemQuality.share_multiplier]; what they lose goes into the flat stats of the first line that
## has some, so the item keeps its value. Below C there is no such line for an item whose primary is a
## percentage, and the little it loses there is lost.
func bonuses_at(quality: ItemQuality) -> StatBonuses:
	var lines: Array[StatBonuses] = [bonuses, secondary, tertiary]
	var factors: Array[float] = [quality.multiplier, quality.secondary, quality.tertiary]
	if lines.all(func(line: StatBonuses) -> bool: return line == null):
		return null
	var values: ItemValues = ItemValues.get_values()
	var total: StatBonuses = StatBonuses.new()
	var lost: float = 0.0
	for i: int in lines.size():
		if lines[i] == null or factors[i] <= 0.0:
			continue
		var percent_factor: float = minf(factors[i], quality.share_multiplier)
		total.add(lines[i].scaled(factors[i], percent_factor))
		lost += values.points_of(lines[i], ItemValues.Part.PERCENT) * (factors[i] - percent_factor)
	if lost <= 0.0:
		return total
	for i: int in lines.size():
		var flat_points: float = values.points_of(lines[i], ItemValues.Part.FLAT)
		if lines[i] != null and factors[i] > 0.0 and flat_points > 0.0:
			total.add(lines[i].part(false).scaled(lost / flat_points, 0.0))
			break
	return total


## Returns true if a class can wear it.
func allows_class(character_class: StringName) -> bool:
	return classes.is_empty() or character_class in classes


## Returns the names of the classes that can wear it, e.g. "Tank, Ranger". Empty for everyone.
func class_names() -> String:
	var names: PackedStringArray = []
	for class_id: StringName in classes:
		var character_class: CharacterClass = ClassRegistry.find(class_id)
		names.append(character_class.display_name if character_class != null else String(class_id).capitalize())
	return ", ".join(names)
