class_name BonePile
extends RefCounted
## Only looks: the loose parts of a body (bones, a weapon) falling into a heap on the ground, lying there
## and then sinking into it. [method stand] puts every part back where it was. Real randomness: the heap
## is only looks.

## Seconds the parts take to fall, lie before they sink, and take to sink.
const FALL_TIME: float = 0.45
const SINK_DELAY: float = 3.5
const SINK_TIME: float = 2.5
## How deep they sink before they are hidden.
const SINK_DEPTH: float = 0.6

var _pieces: Array[Node3D] = []
var _rest: Array[Transform3D] = []
var _from: Array[Transform3D] = []
var _to: Array[Transform3D] = []
## Seconds since it collapsed; negative while standing.
var _age: float = -1.0


func _init(pieces: Array[Node3D]) -> void:
	_pieces = pieces
	for piece: Node3D in pieces:
		_rest.append(piece.transform)


## Lets every part fall to a heap around [param center], on the ground at [param ground] (a height).
## [param spread] is how far out the heap reaches.
func collapse(center: Vector3, ground: float, spread: float = 0.5) -> void:
	_age = 0.0
	_from.clear()
	_to.clear()
	for piece: Node3D in _pieces:
		var was: Transform3D = piece.global_transform
		piece.top_level = true
		piece.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		piece.global_transform = was
		_from.append(was)
		var offset: Vector2 = Vector2.from_angle(randf() * TAU) * randf_range(0.05, spread)
		# Lying down: a part's long side (its Y) along the ground, turned any way.
		var lying: Basis = Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5 + randf_range(-0.4, 0.4))
		var at: Vector3 = Vector3(center.x + offset.x, ground + randf_range(0.03, 0.12), center.z + offset.y)
		_to.append(Transform3D(lying.scaled(was.basis.get_scale()), at))


## Moves the parts on. Call every frame while collapsed.
func step(delta: float) -> void:
	if _age < 0.0:
		return
	_age += delta
	var fall: float = clampf(_age / FALL_TIME, 0.0, 1.0)
	var sink: float = clampf((_age - FALL_TIME - SINK_DELAY) / SINK_TIME, 0.0, 1.0) * SINK_DEPTH
	for i: int in _pieces.size():
		var placed: Transform3D = _from[i].interpolate_with(_to[i], fall * fall)
		placed.origin.y -= sink
		_pieces[i].global_transform = placed
		_pieces[i].visible = sink < SINK_DEPTH


## Puts every part back on the body.
func stand() -> void:
	_age = -1.0
	for i: int in _pieces.size():
		var piece: Node3D = _pieces[i]
		piece.top_level = false
		piece.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
		piece.transform = _rest[i]
		piece.visible = true
		piece.reset_physics_interpolation()


## Returns true while the parts lie in a heap (or have sunk).
func is_lying() -> bool:
	return _age >= 0.0


## Returns true once the heap has sunk out of sight.
func has_sunk() -> bool:
	return _age >= FALL_TIME + SINK_DELAY + SINK_TIME


## The parts of a model that fall apart: every mesh, except that a node named "Weapon" falls whole.
static func pieces_of(model: Node) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for child: Node in model.get_children():
		if child.name == &"Weapon" and child is Node3D:
			found.append(child as Node3D)
			continue
		if child is MeshInstance3D:
			found.append(child as Node3D)
		found.append_array(pieces_of(child))
	return found
