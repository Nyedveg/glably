class_name FamiliarAnimator
extends Node
## Only looks: moves a painted familiar's parts on pose frames ([PoseClock]) from what it does. Legs (parts
## of [member model] named Leg...) swing in turn as it walks, the head bobs, it rears up and strikes with its
## windup; an armadillo becomes its ball (the part named Ball) while it is curled, and the ball rolls; a bear
## stands up to roar.

@export var model: Node3D
@export var stride_rate: float = 2.2
@export var stride_swing: float = 0.5
## How far it rears up over its windup, in radians.
@export var rear: float = 0.35

var _familiar: Familiar
var _legs: Array[Node3D] = []
var _rest: Array[Vector3] = []
var _head: Node3D
var _ball: Node3D
var _body: Node3D
var _phase: float = 0.0
var _age: float = 0.0
var _pose_time: float = 0.0


func _ready() -> void:
	_familiar = get_parent() as Familiar
	_body = model.get_node("Body") as Node3D
	_ball = model.get_node_or_null("Ball") as Node3D
	_head = _body.get_node_or_null("Head") as Node3D
	for child: Node in _body.get_children():
		if child.name.begins_with("Leg"):
			_legs.append(child as Node3D)
			_rest.append((child as Node3D).rotation)


func _process(delta: float) -> void:
	_pose_time += delta
	if PoseClock.advance(delta):
		_animate(_pose_time)
		_pose_time = 0.0


func _animate(delta: float) -> void:
	_age += delta
	var flat: float = Vector2(_familiar.velocity.x, _familiar.velocity.z).length()
	var pace: float = clampf(flat / maxf(_familiar.speed, 0.1), 0.0, 1.3)
	_phase += delta * stride_rate * TAU * pace
	for i: int in _legs.size():
		_legs[i].rotation = _rest[i] + Vector3(sin(_phase + PI * (i % 2)) * stride_swing * pace, 0.0, 0.0)
	var armadillo: FamiliarArmadillo = _familiar as FamiliarArmadillo
	if armadillo != null and _ball != null:
		_ball.visible = armadillo.is_curled()
		_body.visible = not _ball.visible
		if armadillo.phase == FamiliarArmadillo.Phase.ROLL:
			_ball.rotation.x -= armadillo.roll_speed * delta / 0.4
	var share: float = _familiar.windup_share()
	var strike: float = 1.0 - clampf(_familiar.since_strike / 0.2, 0.0, 1.0)
	var bear: FamiliarBear = _familiar as FamiliarBear
	var roar: float = clampf(1.0 - absf(bear.since_roar - 0.45) / 0.45, 0.0, 1.0) if bear != null else 0.0
	var tilt: float = rear * (1.0 - pow(1.0 - share, 2.0)) if share >= 0.0 else -rear * 0.8 * strike
	_body.rotation.x = maxf(tilt, roar * 0.8) if roar > 0.0 else tilt
	_body.position.y = absf(sin(_phase)) * 0.04 * pace + sin(_age * 2.0) * 0.012
	if _head != null:
		_head.rotation = Vector3(sin(_age * 1.3) * 0.08 + roar * 0.3, sin(_age * 0.7) * 0.3 * (1.0 - minf(pace, 1.0)), 0.0)
