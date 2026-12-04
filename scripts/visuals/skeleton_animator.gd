class_name SkeletonAnimator
extends Node
## Only looks: moves a standing skeleton's joints from what its [Enemy] (the parent) does. It walks with
## swinging legs and arms, breathes and looks about when still, raises its weapon over the windup and
## strikes when the hit lands, draws a bow, or casts with a staff; knocked out, it falls into a
## [BonePile]. Joints are found by name in [member model] (see skeleton_model.tscn).

enum Style { SWORD, BOW, STAFF, GUN, CANNON }

const JOINTS: Array[StringName] = [&"Hips", &"Torso", &"Head", &"ShoulderLeft", &"ShoulderRight", &"ElbowLeft",
	&"ElbowRight", &"HipLeft", &"HipRight", &"KneeLeft", &"KneeRight"]
## Seconds a strike takes to swing through after it lands.
const STRIKE_TIME: float = 0.25

@export var style: Style = Style.SWORD
@export var model: Node3D
## Steps a second at walking speed, and how far the legs swing then, in radians.
@export var stride_rate: float = 1.6
@export var stride_swing: float = 0.6
## How fast joints follow their pose; strikes snap faster.
@export var follow: float = 16.0

var _enemy: Enemy
var _joints: Dictionary[StringName, Node3D] = {}
var _rest: Dictionary[StringName, Vector3] = {}
var _hips_height: float = 0.0
var _pile: BonePile
var _phase: float = 0.0
var _age: float = 0.0
var _was_down: bool = false
## Time since the last pose frame ([PoseClock]).
var _pose_time: float = 0.0


func _ready() -> void:
	_enemy = get_parent() as Enemy
	for joint: StringName in JOINTS:
		var found: Node3D = model.find_child(String(joint), true, false) as Node3D
		if found != null:
			_joints[joint] = found
			_rest[joint] = found.rotation
	_hips_height = _joints[&"Hips"].position.y if _joints.has(&"Hips") else 0.0
	_pile = BonePile.new(BonePile.pieces_of(model))
	_age = randf() * 10.0


func _process(delta: float) -> void:
	_pose_time += delta
	if PoseClock.advance(delta):
		_animate(_pose_time)
		_pose_time = 0.0


## Poses the skeleton for the time gone since the last pose frame.
func _animate(delta: float) -> void:
	_age += delta
	var down: bool = _enemy.is_down()
	if down and not _was_down:
		_pile.collapse(_enemy.global_position, _enemy.global_position.y, 0.5 * model.scale.x)
	elif not down and _was_down:
		_pile.stand()
	_was_down = down
	if down:
		_pile.step(delta)
		return
	var stunned: bool = Statuses.find_in(_enemy) != null and Statuses.find_in(_enemy).is_stunned()
	var pose: Dictionary[StringName, Vector3] = _walk_pose(delta)
	if stunned:
		_slump(pose)
	elif _enemy.is_staggered():
		_flinch(pose)
	else:
		_attack_pose(pose)
	# A flinch snaps into place.
	var weight: float = 1.0 if _enemy.is_staggered() and not stunned else 1.0 - exp(-follow * delta)
	for joint: StringName in pose:
		if _joints.has(joint):
			_joints[joint].rotation = _joints[joint].rotation.lerp(pose[joint], weight)


## Returns true while the bones lie in a heap. For tests.
func is_lying() -> bool:
	return _pile.is_lying()


## Legs, arms, a bob and a breath from how fast the body moves.
func _walk_pose(delta: float) -> Dictionary[StringName, Vector3]:
	var flat: float = Vector2(_enemy.velocity.x, _enemy.velocity.z).length()
	var pace: float = clampf(flat / maxf(_enemy.speed, 0.1), 0.0, 1.6)
	_phase += delta * stride_rate * TAU * maxf(pace, 0.0001)
	var swing: float = sin(_phase) * stride_swing * minf(pace, 1.2)
	var breath: float = sin(_age * 1.7) * 0.05
	var pose: Dictionary[StringName, Vector3] = {}
	for joint: StringName in _rest:
		pose[joint] = _rest[joint]
	pose[&"HipLeft"] += Vector3(swing, 0.0, 0.0)
	pose[&"HipRight"] += Vector3(-swing, 0.0, 0.0)
	pose[&"KneeLeft"] += Vector3(-maxf(0.0, sin(_phase - 0.8)) * 0.9 * minf(pace, 1.0), 0.0, 0.0)
	pose[&"KneeRight"] += Vector3(-maxf(0.0, sin(_phase + PI - 0.8)) * 0.9 * minf(pace, 1.0), 0.0, 0.0)
	pose[&"ShoulderLeft"] += Vector3(-swing * 0.7, 0.0, -0.08)
	pose[&"ShoulderRight"] += Vector3(swing * 0.7, 0.0, 0.08)
	pose[&"ElbowLeft"] += Vector3(0.25 + breath, 0.0, 0.0)
	pose[&"ElbowRight"] += Vector3(0.25 - breath, 0.0, 0.0)
	pose[&"Torso"] += Vector3(breath + 0.12 * pace, sin(_phase) * 0.08 * pace, 0.0)
	# Looks about while it stands, ahead while it walks.
	pose[&"Head"] += Vector3(-breath * 0.6, sin(_age * 0.6) * 0.35 * (1.0 - minf(pace, 1.0)), sin(_age * 0.9) * 0.08)
	if _joints.has(&"Hips"):
		_joints[&"Hips"].position.y = _hips_height + absf(cos(_phase)) * 0.035 * minf(pace, 1.0)
	return pose


## Head and arms hang while stunned.
func _slump(pose: Dictionary[StringName, Vector3]) -> void:
	pose[&"Head"] += Vector3(-0.5, 0.0, sin(_age * 3.0) * 0.25)
	pose[&"Torso"] += Vector3(0.25, 0.0, 0.0)
	pose[&"ShoulderLeft"] += Vector3(0.0, 0.0, -0.15)
	pose[&"ShoulderRight"] += Vector3(0.0, 0.0, 0.15)


## Knocked back by a blow: chest and head thrown back, arms flung up, and slowly coming out of it.
func _flinch(pose: Dictionary[StringName, Vector3]) -> void:
	var left: float = sqrt(_enemy.stagger_share())
	pose[&"Torso"] = _rest[&"Torso"] + Vector3(-0.6, 0.25, 0.0) * left
	pose[&"Head"] = _rest[&"Head"] + Vector3(0.55, -0.3, 0.15) * left
	pose[&"ShoulderLeft"] = _rest[&"ShoulderLeft"] + Vector3(0.7, 0.0, -0.9) * left
	pose[&"ShoulderRight"] = _rest[&"ShoulderRight"] + Vector3(0.4, 0.0, 0.8) * left
	pose[&"HipLeft"] = _rest[&"HipLeft"] + Vector3(-0.35, 0.0, 0.0) * left


func _attack_pose(pose: Dictionary[StringName, Vector3]) -> void:
	var share: float = _enemy.windup_share()
	var striking: float = 1.0 - clampf(_enemy.since_strike / STRIKE_TIME, 0.0, 1.0)
	match style:
		Style.SWORD:
			_swing_pose(pose, share, striking)
		Style.BOW:
			_draw_pose(pose, share, striking)
		Style.GUN:
			_aim_pose(pose, share, striking)
		Style.CANNON:
			_cannon_pose(pose, share, striking)
		Style.STAFF:
			match _enemy.action_name():
				&"summon", &"fireball":
					_raise_both(pose, share)
				&"skulls":
					if share >= 0.0:
						pose[&"ShoulderLeft"] = _rest[&"ShoulderLeft"] + Vector3(2.6 * _ease(share), 0.0, -0.3)
				&"bolt":
					if share >= 0.0:
						pose[&"ShoulderRight"] = _rest[&"ShoulderRight"] + Vector3(1.5 * _ease(share), 0.0, 0.0)
						pose[&"ElbowRight"] = _rest[&"ElbowRight"]
					elif striking > 0.0:
						pose[&"ShoulderRight"] = _rest[&"ShoulderRight"] + Vector3(1.7, 0.0, 0.0)
				_:
					_swing_pose(pose, share, striking)


## The weapon arm goes up and back over the windup, then swings down through the strike.
func _swing_pose(pose: Dictionary[StringName, Vector3], share: float, striking: float) -> void:
	if share >= 0.0:
		var up: float = _ease(share)
		pose[&"ShoulderRight"] = _rest[&"ShoulderRight"] + Vector3(2.7 * up, 0.0, 0.25 * up)
		pose[&"ElbowRight"] = _rest[&"ElbowRight"] + Vector3(0.9 * up, 0.0, 0.0)
		pose[&"Torso"] += Vector3(-0.15 * up, 0.35 * up, 0.0)
	elif striking > 0.0:
		pose[&"ShoulderRight"] = _rest[&"ShoulderRight"] + Vector3(0.9 * striking, 0.0, 0.0)
		pose[&"ElbowRight"] = _rest[&"ElbowRight"]
		pose[&"Torso"] += Vector3(0.3 * striking, -0.35 * striking, 0.0)
		_joints[&"ShoulderRight"].rotation = pose[&"ShoulderRight"]


## The bow arm points forward and the string hand pulls back over the windup, then lets go.
func _draw_pose(pose: Dictionary[StringName, Vector3], share: float, striking: float) -> void:
	if share >= 0.0:
		var up: float = _ease(minf(share * 2.0, 1.0))
		pose[&"ShoulderLeft"] = _rest[&"ShoulderLeft"] + Vector3(1.55 * up, 0.0, 0.0)
		pose[&"ElbowLeft"] = _rest[&"ElbowLeft"] + Vector3(-0.2 * up, 0.0, 0.0)
		pose[&"ShoulderRight"] = _rest[&"ShoulderRight"] + Vector3(1.45 * up, 0.0, -0.3 * up)
		pose[&"ElbowRight"] = _rest[&"ElbowRight"] + Vector3(2.2 * share, 0.0, 0.0)
		pose[&"Torso"] += Vector3(0.0, 0.25 * up, 0.0)
	elif striking > 0.0:
		pose[&"ShoulderLeft"] = _rest[&"ShoulderLeft"] + Vector3(1.55 * striking, 0.0, 0.0)
		pose[&"ShoulderRight"] = _rest[&"ShoulderRight"] + Vector3(1.2 * striking, 0.0, 0.4 * striking)


## The musket, hanging at the right side, comes up to the shoulder, the other hand under its barrel; the shot
## knocks it up.
func _aim_pose(pose: Dictionary[StringName, Vector3], share: float, striking: float) -> void:
	var up: float = _ease(minf(share * 3.0, 1.0)) if share >= 0.0 else striking
	if up <= 0.0:
		return
	var kick: float = striking * 0.35
	pose[&"ShoulderRight"] = _rest[&"ShoulderRight"] + Vector3((1.5 + kick) * up, 0.0, 0.0)
	pose[&"ElbowRight"] = _rest[&"ElbowRight"]
	pose[&"ShoulderLeft"] = _rest[&"ShoulderLeft"] + Vector3((1.35 + kick) * up, 0.0, 0.45 * up)
	pose[&"ElbowLeft"] = _rest[&"ElbowLeft"] + Vector3(0.2 * up, 0.0, 0.0)
	pose[&"Torso"] += Vector3(-0.2 * kick, 0.0, 0.0)


## Both arms hold the cannon at its hip; it leans into the shot and is thrown back by it.
func _cannon_pose(pose: Dictionary[StringName, Vector3], share: float, striking: float) -> void:
	pose[&"ShoulderRight"] = _rest[&"ShoulderRight"] + Vector3(0.55, 0.0, 0.1)
	pose[&"ElbowRight"] = _rest[&"ElbowRight"] + Vector3(0.9, 0.0, 0.0)
	pose[&"ShoulderLeft"] = _rest[&"ShoulderLeft"] + Vector3(0.9, 0.0, 0.5)
	pose[&"ElbowLeft"] = _rest[&"ElbowLeft"] + Vector3(0.7, 0.0, 0.0)
	var lean: float = 0.2 * _ease(share) if share >= 0.0 else -0.5 * striking
	pose[&"Torso"] += Vector3(lean, 0.0, 0.0)


func _raise_both(pose: Dictionary[StringName, Vector3], share: float) -> void:
	if share < 0.0:
		return
	var up: float = _ease(share)
	pose[&"ShoulderLeft"] = _rest[&"ShoulderLeft"] + Vector3(2.8 * up, 0.0, -0.5 * up)
	pose[&"ShoulderRight"] = _rest[&"ShoulderRight"] + Vector3(2.8 * up, 0.0, 0.5 * up)
	pose[&"Head"] += Vector3(0.4 * up, 0.0, 0.0)


static func _ease(share: float) -> float:
	return 1.0 - pow(1.0 - clampf(share, 0.0, 1.0), 2.0)
