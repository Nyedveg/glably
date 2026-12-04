class_name StatusSpell
extends Spell
## Gives a status to the caster, to allies or to enemies around.

enum Target { SELF, ALLIES, ENEMIES }

@export var status: StatusData
@export var target: Target = Target.SELF
## Not for [constant Target.SELF].
@export var reach: float = 8.0
@export var color: Color = Color(1.0, 0.95, 0.75)
## Lasts longer with the tier of its item, for statuses whose strength does not grow with it (a slow fall).
@export var lasts_by_tier: bool = false


func cast(player: Player, source: ItemInstance) -> void:
	var quality: ItemQuality = source.quality if source != null else ItemQuality.lowest()
	for statuses: Statuses in _targets(player):
		statuses.apply(status, player, quality.multiplier, quality, duration_scale(quality))
		if target == Target.ENEMIES:
			statuses.stats.enter_combat()
			player.stats.enter_combat()
	if target != Target.SELF:
		WorldLink.ring(player.get_parent(), player.global_position, reach_of(player), color)


## How far it reaches for a caster: further with more ability range.
func reach_of(player: Player) -> float:
	return reach * player.stats.total_effect_range()


## How much longer than its own time the status lasts when given from an item of this tier.
func duration_scale(quality: ItemQuality) -> float:
	return quality.share_multiplier if lasts_by_tier else 1.0


func _targets(player: Player) -> Array[Statuses]:
	var result: Array[Statuses] = []
	match target:
		Target.SELF:
			result.append(player.statuses)
		Target.ALLIES:
			for node: Node in player.get_tree().get_nodes_in_group(Player.GROUP):
				var other: Player = node as Player
				if other.stats.is_ally(player.stats.team) and other.global_position.distance_to(player.global_position) <= reach_of(player):
					result.append(other.statuses)
		Target.ENEMIES:
			var from: Vector3 = HitQuery.center_of(player)
			for body: Node3D in HitQuery.find(player.get_world_3d(), from, reach_of(player), from, [player.get_rid()]):
				var statuses: Statuses = Statuses.find_in(body)
				if statuses != null and not statuses.stats.is_ally(player.stats.team):
					result.append(statuses)
	return result
