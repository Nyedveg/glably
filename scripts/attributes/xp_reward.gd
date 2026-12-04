class_name XpReward
extends Node
## Gives experience to the last attacker when its sibling [Stats] dies, and with friends as much to everyone who is in
## the same room or near.

@export var amount: float = 25.0
## How near, in metres.
@export var reach: float = 40.0


func _ready() -> void:
	var stats: Stats = Stats.find_in(get_parent())
	stats.died.connect(_on_died.bind(stats))


func _on_died(stats: Stats) -> void:
	var attacker: Node3D = stats.get_last_attacker()
	if attacker == null or Progression.find_in(attacker) == null or not NetSession.decides(get_parent()):
		return
	WorldLink.give_xp(attacker, amount)
	for friend: Player in NetSession.party_of(attacker):
		if not friend.is_gone and _is_near(friend.global_position):
			WorldLink.give_xp(friend, amount)


func _is_near(point: Vector3) -> bool:
	var here: Vector3 = (get_parent() as Node3D).global_position
	var room: DungeonRoom = DungeonRoom.room_at(get_tree(), here)
	return here.distance_to(point) <= reach or (room != null and room.is_inside(point))
