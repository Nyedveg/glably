class_name StatusSpell
extends Spell
## Gives a status to the caster, to allies or to enemies around.

enum Target { SELF, ALLIES, ENEMIES }

@export var status: StatusData
@export var target: Target = Target.SELF
## Not for [constant Target.SELF].
@export var reach: float = 8.0
@export var color: Color = Color(1.0, 0.95, 0.75)


func cast(player: Player, source: ItemInstance) -> void:
	var quality: ItemQuality = source.quality if source != null else ItemQuality.lowest()
	for statuses: Statuses in _targets(player):
		statuses.apply(status, player, quality.multiplier, quality)
		if target == Target.ENEMIES:
			statuses.stats.enter_combat()
			player.stats.enter_combat()
	if target != Target.SELF:
		Pulse.spawn(player.get_parent(), player.global_position, reach, color)


func _targets(player: Player) -> Array[Statuses]:
	var result: Array[Statuses] = []
	match target:
		Target.SELF:
			result.append(player.statuses)
		Target.ALLIES:
			for node: Node in player.get_tree().get_nodes_in_group(Player.GROUP):
				var other: Player = node as Player
				if other.stats.is_ally(player.stats.team) and other.global_position.distance_to(player.global_position) <= reach:
					result.append(other.statuses)
		Target.ENEMIES:
			var from: Vector3 = HitQuery.center_of(player)
			for body: Node3D in HitQuery.find(player.get_world_3d(), from, reach, from, [player.get_rid()]):
				var statuses: Statuses = Statuses.find_in(body)
				if statuses != null and not statuses.stats.is_ally(player.stats.team):
					result.append(statuses)
	return result
