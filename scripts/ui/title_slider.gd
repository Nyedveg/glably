class_name TitleSlider
extends Node3D
## A slime of the title screen that surfs the ramps of its [member route] in a loop: along the face of each,
## carving down it and back up, then off its end in an arc onto the next, now and then with a trick, and
## lands with a squash. Looks only. Where it is moves smoothly every frame; its turn, tilt, trick and squash
## are shown on [PoseClock]'s frames, like every animation. Its model is the child [code]Pose[/code].

## The ramps in their order: [MeshInstance3D]s with a [PrismMesh], their length along +Z, the face ridden
## on +X.
@export var route: Node3D
## Where on the loop it starts, 0 to 1.
@export_range(0.0, 1.0) var start: float = 0.0
## Metres a second.
@export var speed: float = 11.0
## Times it carves down a face and back up on each ramp.
@export var carves: int = 1
## The tricks of its jumps in turn: 0 none, 1 a spin, 2 a flip.
@export var tricks: PackedInt32Array = [0, 1]
## Metres an arc rises above a straight way between two ramps.
@export var hop: float = 2.5
## How far down a face it rides at a ramp's ends (0 the ridge, 1 the foot), and at the bottom of a carve.
@export var high: float = 0.2
@export var low: float = 0.75
## How much it squashes on landing, and for how long.
@export var squash: float = 0.35
@export var squash_time: float = 0.3

enum Trick { NONE, SPIN, FLIP }

var _ramps: Array[MeshInstance3D] = []
## Seconds on each ramp, and in the air after it.
var _rides: PackedFloat32Array = []
var _flights: PackedFloat32Array = []
var _loop: float = 0.0
var _time: float = 0.0
var _since_landing: float = 1.0
var _was_flying: bool = false
## What the last frame worked out, for the pose.
var _up: Vector3 = Vector3.UP
var _ahead: Vector3 = Vector3.FORWARD
var _flight: float = -1.0
var _jump: int = 0

@onready var _pose: Node3D = $Pose


func _ready() -> void:
	for child: Node in route.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh is PrismMesh:
			_ramps.append(child as MeshInstance3D)
	for i: int in _ramps.size():
		_rides.append(_size(_ramps[i]).z / speed)
		var from: Vector3 = _on_face(_ramps[i], 1.0, high)
		var to: Vector3 = _on_face(_ramps[(i + 1) % _ramps.size()], 0.0, high)
		_flights.append(from.distance_to(to) / speed * 1.3)
		_loop += _rides[i] + _flights[i]
	_time = start * _loop
	_follow(0.0)
	_show_pose()


func _process(delta: float) -> void:
	_follow(delta)
	if PoseClock.advance(delta):
		_show_pose()


## Moves on along the loop and puts the slime where it is now.
func _follow(delta: float) -> void:
	if _ramps.is_empty():
		return
	_time = fmod(_time + delta, _loop)
	_since_landing += delta
	var left: float = _time
	for i: int in _ramps.size():
		if left < _rides[i]:
			_ride(i, left / _rides[i])
			return
		left -= _rides[i]
		if left < _flights[i]:
			_fly(i, left / _flights[i])
			return
		left -= _flights[i]


func _ride(index: int, along: float) -> void:
	if _was_flying:
		_since_landing = 0.0
	_was_flying = false
	_flight = -1.0
	var ramp: MeshInstance3D = _ramps[index]
	var down: float = lerpf(high, low, 0.5 - 0.5 * cos(TAU * carves * along))
	global_position = _on_face(ramp, along, down)
	_up = _normal(ramp)
	_ahead = ramp.global_basis.z.normalized()


func _fly(index: int, part: float) -> void:
	_was_flying = true
	_flight = part
	_jump = index
	var from_ramp: MeshInstance3D = _ramps[index]
	var to_ramp: MeshInstance3D = _ramps[(index + 1) % _ramps.size()]
	var from: Vector3 = _on_face(from_ramp, 1.0, high)
	var to: Vector3 = _on_face(to_ramp, 0.0, high)
	var distance: float = from.distance_to(to)
	var out: Vector3 = from_ramp.global_basis.z.normalized() * distance
	var into: Vector3 = to_ramp.global_basis.z.normalized() * distance
	var next: float = minf(part + 0.02, 1.0)
	global_position = _arc(from, out, to, into, part)
	var further: Vector3 = _arc(from, out, to, into, next) - global_position
	_ahead = further.normalized() if further.length() > 0.001 else _ahead
	# Upright in the air; it leans off one face and onto the next.
	_up = _normal(from_ramp).lerp(Vector3.UP, smoothstep(0.0, 0.3, part))
	_up = _up.lerp(_normal(to_ramp), smoothstep(0.7, 1.0, part)).normalized()


## A Hermite curve from one ramp's end to the next one's start, raised in the middle by [member hop].
func _arc(from: Vector3, out: Vector3, to: Vector3, into: Vector3, part: float) -> Vector3:
	var p2: float = part * part
	var p3: float = p2 * part
	var point: Vector3 = (2.0 * p3 - 3.0 * p2 + 1.0) * from + (p3 - 2.0 * p2 + part) * out \
		+ (-2.0 * p3 + 3.0 * p2) * to + (p3 - p2) * into
	return point + Vector3.UP * hop * 4.0 * part * (1.0 - part)


func _show_pose() -> void:
	var ahead: Vector3 = (_ahead - _up * _ahead.dot(_up)).normalized()
	if ahead.length() < 0.5:
		ahead = Vector3.FORWARD
	var turn: Basis = Basis.looking_at(ahead, _up)
	if _flight >= 0.0 and not tricks.is_empty():
		var angle: float = TAU * smoothstep(0.15, 0.85, _flight)
		match tricks[_jump % tricks.size()]:
			Trick.SPIN:
				turn = Basis(_up, angle) * turn
			Trick.FLIP:
				turn = Basis(turn.x, -angle) * turn
	var flat: float = squash * maxf(1.0 - _since_landing / squash_time, 0.0)
	_pose.basis = turn * Basis.from_scale(Vector3(1.0 + flat * 0.5, 1.0 - flat, 1.0 + flat * 0.5))


func _size(ramp: MeshInstance3D) -> Vector3:
	return (ramp.mesh as PrismMesh).size


## A point on a ramp's +X face, [param along] its length (0 to 1) and [param down] from its ridge (0) to its foot (1).
func _on_face(ramp: MeshInstance3D, along: float, down: float) -> Vector3:
	var size: Vector3 = _size(ramp)
	return ramp.global_transform * Vector3(down * size.x * 0.5, size.y * 0.5 - down * size.y, (along - 0.5) * size.z)


func _normal(ramp: MeshInstance3D) -> Vector3:
	var size: Vector3 = _size(ramp)
	return (ramp.global_basis * Vector3(size.y, size.x * 0.5, 0.0)).normalized()
