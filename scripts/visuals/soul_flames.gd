class_name SoulFlames
extends CPUParticles3D
## Only looks: green flames licking up from an undead body, like a skeleton's skull and ribs, or any
## other fire with another [member flame]. They go out while the [Stats] of the body are down. Inside
## the body's scene, which owns it.

const FLAME: Material = preload("res://resources/materials/soul_fire.tres")

## Where the flames rise from: a box this large around the node, which sits where they burn.
@export var area: Vector3 = Vector3(0.3, 0.5, 0.3)
@export var size: float = 0.07
## What the flames are made of: green soul fire, or orange for a hearth or a campfire.
@export var flame: Material = FLAME

var _stats: Stats


func _ready() -> void:
	_stats = Stats.find_in(owner if owner != null else get_parent())
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3.ONE * size
	box.material = flame
	mesh = box
	amount = 16
	lifetime = 0.6
	local_coords = false
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = area * 0.5
	direction = Vector3.UP
	spread = 20.0
	initial_velocity_min = 0.6
	initial_velocity_max = 1.4
	gravity = Vector3(0.0, 1.2, 0.0)
	scale_amount_min = 0.7
	scale_amount_max = 1.3
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	scale_amount_curve = shrink
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_delta: float) -> void:
	emitting = _stats == null or not _stats.is_dead()
