class_name StuckShot
extends Node3D
## Only looks: what a shot leaves in a wall or the floor for [member ProjectileData.stick_time]
## seconds. Arrows, bolts, knives and the like stay stuck where they hit; a bullet leaves a hole.

## Seconds it takes to go at the end.
const FADE: float = 0.4
## How far a stuck shot sinks in beyond where it touched.
const SINK: float = 0.08
const HOLE_SIZE: float = 0.12

var _time_left: float = 0.0
var _hole: Decal


## Leaves what [param data] leaves. [param at] is the projectile as it touched [param surface], a
## point and its normal.
static func leave(parent: Node, data: ProjectileData, at: Transform3D, surface: Vector3, normal: Vector3) -> StuckShot:
	var shot: StuckShot = StuckShot.new()
	shot._time_left = data.stick_time
	parent.add_child(shot)
	if data.hitscan or data.model == null:
		shot._hole = Decal.new()
		shot._hole.texture_albedo = ShadowDecal.disc()
		shot._hole.size = Vector3(HOLE_SIZE, 0.1, HOLE_SIZE)
		shot._hole.layers = VisualLayers.WORLD
		shot._hole.cull_mask = VisualLayers.WORLD
		shot.add_child(shot._hole)
		# A decal paints along its -Y: into the surface.
		var side: Vector3 = Vector3.RIGHT if absf(normal.x) < 0.9 else Vector3.FORWARD
		var right: Vector3 = side.cross(normal).normalized()
		shot.global_transform = Transform3D(Basis(right, normal, right.cross(normal)), surface)
	else:
		shot.add_child(data.model.instantiate())
		shot.global_transform = at.translated(-at.basis.z * (data.radius + SINK))
		shot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return shot


func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		queue_free()
	elif _time_left < FADE:
		if _hole != null:
			_hole.modulate.a = _time_left / FADE
		else:
			scale = Vector3.ONE * maxf(_time_left / FADE, 0.01)
