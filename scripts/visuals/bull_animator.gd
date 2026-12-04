class_name BullAnimator
extends Node
## Only looks: moves the skeleton bull's joints from what its [SkeletonBull] (the parent) does. It walks
## and gallops on diagonal pairs of legs, paws the ground with a front leg and lowers its head before a
## charge, charges with its horns down, droops while stunned and swishes its tail; knocked out, it
## falls into a [BonePile].

const JOINTS: Array[StringName] = [&"Body", &"Head", &"Tail", &"LegFrontLeft", &"LegFrontRight", &"LegBackLeft",
	&"LegBackRight", &"KneeFrontLeft", &"KneeFrontRight", &"KneeBackLeft", &"KneeBackRight"]

@export var model: Node3D
## Steps a second at walking speed, and how far the legs swing then, in radians.
@export var stride_rate: float = 1.4
@export var stride_swing: float = 0.45
@export var follow: float = 14.0

var _bull: SkeletonBull
var _joints: Dictionary[StringName, Node3D] = {}
var _rest: Dictionary[StringName, Vector3] = {}
var _body_height: float = 0.0
var _pile: BonePile
var _phase: float = 0.0
var _age: float = 0.0
var _was_down: bool = false
## Time since the last pose frame ([PoseClock]).
var _pose_time: float = 0.0


func _ready() -> void:
	_bull = get_parent() as SkeletonBull
	for joint: StringName in JOINTS:
		var found: Node3D = model.find_child(String(joint), true, false) as Node3D
		if found != null:
			_joints[joint] = found
			_rest[joint] = found.rotation
	_body_height = _joints[&"Body"].position.y
	_pile = BonePile.new(BonePile.pieces_of(model))
	_age = randf() * 10.0


func _process(delta: float) -> void:
	_pose_time += delta
	if PoseClock.advance(delta):
		_animate(_pose_time)
		_pose_time = 0.0


## Poses the bull for the time gone since the last pose frame.
func _animate(delta: float) -> void:
	_age += delta
	var down: bool = _bull.is_down()
	if down and not _was_down:
		_pile.collapse(_bull.global_position, _bull.global_position.y, 0.8)
	elif not down and _was_down:
		_pile.stand()
	_was_down = down
	if down:
		_pile.step(delta)
		return
	var pose: Dictionary[StringName, Vector3] = {}
	for joint: StringName in _rest:
		pose[joint] = _rest[joint]
	var flat: float = Vector2(_bull.velocity.x, _bull.velocity.z).length()
	var pace: float = clampf(flat / maxf(_bull.speed, 0.1), 0.0, 3.0)
	_phase += delta * stride_rate * TAU * maxf(pace, 0.0001) / (1.0 + 0.3 * maxf(pace - 1.0, 0.0))
	var reach: float = stride_swing * minf(pace, 1.6)
	var a: float = sin(_phase) * reach
	var b: float = -a
	# Diagonal pairs: front left with back right, front right with back left.
	pose[&"LegFrontLeft"] += Vector3(a, 0.0, 0.0)
	pose[&"LegBackRight"] += Vector3(a, 0.0, 0.0)
	pose[&"LegFrontRight"] += Vector3(b, 0.0, 0.0)
	pose[&"LegBackLeft"] += Vector3(b, 0.0, 0.0)
	for knee: StringName in [&"KneeFrontLeft", &"KneeBackRight"]:
		pose[knee] += Vector3(-maxf(0.0, sin(_phase + 0.6)) * 0.8 * minf(pace, 1.0), 0.0, 0.0)
	for knee: StringName in [&"KneeFrontRight", &"KneeBackLeft"]:
		pose[knee] += Vector3(-maxf(0.0, sin(_phase + PI + 0.6)) * 0.8 * minf(pace, 1.0), 0.0, 0.0)
	pose[&"Head"] += Vector3(sin(_phase * 2.0) * 0.06 * minf(pace, 1.0) + sin(_age * 1.3) * 0.04, sin(_age * 0.5) * 0.2 * (1.0 - minf(pace, 1.0)), 0.0)
	pose[&"Tail"] += Vector3(sin(_age * 2.2) * 0.15, sin(_age * 3.1) * 0.5, 0.0)
	_joints[&"Body"].position.y = _body_height + absf(sin(_phase)) * 0.04 * minf(pace, 1.5)
	var stunned: bool = Statuses.find_in(_bull) != null and Statuses.find_in(_bull).is_stunned()
	if stunned:
		pose[&"Head"] += Vector3(-0.55, 0.0, sin(_age * 3.0) * 0.3)
		pose[&"Tail"] = _rest[&"Tail"] + Vector3(0.6, 0.0, 0.0)
	else:
		match _bull.phase:
			SkeletonBull.Phase.PAW:
				# Scrapes the ground with the right front leg, head low.
				pose[&"Head"] += Vector3(-0.35, 0.0, 0.0)
				pose[&"LegFrontRight"] = _rest[&"LegFrontRight"] + Vector3(-0.2 + sin(_age * 16.0) * 0.45, 0.0, 0.0)
				pose[&"KneeFrontRight"] = _rest[&"KneeFrontRight"] + Vector3(-0.6, 0.0, 0.0)
			SkeletonBull.Phase.CHARGE:
				pose[&"Head"] += Vector3(-0.45, 0.0, 0.0)
	var weight: float = 1.0 - exp(-follow * delta)
	for joint: StringName in pose:
		_joints[joint].rotation = _joints[joint].rotation.lerp(pose[joint], weight)


## Returns true while the bones lie in a heap. For tests.
func is_lying() -> bool:
	return _pile.is_lying()
