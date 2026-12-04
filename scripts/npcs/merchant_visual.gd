class_name MerchantVisual
extends Node
## Idles an NPC's model: a slow bob, a swaying tail, a head that turns to the nearest player, and a
## tongue that flicks out now and then. Tail and tongue are optional (the Blacksmith has neither).
## Only looks.

@export var model: Node3D
@export var head: Node3D
@export var tail: Node3D
@export var tongue: Node3D
## Players nearer than this are looked at.
@export var look_distance: float = 7.0
@export var bob_height: float = 0.025
@export var tail_swing: float = 0.35
## Seconds between flicks of the tongue, at least and at most, and how long one lasts.
@export var flick_every: Vector2 = Vector2(1.6, 4.0)
@export var flick_time: float = 0.28

var _age: float = 0.0
var _flick_wait: float = 1.0
var _flick_left: float = 0.0
var _model_height: float = 0.0
## Time since the last pose frame ([PoseClock]).
var _pose_time: float = 0.0


func _ready() -> void:
	_model_height = model.position.y
	if tongue != null:
		tongue.scale = Vector3(1.0, 1.0, 0.01)


func _process(delta: float) -> void:
	_pose_time += delta
	if PoseClock.advance(delta):
		_animate(_pose_time)
		_pose_time = 0.0


## Idles for the time gone since the last pose frame.
func _animate(delta: float) -> void:
	_age += delta
	model.position.y = _model_height + absf(sin(_age * 1.9)) * bob_height
	if tail != null:
		tail.rotation.y = sin(_age * 1.4) * tail_swing
		for i: int in tail.get_child_count():
			var piece: Node3D = tail.get_child(i) as Node3D
			piece.rotation.y = sin(_age * 1.4 - i * 0.6) * tail_swing * 0.4
	var wanted: float = 0.0
	var seen: Node3D = _nearest_player()
	if seen != null:
		var to: Vector3 = head.global_transform.affine_inverse() * seen.global_position
		wanted = clampf(atan2(to.x, to.z), -1.0, 1.0) + head.rotation.y
	head.rotation.y = lerp_angle(head.rotation.y, clampf(wanted, -1.0, 1.0), 1.0 - exp(-4.0 * delta))
	head.rotation.x = sin(_age * 1.1) * 0.06
	_flick(delta)


func _flick(delta: float) -> void:
	if tongue == null:
		return
	if _flick_left > 0.0:
		_flick_left = maxf(_flick_left - delta, 0.0)
		tongue.scale.z = maxf(sin((1.0 - _flick_left / flick_time) * PI), 0.01)
		return
	_flick_wait -= delta
	if _flick_wait <= 0.0:
		_flick_wait = randf_range(flick_every.x, flick_every.y)
		_flick_left = flick_time


func _nearest_player() -> Node3D:
	var best: Node3D = null
	var best_distance: float = look_distance
	for node: Node in get_tree().get_nodes_in_group(Player.GROUP):
		var player: Node3D = node as Node3D
		var distance: float = player.global_position.distance_to(head.global_position)
		if distance < best_distance:
			best = player
			best_distance = distance
	return best
