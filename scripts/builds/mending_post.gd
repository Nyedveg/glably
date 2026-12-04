class_name MendingPost
extends StaticBody3D
## Heals everyone of its team nearby a little every second, and gives them a status. The banner is
## one without healing.

@export var reach: float = 6.0
@export var interval: float = 1.0
## Health per interval, before tier and attributes.
@export var healing: float = 3.0
## Optional. Given every interval, so it should last a little longer than one.
@export var status: StatusData
@export var color: Color = Color(0.55, 0.95, 0.60)

var _wait: float = 0.0


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = interval
	var build: Build = Build.find_in(self)
	for node: Node in get_tree().get_nodes_in_group(Player.GROUP):
		var player: Player = node as Player
		# Friends are helped by the one on their machine.
		if player.mirror == null and player.stats.is_ally(Stats.find_in(self).team) and player.global_position.distance_to(global_position) <= reach:
			if healing > 0.0:
				player.stats.heal(build.strength_of(healing))
			if status != null:
				player.statuses.apply(status, build.owner_player, build.quality.multiplier, build.quality)
	Pulse.spawn(get_parent(), global_position, reach, color)
