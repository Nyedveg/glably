class_name LightningArc
extends Node3D
## Only looks: a jagged bolt between two points, like a chain jumping from one enemy to the next. It
## flickers into new shapes and is gone after [constant DURATION]. Frees itself.

const DURATION: float = 0.3
## Seconds between two shapes.
const FLICKER: float = 0.05
const SEGMENTS: int = 6
## Largest sideways kink, in metres, for a bolt of [constant JITTER_LENGTH] or longer.
const JITTER: float = 0.25
const JITTER_LENGTH: float = 3.0
const THICKNESS: float = 0.09
const MATERIAL: Material = preload("res://resources/materials/storm.tres")

var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _flicker_left: float = 0.0
var _bars: Array[MeshInstance3D] = []


## Shows a bolt from [param from] to [param to], under [param parent].
static func spawn(parent: Node, from: Vector3, to: Vector3) -> LightningArc:
	var arc: LightningArc = LightningArc.new()
	arc._from = from
	arc._to = to
	parent.add_child(arc)
	return arc


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(THICKNESS, THICKNESS, 1.0)
	box.material = MATERIAL
	for i: int in SEGMENTS:
		var bar: MeshInstance3D = MeshInstance3D.new()
		bar.mesh = box
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bar)
		_bars.append(bar)
	_reshape()


func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		queue_free()
		return
	_flicker_left -= delta
	if _flicker_left <= 0.0:
		_reshape()


## A new jagged path between the two ends. Real randomness: this is only looks.
func _reshape() -> void:
	_flicker_left = FLICKER
	var along: Vector3 = _to - _from
	if along.length() < 0.01:
		return
	var side: Vector3 = along.cross(Vector3.UP)
	side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	var up: Vector3 = side.cross(along).normalized()
	var kink: float = JITTER * minf(along.length() / JITTER_LENGTH, 1.0)
	var points: Array[Vector3] = [_from]
	for i: int in range(1, SEGMENTS):
		var offset: Vector3 = (side * randf_range(-1.0, 1.0) + up * randf_range(-1.0, 1.0)) * kink
		points.append(_from + along * (float(i) / SEGMENTS) + offset)
	points.append(_to)
	for i: int in SEGMENTS:
		var piece: Vector3 = points[i + 1] - points[i]
		var turn: Vector3 = Vector3.UP if absf(piece.normalized().y) < 0.99 else Vector3.RIGHT
		var basis_of: Basis = Basis.looking_at(piece, turn) * Basis.from_scale(Vector3(1.0, 1.0, piece.length()))
		_bars[i].global_transform = Transform3D(basis_of, (points[i] + points[i + 1]) * 0.5)
