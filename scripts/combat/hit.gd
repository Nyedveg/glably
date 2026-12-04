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
## Optional. What a critical hit gives besides, see [CritStatusEffect].
var critical_status: StatusData
var critical_power: float = 1.0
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
## A melee hit can stagger an enemy (see [member Enemy.poise]); chains and riders never do.
var is_melee: bool = false
## Made with a weapon or fists, not with an ability, a chain, a rider or a status: what sets off marks
## (see [MarkEffect]).
var is_weapon: bool = false
## The machine of the player who dealt it, which has shown it already, or 0. Set on the host only.
var shown_by: int = 0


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
	copy.critical_status = critical_status
	copy.critical_power = critical_power
	copy.over_time = over_time
	copy.is_weapon = is_weapon
	copy.chain_count = chain_count
	copy.chain_radius = chain_radius
	copy.chain_share = chain_share
	copy.rider = rider
	return copy


## As another machine is told of it. Read back with [method from_told].
func told() -> Array:
	var from: Vector3 = source if source.is_finite() else Vector3.ZERO
	var flags: Array[bool] = [is_critical, over_time, is_melee, is_weapon, source.is_finite()]
	return [amount, type, flags, from, String(team), _name_of(status), status_power, _name_of(critical_status), critical_power,
		chain_count, chain_radius, chain_share, rider.told() if rider != null else []]


## Returns a hit told by another machine, dealt by [param by] (may be null), or null for nonsense. What the
## attacker deals more or less is in it already.
static func from_told(value: Array, by: Node3D) -> Hit:
	if not NetCheck.fits(value, [TYPE_FLOAT, TYPE_INT, TYPE_ARRAY, TYPE_VECTOR3, TYPE_STRING, TYPE_STRING, TYPE_FLOAT, TYPE_STRING, TYPE_FLOAT, TYPE_INT, TYPE_FLOAT, TYPE_FLOAT, TYPE_ARRAY]):
		return null
	var flags: Array = value[2]
	if not DamageType.NAMES.has(value[1]) or not NetCheck.fits(flags, [TYPE_BOOL, TYPE_BOOL, TYPE_BOOL, TYPE_BOOL, TYPE_BOOL]):
		return null
	var hit: Hit = Hit.new()
	hit.amount = clampf(value[0], 0.0, 1.0e7)
	hit.type = value[1] as DamageType.Kind
	hit.is_critical = flags[0]
	hit.over_time = flags[1]
	hit.is_melee = flags[2]
	hit.is_weapon = flags[3]
	hit.source = value[3] if flags[4] else Stats.NO_SOURCE
	hit.team = StringName(value[4] as String)
	hit.attacker = by
	hit.status = NetCheck.resource_of(NetCheck.STATUSES, value[5]) as StatusData
	hit.status_power = value[6]
	hit.critical_status = NetCheck.resource_of(NetCheck.STATUSES, value[7]) as StatusData
	hit.critical_power = value[8]
	hit.chain_count = clampi(value[9], 0, 20)
	hit.chain_radius = clampf(value[10], 0.0, 30.0)
	hit.chain_share = clampf(value[11], 0.0, 10.0)
	var riding: Array = value[12]
	# One rider has none of its own.
	if riding.size() == value.size():
		riding = riding.duplicate()
		riding[12] = []
		hit.rider = from_told(riding, by)
	return hit


static func _name_of(given: StatusData) -> String:
	return String(given.id) if given != null else ""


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
		jump.critical_status = null
		jump.chain_count = 0
		jump.is_weapon = false
		jump.rider = null
		Stats.find_in(victim).take_hit(jump)
		WorldLink.bolt(target.get_parent(), center, HitQuery.center_of(victim))
