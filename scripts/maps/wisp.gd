class_name Wisp
extends Node3D
## A little soul that leaves a fallen enemy and flies to a [BossEncounter]'s door in an arc: a glowing
## green mote with a flaming trail. It moves in the physics tick, since the encounter counts it when it
## arrives, and frees itself there.

signal arrived

const FLAME: Material = preload("res://resources/materials/soul_fire.tres")

## Metres a second along the way, and how high the arc rises at its middle.
@export var speed: float = 7.0
@export var arc_height: float = 2.5

var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _time: float = 0.0
var _duration: float = 1.0


## Sends a wisp from [param from] to [param to], under [param parent].
static func launch(parent: Node, from: Vector3, to: Vector3) -> Wisp:
	var wisp: Wisp = Wisp.new()
	wisp._from = from
	wisp._to = to
	wisp._duration = maxf(from.distance_to(to) / wisp.speed, 0.3)
	parent.add_child(wisp)
	wisp.global_position = from
	wisp.reset_physics_interpolation()
	return wisp


func _ready() -> void:
	var orb: MeshInstance3D = MeshInstance3D.new()
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	sphere.radial_segments = 8
	sphere.rings = 4
	sphere.material = FLAME
	orb.mesh = sphere
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(orb)
	var trail: SoulFlames = SoulFlames.new()
	trail.area = Vector3.ONE * 0.2
	add_child(trail)


func _physics_process(delta: float) -> void:
	_time += delta
	var share: float = minf(_time / _duration, 1.0)
	var sway: Vector3 = Vector3(sin(_time * 7.0), 0.0, cos(_time * 5.0)) * 0.25 * share * (1.0 - share) * 4.0
	global_position = _from.lerp(_to, share) + Vector3.UP * arc_height * 4.0 * share * (1.0 - share) + sway
	if share >= 1.0:
		arrived.emit()
		queue_free()
