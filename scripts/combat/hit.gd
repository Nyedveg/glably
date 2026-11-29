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
	return copy
