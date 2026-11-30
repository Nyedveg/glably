class_name ConsumableData
extends ItemData
## Something that is used up. Consumables have no tier but a size: two tiers make one size, whose
## colours already come in pairs. Each takes a cell of its own; they do not stack. A larger jelly
## gives more, a larger ooze more points. Scrolls and cantrips are the exception: they hold a
## [member spell], keep their tier, which scales it, and have no size.

## How many lie on top of each other: one, so every consumable carried takes room (stacks made them
## hard to balance). Above one, equal ones of the same size would stack again.
const MAX_STACK: int = 1
## What a stack held in older save files, which come back as that many single ones.
const OLD_STACK: int = 6
## By size. The regular size has no name.
const SIZE_NAMES: Array[String] = ["Small", "", "Large", "XL", "XXL", "Refined", "Pure"]
## How large the model of each size is.
const SIZE_SCALES: Array[float] = [0.75, 0.88, 1.0, 1.12, 1.25, 1.25, 1.25]
const BAND: Material = preload("res://resources/materials/brass.tres")
const GLOW: Material = preload("res://resources/materials/bead.tres")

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

@export_group("Ooze")
## Raises an attribute for good (until the character is gone), up to what the class reaches at the
## highest level: one point for Small, one more for every size above. What does not fit is lost.
@export var is_ooze: bool = false
@export var attribute: AttributeValues.Kind = AttributeValues.Kind.HARDNESS


## Returns false if using it now would be a waste.
func is_useful(player: Player) -> bool:
	var stats: Stats = player.stats
	var heals: bool = health > 0.0 and stats.health < stats.total_max_health()
	var fills: bool = gloop > 0.0 and stats.gloop < stats.total_max_gloop()
	var grows: bool = is_ooze and player.attributes.ooze_room(attribute) >= 1.0
	return heals or fills or status != null or grows


## Gives everything it has. Larger sizes heal and fill more, and their statuses last longer.
func use(player: Player, quality: ItemQuality) -> void:
	var factor: float = factor_of(quality)
	player.stats.heal(health * factor)
	player.stats.add_gloop(gloop * factor)
	if status != null:
		player.statuses.apply(status, player, 1.0, null, factor)
	if is_ooze and player.attributes.eat_ooze(attribute, points_of(quality)):
		player.refresh_stats()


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


## Returns false for scrolls and cantrips, which keep their tier instead.
func has_size() -> bool:
	return spell == null


## Returns the name of a copy, e.g. "XL Red Jelly".
func name_of(quality: ItemQuality) -> String:
	if not has_size():
		return display_name
	var size: String = SIZE_NAMES[size_of(quality)]
	return display_name if size.is_empty() else "%s %s" % [size, display_name]


## Gives a model the look of a size: larger, and a band for Refined and Pure, a glowing bead for Pure.
func dress(built: Node3D, quality: ItemQuality) -> void:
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
