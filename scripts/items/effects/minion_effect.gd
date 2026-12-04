class_name MinionEffect
extends ItemEffect
## Small helpers that follow the wearer and hit what comes near. Each hits the nearest enemy in its
## reach that the wearer can see.

## A helper has hit something at a point.
signal struck(index: int, target: Vector3)

## Further away than this they jump back to their wearer.
const MAX_DISTANCE: float = 12.0

@export var count: int = 3

@export_group("Following")
## Where they hover, measured from the wearer's feet.
@export var orbit_radius: float = 1.15
@export var height: float = 1.9
## Radians per second.
@export var orbit_speed: float = 0.6
## How tightly they follow.
@export var follow_smoothing: float = 5.0

@export_group("Hitting")
## Metres from a helper.
@export var reach: float = 6.0
## Seconds between two hits of one helper.
@export var interval: float = 1.5
@export var damage: float = 3.0
@export var damage_type: DamageType.Kind = DamageType.Kind.LIGHTNING
## Damage added per point of each attribute. Empty for none.
@export var scaling: AttributeValues

## Where each helper is, in the world.
var positions: Array[Vector3] = []

var _angle: float = 0.0
## Seconds until each helper can hit again.
var _waits: Array[float] = []


func enter(new_player: Player, new_item: ItemInstance, new_quality: ItemQuality) -> void:
	super(new_player, new_item, new_quality)
	reset()


func reset() -> void:
	_angle = 0.0
	positions = []
	_waits = []
	for i: int in count:
		positions.append(_place_of(i))
		# One after the other.
		_waits.append(interval * (i + 1.0) / count)


func step(_frame: InputFrame, delta: float) -> void:
	follow(delta)
	for i: int in count:
		_waits[i] -= delta
		if _waits[i] <= 0.0 and _strike(i):
			_waits[i] = interval


func follow(delta: float) -> void:
	_angle = wrapf(_angle + orbit_speed * delta, 0.0, TAU)
	for i: int in count:
		_follow(i, delta)


func describe(for_quality: ItemQuality, attributes: AttributeValues) -> PackedStringArray:
	var lines: PackedStringArray = super(for_quality, attributes)
	var amount: String = AttributeValues.number(damage_for(for_quality, attributes), 1)
	lines.append("%s %s damage each, every %s s" % [amount, DamageType.NAMES[damage_type], AttributeValues.number(interval, 1)])
	return lines


## Returns the damage of one hit. [param attributes] may be null.
func damage_for(for_quality: ItemQuality, attributes: AttributeValues) -> float:
	var extra: float = scaling.dot(attributes) if scaling != null and attributes != null else 0.0
	return (damage + extra) * for_quality.multiplier


## Moves a helper towards its place, or puts it there if it is too far behind.
func _follow(index: int, delta: float) -> void:
	var place: Vector3 = _place_of(index)
	var share: float = 1.0 - exp(-follow_smoothing * delta)
	positions[index] = place if positions[index].distance_to(place) > MAX_DISTANCE else positions[index].lerp(place, share)


func _place_of(index: int) -> Vector3:
	var angle: float = _angle + TAU * index / count
	return player.global_position + Vector3(cos(angle) * orbit_radius, height, sin(angle) * orbit_radius)


## Returns false if nothing is in reach.
func _strike(index: int) -> bool:
	var target: Node3D = _find_target(positions[index])
	if target == null:
		return false
	var amount: float = damage_for(quality, player.attributes.total)
	Stats.find_in(target).take_hit(Hit.make(amount, damage_type, positions[index], player))
	struck.emit(index, HitQuery.center_of(target))
	return true


func _find_target(from: Vector3) -> Node3D:
	var eyes: Vector3 = player.global_position + Vector3.UP * CombatController.CENTER_HEIGHT
	var best: Node3D = null
	var best_distance: float = INF
	for body: Node3D in HitQuery.find(player.get_world_3d(), from, reach, eyes, [player.get_rid()]):
		var stats: Stats = Stats.find_in(body)
		var distance: float = from.distance_to(HitQuery.center_of(body))
		# Pots and such are left to those who mean to break them.
		if distance < best_distance and not stats.is_dead() and not stats.is_ally(player.stats.team) and not body is Breakable:
			best = body
			best_distance = distance
	return best
