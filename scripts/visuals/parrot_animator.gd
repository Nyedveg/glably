class_name ParrotAnimator
extends Node
## Only looks: a flying bird's wings beat on pose frames ([PoseClock]), its head looks about and darts forward
## to peck; knocked out, it falls apart into a [BonePile]. Wings are the parts of [member model] named
## Wing..., to the left and right of its middle.

@export var model: Node3D
## Beats a second, shown at twelve poses, and how far the wings swing.
@export var beat_rate: float = 3.4
@export var beat: float = 0.9

var _enemy: Enemy
var _wings: Array[Node3D] = []
var _head: Node3D
var _head_rest: Transform3D
var _pile: BonePile
var _age: float = 0.0
var _was_down: bool = false
var _pose_time: float = 0.0


func _ready() -> void:
	_enemy = get_parent() as Enemy
	for child: Node in model.get_children():
		if child.name.begins_with("Wing"):
			_wings.append(child as Node3D)
	_head = model.get_node("Head") as Node3D
	_head_rest = _head.transform
	_pile = BonePile.new(BonePile.pieces_of(model))
	_age = randf() * 10.0


func _process(delta: float) -> void:
	_pose_time += delta
	if PoseClock.advance(delta):
		_animate(_pose_time)
		_pose_time = 0.0


func _animate(delta: float) -> void:
	_age += delta
	var down: bool = _enemy.is_down()
	if down and not _was_down:
		var from: Vector3 = _enemy.global_position + Vector3.UP
		var ground: Dictionary = _enemy.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 12.0, HitQuery.WORLD_MASK))
		_pile.collapse(_enemy.global_position, ground["position"].y if not ground.is_empty() else _enemy.global_position.y, 0.3)
	elif not down and _was_down:
		_pile.stand()
	_was_down = down
	if down:
		_pile.step(delta)
		return
	var angle: float = sin(_age * beat_rate * TAU) * beat
	for wing: Node3D in _wings:
		wing.rotation.z = angle * signf(wing.position.x)
	var peck: float = 1.0 if _enemy.windup_share() >= 0.0 else 0.0
	_head.transform = _head_rest.translated_local(Vector3(0.0, -0.05, -0.12) * peck)
	_head.rotation.y = sin(_age * 2.3) * 0.5 * (1.0 - peck)
