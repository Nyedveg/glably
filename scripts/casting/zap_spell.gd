class_name ZapSpell
extends Spell
## Calls a spark of lightning into the air above the caster, which zaps the nearest enemies in sight
## within [member reach] (further with more ability range): [member targets] of them, and one more for every
## [member viscosity_per_target] points of the caster's Viscosity. Each is shown by a bolt.

@export var reach: float = 12.0
@export var targets: int = 3
@export var viscosity_per_target: float = 15.0
## Before tier and attributes.
@export var damage: float = 28.0
@export var damage_type: DamageType.Kind = DamageType.Kind.LIGHTNING
## Damage added per point of each attribute of the caster.
@export var scaling: AttributeValues
## Where the spark hangs, above the caster's middle.
@export var height: float = 1.4
@export var colors: PackedColorArray = PackedColorArray([Color(1, 1, 0.92), Color(0.98, 0.95, 0.45), Color(0.55, 0.5, 0.2)])


## How many enemies the spark zaps for [param player].
func target_count(player: Player) -> int:
	return targets + floori(player.attributes.total.viscosity / maxf(viscosity_per_target, 1.0))


func cast(player: Player, source: ItemInstance) -> void:
	var quality: ItemQuality = source.quality if source != null else ItemQuality.lowest()
	var extra: float = scaling.dot(player.attributes.total) if scaling != null else 0.0
	var amount: float = (damage + extra) * quality.multiplier
	var spark: Vector3 = HitQuery.center_of(player) + Vector3.UP * height
	var enemies: Array[Node3D] = HitQuery.find(player.get_world_3d(), spark, reach * player.stats.total_effect_range(), spark, [player.get_rid()]).filter(
		func(body: Node3D) -> bool: return not body is Breakable and not Stats.find_in(body).is_dead() and not Stats.find_in(body).is_ally(player.stats.team))
	enemies.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(spark) < b.global_position.distance_to(spark))
	for body: Node3D in enemies.slice(0, target_count(player)):
		var critical: float = player.combat.roll_critical()
		WorldLink.bolt(player.get_parent(), spark, HitQuery.center_of(body))
		Stats.find_in(body).take_hit(Hit.make(amount * critical, damage_type, spark, player, critical > 1.0))
	WorldLink.explode(player.get_parent(), spark, 0.6, colors)
