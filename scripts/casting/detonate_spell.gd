class_name DetonateSpell
extends Spell
## Hits every enemy in sight within reach that has a status, then ends the status there.

@export var status: StatusData
@export var reach: float = 15.0
## Before tier and attributes.
@export var damage: float = 22.0
@export var damage_type: DamageType.Kind = DamageType.Kind.ARCANE
## Damage added per point of each attribute of the caster.
@export var scaling: AttributeValues
@export var color: Color = Color(0.85, 0.55, 1.0)


func cast(player: Player, source: ItemInstance) -> void:
	var quality: ItemQuality = source.quality if source != null else ItemQuality.lowest()
	var extra: float = scaling.dot(player.attributes.total) if scaling != null else 0.0
	var amount: float = (damage + extra) * quality.multiplier
	var from: Vector3 = HitQuery.center_of(player)
	for body: Node3D in HitQuery.find(player.get_world_3d(), from, reach, from, [player.get_rid()]):
		var statuses: Statuses = Statuses.find_in(body)
		if statuses == null or not statuses.has(status.id) or statuses.stats.is_ally(player.stats.team):
			continue
		# The status still counts for this hit.
		var critical: float = player.combat.roll_critical()
		statuses.stats.take_hit(Hit.make(amount * critical, damage_type, from, player, critical > 1.0))
		statuses.remove(status.id)
		Explosion.spawn(player.get_parent(), HitQuery.center_of(body), 0.7)
	Pulse.spawn(player.get_parent(), player.global_position, reach, color)
