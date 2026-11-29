class_name Tracer
extends MeshInstance3D
## A short streak where a hitscan shot went. Only looks.

const WIDTH: float = 0.035
## Seconds it is seen.
const TIME: float = 0.07
const MATERIAL: Material = preload("res://resources/materials/brass.tres")

var _left: float = TIME


## Draws a streak from [param from] to [param to].
static func spawn(parent: Node, from: Vector3, to: Vector3) -> Tracer:
	var tracer: Tracer = Tracer.new()
	var line: BoxMesh = BoxMesh.new()
	line.size = Vector3(WIDTH, WIDTH, 1.0)
	line.material = MATERIAL
	tracer.mesh = line
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tracer.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	parent.add_child(tracer)
	var length: float = from.distance_to(to)
	if length < 0.05:
		tracer.visible = false
		return tracer
	var up: Vector3 = Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT
	tracer.global_transform = Transform3D(Basis.looking_at(to - from, up) * Basis.from_scale(Vector3(1.0, 1.0, length)), (from + to) * 0.5)
	return tracer


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
