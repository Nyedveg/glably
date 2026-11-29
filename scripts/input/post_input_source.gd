class_name PostInputSource
extends InputSource
## Plays a standing player: turns to whoever is near, and walks back when pushed away. For testing with
## a second player. Uses nothing but frames, like everyone else.

@export var player: Player
## Turns to other players within this distance.
@export var sight: float = 9.0
## Starts walking back beyond the first distance and stops at the second.
@export var leave_distance: float = 1.2
@export var arrive_distance: float = 0.25

var _post: Vector3 = Vector3.INF
var _is_returning: bool = false


func sample(tick: int) -> InputFrame:
	var frame: InputFrame = super(tick)
	if _post == Vector3.INF:
		_post = player.global_position
	var way: Vector2 = Vector2(_post.x - player.global_position.x, _post.z - player.global_position.z)
	_is_returning = way.length() > (arrive_distance if _is_returning else leave_distance)
	var other: Player = _nearest()
	if _is_returning:
		frame.move = way.normalized()
		frame.aim = way.normalized()
	elif other != null:
		var toward: Vector2 = Vector2(other.global_position.x - player.global_position.x, other.global_position.z - player.global_position.z)
		if toward.length() > 0.05:
			frame.aim = toward.normalized()
	else:
		frame.aim = player.movement.motor.facing
	frame.look = Vector3(frame.aim.x, 0.0, frame.aim.y)
	return frame


func _nearest() -> Player:
	var best: Player = null
	var best_distance: float = sight
	for node: Node in get_tree().get_nodes_in_group(Player.GROUP):
		var other: Player = node as Player
		var distance: float = other.global_position.distance_to(player.global_position)
		if other != player and distance < best_distance:
			best = other
			best_distance = distance
	return best
