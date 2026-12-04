class_name PingMarks
extends Node3D
## Shows a ping with the action "ping" (the middle mouse button): what is under the crosshair, an item on the ground or
## an enemy near it, else the spot; and marks every ping (see [Talk]) on the screen with the name of whoever shows it.
## Only with friends. Only reads the game.

## How far a ping reaches, and from how far it is seen.
const REACH: float = 60.0
const SEEN_FROM: float = 120.0
## How far from the line of sight an item or enemy still counts, in metres and more for every metre away.
const NEAR_LINE: float = 0.5
const NEAR_SHARE: float = 0.02
## Where items float and enemies have their middle, and where the plate points, above their place.
const MIDDLE: float = 0.6
const ANCHOR: float = 1.0

@export var player: Player
@export var camera: FollowCamera

## One panel for each ping there has been at a time.
var _panels: Array[WorldPanel] = []


func _process(_delta: float) -> void:
	var pings: Array[Talk.Ping] = Talk.shown()
	while _panels.size() < pings.size():
		var panel: WorldPanel = WorldPanel.create(PingMark.new(), true)
		panel.max_distance = SEEN_FROM
		_panels.append(panel)
		add_child(panel)
	for i: int in _panels.size():
		_panels[i].active = i < pings.size()
		if i < pings.size():
			(_panels[i].content as PingMark).ping = pings[i]
			_panels[i].anchor = pings[i].place() + Vector3.UP * (ANCHOR if pings[i].follows else 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ping") and LocalInputSource.is_free(player) and not player.is_gone and Talk.current() != null:
		point()


## Shows the others what is under the crosshair. Returns false if there is nothing in reach.
func point() -> bool:
	var from: Vector3 = camera.global_position
	var way: Vector3 = -camera.global_basis.z
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + way * REACH, Projectile.COLLISION_MASK, [player.get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(ray)
	var target: Node3D = hit.get("collider") as Enemy
	if target == null:
		target = _near_line(from, way, from.distance_to(hit["position"]) + 1.0 if not hit.is_empty() else REACH)
	if target == null and hit.is_empty():
		return false
	Talk.current().ping(target.global_position if target != null else hit["position"] as Vector3, target)
	return true


## The item on the ground or the enemy nearest to a line of sight, or null.
func _near_line(from: Vector3, way: Vector3, reach: float) -> Node3D:
	var best: Node3D = null
	var best_off: float = INF
	for node: Node in get_tree().get_nodes_in_group(WorldItem.GROUP) + get_tree().get_nodes_in_group(MapView.TARGET_GROUP):
		# A dungeon's sleepers do not process, and nobody is told of them.
		if not (node is WorldItem or node is Enemy) or not node.can_process():
			continue
		var middle: Vector3 = (node as Node3D).global_position + Vector3.UP * MIDDLE - from
		var along: float = middle.dot(way)
		var off: float = (middle - way * along).length() / (NEAR_LINE + along * NEAR_SHARE)
		if along > 0.0 and along < reach and off < minf(best_off, 1.0):
			best = node as Node3D
			best_off = off
	return best
