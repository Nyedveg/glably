class_name Hit
extends RefCounted
## One hit on its way to a [Stats].

var amount: float = 0.0
var type: DamageType.Kind = DamageType.Kind.PHYSICAL
var is_critical: bool = false
## Where it comes from, so that shields know their side.
var source: Vector3 = Stats.NO_SOURCE
## Who gets the experience. May be null, or freed by the time it lands.
var attacker: Node3D
## Members of the same team are not hurt. Empty for none.
var team: StringName = &""
## Optional. What whoever is hurt gets, and factor for its damage.
var status: StatusData
var status_power: float = 1.0
## A portion of damage over time: it cannot be dodged and flat reduction leaves it alone.
var over_time: bool = false
## Once it landed, it jumps to up to this many other enemies within [member chain_radius] of the
## target, for [member chain_share] of its amount. See [method chain_from].
var chain_count: int = 0
var chain_radius: float = 0.0
var chain_share: float = 0.0
## Optional. A hit of another type that lands with this one if it lands (added fire or poison of
## gloves), after it. A chain does not take it along.
var rider: Hit


## Makes a hit by [param by], which may be null. What that one deals more or less is included.
static func make(hit_amount: float, hit_type: DamageType.Kind, from: Vector3, by: Node3D = null, critical: bool = false) -> Hit:
	var hit: Hit = Hit.new()
	hit.amount = hit_amount
	hit.type = hit_type
	hit.source = from
	hit.is_critical = critical
	hit.attacker = by
	var stats: Stats = Stats.find_in(by) if by != null else null
	if stats != null:
		hit.team = stats.team
		hit.amount *= stats.dealt_factor(hit_type)
	return hit


## Returns a copy with another amount and source.
func with(new_amount: float, new_source: Vector3) -> Hit:
	var copy: Hit = Hit.new()
	copy.amount = new_amount
	copy.type = type
	copy.is_critical = is_critical
	copy.source = new_source
	copy.attacker = attacker if is_instance_valid(attacker) else null
	copy.team = team
	copy.status = status
	copy.status_power = status_power
	copy.over_time = over_time
	copy.chain_count = chain_count
	copy.chain_radius = chain_radius
	copy.chain_share = chain_share
	copy.rider = rider
	return copy


## Hits the nearest other enemies around [param target], which this hit has just struck: at most
## [member chain_count] of them, in the target's sight, nearest first, each shown by a bolt of
## lightning from the target. They jump no further and give no status. Called by [method Stats.take_hit].
func chain_from(target: Node3D) -> void:
	var center: Vector3 = HitQuery.center_of(target)
	var exclude: Array[RID] = []
	if target is CollisionObject3D:
		exclude.append((target as CollisionObject3D).get_rid())
	var by: Node3D = attacker if is_instance_valid(attacker) else null
	var near: Array[Node3D] = HitQuery.find(target.get_world_3d(), center, chain_radius, center, exclude).filter(
		func(body: Node3D) -> bool: return body != by and not body is Breakable and not Stats.find_in(body).is_dead() and not Stats.find_in(body).is_ally(team))
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(center) < b.global_position.distance_squared_to(center))
	for victim: Node3D in near.slice(0, chain_count):
		var jump: Hit = with(amount * chain_share, center)
		jump.status = null
		jump.chain_count = 0
		jump.rider = null
		Stats.find_in(victim).take_hit(jump)
		LightningArc.spawn(target.get_parent(), center, HitQuery.center_of(victim))
