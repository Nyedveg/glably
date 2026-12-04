class_name PetEffect
extends MinionEffect
## A pet: one buddy that stays beside its wearer and, while the wearer is in combat, attacks what comes
## near. Its own rate times the wearer's attack speed (so Dexterity) says how often; now and then, more
## often with more Viscosity, it uses its special attack instead. Both grow with the tier and with the
## wearer's attributes, and can be critical hits. While the wearer is down it does nothing.
## A pet that does not fly has weight: it stays on the ground, falls off ledges and hops up to its wearer.

## Its special gave the wearer a status (see [member special_status]) instead of hitting anything.
signal gifted

@export_group("Pet")
## Normal attacks per second, before the wearer's attack speed.
@export var attack_rate: float = 1.0
## Where it waits: this far to the right of the wearer and this far ahead (behind if negative).
@export var follow_offset: Vector2 = Vector2(0.8, -0.9)
## Names of its two attacks, for the card.
@export var attack_name: String = ""
@export var special_name: String = ""
## Pull towards its place, and how fast its swing dies down. Twice the root of the pull stops it dead;
## a little below that it swings past its place by a hair before it settles.
@export var spring: float = 100.0
@export var damping: float = 15.0
## Faster than this, in metres per second, the wearer counts as moving: it waits behind where the wearer
## goes, not where the camera looks.
@export var moving_speed: float = 0.5
## Hovers beside its wearer at [member MinionEffect.height]; otherwise it walks, with [member gravity].
@export var flies: bool = false
@export var gravity: float = 32.0
## A walking pet hops when its place is this far above it, and this much higher than needed.
@export var hop_from: float = 0.5
@export var hop_room: float = 0.4
## How far down a walking pet looks for ground beside a wearer in the air.
@export var ground_reach: float = 30.0
## Ground beside the wearer counts if it is at most this far above or below the wearer's feet.
@export var step_height: float = 0.7
## While the wearer is in the air, a flying pet floats beside the wearer at least this high above the feet.
@export var air_height: float = 0.4

@export_group("Special")
@export var special_damage: float = 10.0
@export var special_type: DamageType.Kind = DamageType.Kind.PHYSICAL
## Damage added per point of each attribute. Empty for none.
@export var special_scaling: AttributeValues
## Metres around the target that are hit too. 0 for the target alone.
@export var special_radius: float = 0.0
## Speed it throws what it hits with. 0 for none.
@export var special_knockback: float = 0.0
## Chance per point of Viscosity, before the curve: 0.005 makes 50% at 200 points.
@export var special_per_point: float = 0.005
## Optional: the special gives the wearer this status (at the pet's tier) instead of hitting, like the
## Shell Tortoise's Shelled and the Flitter Bat's Blurred.
@export var special_status: StatusData

## Returned when there is no ground to stand on.
const NO_GROUND: Vector3 = Vector3(INF, INF, INF)

## Whether its last attack was the special one, for looks.
var last_was_special: bool = false
## How fast it moves now, in metres per second.
var velocity: Vector3 = Vector3.ZERO

## Where the wearer last went on the ground, length 1.
var _heading: Vector2 = InputFrame.DEFAULT_AIM

var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func enter(new_player: Player, new_item: ItemInstance, new_quality: ItemQuality) -> void:
	count = 1
	super(new_player, new_item, new_quality)
	# Every pet rolls its own way, the same on every machine.
	_random.seed = hash([player.stats.random_seed, item.uid if item != null else 0])


func reset() -> void:
	velocity = Vector3.ZERO
	var facing: Vector2 = player.movement.motor.facing
	_heading = InputFrame.DEFAULT_AIM if facing.is_zero_approx() else facing.normalized()
	super()


func step(frame: InputFrame, delta: float) -> void:
	interval = 1.0 / maxf(attack_rate * player.stats.total_attack_speed(), 0.01)
	super(frame, delta)


func follow(delta: float) -> void:
	var moving: Vector2 = player.movement.motor.horizontal_velocity()
	if moving.length() > moving_speed:
		_heading = moving.normalized()
	super(delta)


## Its attacks are on the card in parts of their own (see [ItemCard]); this says the rest.
func describe(_for_quality: ItemQuality, _attributes: AttributeValues) -> PackedStringArray:
	return PackedStringArray() if description.is_empty() else PackedStringArray([description])


## Normal attacks per second, with the wearer's attack speed.
func attacks_per_second() -> float:
	return attack_rate * player.stats.total_attack_speed() if player != null else attack_rate


## Share of attacks that are the special one. [param attributes] may be null.
func special_chance(attributes: AttributeValues) -> float:
	var viscosity: float = attributes.get_value(AttributeValues.Kind.VISCOSITY) if attributes != null else 0.0
	return Stats.soft(viscosity * special_per_point, 1.0)


## Returns the damage of the special attack. [param attributes] may be null.
func special_damage_for(for_quality: ItemQuality, attributes: AttributeValues) -> float:
	var extra: float = special_scaling.dot(attributes) if special_scaling != null and attributes != null else 0.0
	return (special_damage + extra) * for_quality.multiplier


## Pulled towards its place like on a spring, so it swings past by a hair when the wearer stops.
func _follow(index: int, delta: float) -> void:
	var place: Vector3 = _place_of(index)
	if positions[index].distance_to(place) > MAX_DISTANCE:
		positions[index] = place
		velocity = Vector3.ZERO
		return
	var pull: Vector3 = (place - positions[index]) * spring - velocity * damping
	if not flies:
		# Pulled along the ground only; up and down it has weight.
		pull.y = -gravity
	velocity += pull * delta
	positions[index] += velocity * delta
	var is_standing: bool = _stay_on_ground(index, place)
	var up: float = place.y - positions[index].y
	if not flies and is_standing and up > hop_from:
		velocity.y = sqrt(2.0 * gravity * (up + hop_room))


## Never sinks into the ground under it, so a landing it swings past, or a step or crest it cuts over,
## leaves it on top. Rays against the world only, so it is the same everywhere. Returns whether it stands.
func _stay_on_ground(index: int, place: Vector3) -> bool:
	var at: Vector3 = positions[index]
	var above: Vector3 = Vector3(at.x, maxf(at.y, place.y) + step_height, at.z)
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(above, at, HitQuery.WORLD_MASK))
	if not hit.is_empty():
		positions[index].y = (hit["position"] as Vector3).y
		velocity.y = maxf(velocity.y, 0.0)
	return not hit.is_empty()


## On the ground: on the first ground beside or behind the wearer that can be stood on, else at the
## wearer's feet. In the air: floating beside the wearer if it flies, else on the ground below that.
## Behind is behind where the wearer goes.
func _place_of(_index: int) -> Vector3:
	var feet: Vector3 = player.global_position
	var ahead: Vector3 = Vector3(_heading.x, 0.0, _heading.y)
	var right: Vector3 = ahead.cross(Vector3.UP)
	var side: Vector3 = right * follow_offset.x + ahead * follow_offset.y
	if not player.movement.motor.on_floor:
		return feet + side + Vector3.UP * maxf(height, air_height) if flies else _below(feet + side)
	var behind: Vector3 = ahead * follow_offset.y
	var spots: Array[Vector3] = [side, side - right * follow_offset.x * 2.0, behind, right * follow_offset.x, -right * follow_offset.x]
	for spot: Vector3 in spots:
		var ground: Vector3 = _ground_at(feet, feet + spot)
		if ground != NO_GROUND:
			return ground + Vector3.UP * height
	return feet + behind.limit_length(0.35) + Vector3.UP * height


## The ground under a point in the air, or the point itself over a drop without end.
func _below(point: Vector3) -> Vector3:
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(point + Vector3.UP * step_height, point + Vector3.DOWN * ground_reach, HitQuery.WORLD_MASK))
	return point if hit.is_empty() else hit["position"]


## Ground at a spot that the wearer could step to, or [constant NO_GROUND].
func _ground_at(feet: Vector3, spot: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var waist: Vector3 = Vector3.UP * 0.4
	# Not behind a wall.
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(feet + waist, spot + waist, HitQuery.WORLD_MASK)).is_empty():
		return NO_GROUND
	var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(spot + Vector3.UP * step_height, spot + Vector3.DOWN * step_height, HitQuery.WORLD_MASK))
	if hit.is_empty() or (hit["normal"] as Vector3).y < 0.6:
		return NO_GROUND
	return hit["position"]


## Only in its wearer's fights: it never starts one.
func _strike(index: int) -> bool:
	if not player.stats.is_in_combat():
		return false
	var target: Node3D = _find_target(positions[index])
	if target == null:
		return false
	var attributes: AttributeValues = player.attributes.total
	var factor: float = player.combat.roll_critical()
	last_was_special = _random.randf() < special_chance(attributes)
	if last_was_special and special_status != null:
		player.statuses.apply(special_status, player, quality.multiplier, quality)
		gifted.emit()
		return true
	elif last_was_special:
		var center: Vector3 = HitQuery.center_of(target)
		for victim: Node3D in _special_victims(target, center):
			var hit: Hit = Hit.make(special_damage_for(quality, attributes) * factor, special_type, positions[index], player, factor > 1.0)
			Stats.find_in(victim).take_hit(hit)
			if special_knockback > 0.0:
				var away: Vector3 = HitQuery.center_of(victim) - positions[index]
				away.y = 0.0
				Knockback.push(victim, away.normalized() * special_knockback + Vector3.UP * special_knockback * 0.45)
	else:
		Stats.find_in(target).take_hit(Hit.make(damage_for(quality, attributes) * factor, damage_type, positions[index], player, factor > 1.0))
	struck.emit(index, HitQuery.center_of(target))
	return true


func _special_victims(target: Node3D, center: Vector3) -> Array[Node3D]:
	var victims: Array[Node3D] = [target]
	if special_radius <= 0.0:
		return victims
	for body: Node3D in HitQuery.find(player.get_world_3d(), center, special_radius, center, [player.get_rid()]):
		var stats: Stats = Stats.find_in(body)
		if body != target and not stats.is_dead() and not stats.is_ally(player.stats.team):
			victims.append(body)
	return victims
