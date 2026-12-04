class_name ConsumableData
extends ItemData
## Something that is used up. Consumables have no tier but a size: two tiers make one size, whose
## colours already come in pairs. Each takes a cell of its own; they do not stack. A larger jelly
## gives more, a larger ooze more points. Scrolls and cantrips are the exception: they hold a
## [member spell], keep their tier, which scales it, and have no size. Letters (scrap) are never used: the
## Blacksmith melts gear into them and takes them to raise gear (see [Merchant]).

## By size. The regular size has no name.
const SIZE_NAMES: Array[String] = ["Small", "", "Large", "XL", "XXL", "Refined", "Pure"]
## How large the model of each size is.
const SIZE_SCALES: Array[float] = [0.75, 0.88, 1.0, 1.12, 1.25, 1.25, 1.25]
const BAND: Material = preload("res://resources/materials/brass.tres")
const GLOW: Material = preload("res://resources/materials/bead.tres")

## How many lie on top of each other in one cell or slot: one for most, so every jelly carried takes
## room (stacks made them hard to balance). The warp stone stacks.
@export_range(1, 99) var max_stack: int = 1
## Always the same, whatever it drops at: no tier and no size, and never better (the warp stone).
@export var rankless: bool = false

@export_group("Use")
## Health and gloop given at once, for the smallest size.
@export var health: float = 0.0
@export var gloop: float = 0.0
## Optional.
@export var status: StatusData

@export_group("Spell")
## Cast with its command while it is in the hotbar, by any class; its key does not use it. One copy is
## used up per cast, unless [member keeps] or the worn special [member SpecialData.keeps_scrolls].
@export var spell: Spell
## A cantrip: never used up, it only costs gloop.
@export var keeps: bool = false

@export_group("Warp")
## Takes whoever uses it to this map, like a warp stone to Glably's Estate. Not needed there.
@export_file("*.tscn") var warp_to: String = ""

@export_group("Scrap")
## A letter: only for the Blacksmith, never used and never moved into the hotbar on its own. A tiered one
## keeps the tier it was melted from and is that tier's letter; only equal tiers stack.
@export var is_scrap: bool = false
## The letter of one without a tier, e.g. "Ω". Empty for the tier's own.
@export var letter: String = ""
## What its letter is cut from.
@export var letter_material: Material

@export_group("Ooze")
## Raises an attribute for good (until the character is gone), up to what the class reaches at the
## highest level: one point for Small, one more for every size above. What does not fit is lost.
@export var is_ooze: bool = false
@export var attribute: AttributeValues.Kind = AttributeValues.Kind.HARDNESS


## Returns false if using it now would be a waste.
func is_useful(player: Player) -> bool:
	if is_scrap:
		return false
	var stats: Stats = player.stats
	var heals: bool = health > 0.0 and stats.health < stats.total_max_health()
	var fills: bool = gloop > 0.0 and stats.gloop < stats.total_max_gloop()
	var grows: bool = is_ooze and player.attributes.ooze_room(attribute) >= 1.0
	return heals or fills or status != null or grows or (not warp_to.is_empty() and map_of(player) != warp_to)


## Gives everything it has. Larger sizes heal and fill more, and their statuses last longer.
func use(player: Player, quality: ItemQuality) -> void:
	var factor: float = factor_of(quality)
	player.stats.heal(health * factor)
	player.stats.add_gloop(gloop * factor)
	if status != null:
		player.statuses.apply(status, player, 1.0, null, factor)
	if is_ooze and player.attributes.eat_ooze(attribute, points_of(quality)):
		player.refresh_stats()
	if not warp_to.is_empty():
		player.warp_requested.emit(warp_to)


## The scene file of the map a player is in: the map holds the [GameShell], which holds the player.
static func map_of(player: Player) -> String:
	var shell: Node = player.get_parent()
	return shell.get_parent().scene_file_path if shell != null and shell.get_parent() != null else ""


## Returns the size a tier makes, 0 for Small.
static func size_of(quality: ItemQuality) -> int:
	return mini(floori(quality.rank / 2.0), SIZE_NAMES.size() - 1)


## Returns the tier a size drops as: the lower of its two.
static func tier_of_size(size: int) -> ItemQuality:
	return ItemQuality.all()[clampi(size, 0, SIZE_NAMES.size() - 1) * 2]


## How much a size gives, relative to Small: the value of its lower tier. For oozes, their points.
func factor_of(quality: ItemQuality) -> float:
	return float(points_of(quality)) if is_ooze else tier_of_size(size_of(quality)).value


## Attribute points an ooze of this tier gives: 1 for Small, 7 for Pure.
static func points_of(quality: ItemQuality) -> int:
	return size_of(quality) + 1


## The tier of the smallest ooze that holds this many points; more than Pure holds are cut.
static func tier_of_points(points: int) -> ItemQuality:
	return tier_of_size(points - 1)


## Returns false for scrolls, cantrips and letters, which keep their tier instead, and for rankless ones.
func has_size() -> bool:
	return spell == null and warp_to.is_empty() and not rankless and not is_scrap


## Returns the name of a copy, e.g. "XL Red Jelly" or "C Letter".
func name_of(quality: ItemQuality) -> String:
	if is_scrap and not rankless:
		return "%s %s" % [quality.label, display_name]
	if not has_size():
		return display_name
	var size: String = SIZE_NAMES[size_of(quality)]
	return display_name if size.is_empty() else "%s %s" % [size, display_name]


## Gives a model the look of a size: larger, and a band for Refined and Pure, a glowing bead for Pure.
## A letter's model is cut here: the letter of its tier, or its own.
func dress(built: Node3D, quality: ItemQuality) -> void:
	if is_scrap:
		LetterModel.cut(built, letter if not letter.is_empty() else LetterModel.glyph_of(quality), letter_material)
		return
	if not has_size():
		return
	var size: int = size_of(quality)
	built.scale = Vector3.ONE * SIZE_SCALES[size]
	if size >= 5:
		var band: MeshInstance3D = MeshInstance3D.new()
		var ring: TorusMesh = TorusMesh.new()
		ring.inner_radius = 0.135
		ring.outer_radius = 0.17
		ring.rings = 12
		ring.ring_segments = 4
		ring.material = BAND
		band.mesh = ring
		band.position = Vector3(0.0, -0.02, 0.0)
		built.add_child(band)
	if size >= 6:
		var bead: MeshInstance3D = MeshInstance3D.new()
		var ball: SphereMesh = SphereMesh.new()
		ball.radius = 0.05
		ball.height = 0.1
		ball.radial_segments = 8
		ball.rings = 4
		ball.material = GLOW
		bead.mesh = ball
		bead.position = Vector3(0.0, 0.19, 0.0)
		built.add_child(bead)
