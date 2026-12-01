class_name StatusEffects
extends Node3D
## Only looks: what a body's statuses do to it, shown on it. Burning sends up embers, poison little green
## skulls, slowness circles white swirls around the body, and a stun circles stars around the head.
## Reads the [Statuses] beside it every frame; hidden while the body is invisible. A child of the body.

const EMBER: Material = preload("res://resources/materials/ember.tres")
const SKULL: Material = preload("res://resources/materials/skull.tres")
const EYES: Material = preload("res://resources/materials/pupil.tres")
const SWIRL: Material = preload("res://resources/materials/snow.tres")
const STAR: Material = preload("res://resources/materials/storm.tres")

## Top of the head above the body's origin, at normal size. Stars circle just above it.
@export var head_height: float = 1.3
## How far the body reaches out from its middle, at normal size. Embers rise just outside it and
## swirls circle further out.
@export var body_radius: float = 0.4
## How far out the stars circle over the head, at normal size.
@export var star_radius: float = 0.35
@export var star_count: int = 4
@export var swirl_count: int = 3
## Turns a second of the rings, and of each star or swirl about itself.
@export var ring_speed: float = 3.5
@export var spin_speed: float = 7.0

static var _skull_mesh: ArrayMesh
static var _star_mesh: ArrayMesh
static var _swirl_mesh: ArrayMesh

var _statuses: Statuses
var _stats: Stats
var _embers: CPUParticles3D = CPUParticles3D.new()
var _skulls: CPUParticles3D = CPUParticles3D.new()
var _stars: Node3D = Node3D.new()
var _swirls: Node3D = Node3D.new()
var _age: float = 0.0


func _notification(what: int) -> void:
	# Freed before it was ever ready, like a scene only looked into: its parts were never added.
	if what == NOTIFICATION_PREDELETE:
		for part: Node3D in [_embers, _skulls, _stars, _swirls]:
			if is_instance_valid(part) and part.get_parent() == null:
				part.free()


func _ready() -> void:
	_statuses = Statuses.find_in(get_parent())
	_stats = Stats.find_in(get_parent())
	_setup_embers()
	_setup_skulls()
	_fill_ring(_stars, star_count, star_mesh(), star_radius)
	_stars.position.y = head_height + 0.12
	_fill_ring(_swirls, swirl_count, swirl_mesh(), body_radius + 0.3)
	_swirls.position.y = head_height * 0.45
	for node: Node3D in [_embers, _skulls, _stars, _swirls]:
		add_child(node)
	_stars.visible = false
	_swirls.visible = false
	var owner_player: Player = get_parent() as Player
	if owner_player != null:
		VisualLayers.mark_character(self, owner_player)


func _process(delta: float) -> void:
	if _statuses == null:
		return
	_age += delta
	var hidden: bool = _statuses.is_invisible()
	_embers.emitting = not hidden and (_statuses.has(&"burning") or _statuses.has(&"hellfire"))
	_skulls.emitting = not hidden and (_statuses.has(&"poisoned") or _statuses.has(&"infected"))
	_stars.visible = not hidden and _statuses.is_stunned()
	_swirls.visible = not hidden and _statuses.has(&"slowed")
	scale = Vector3.ONE * (_stats.total_size() if _stats != null else 1.0)
	_stars.rotation.y += ring_speed * delta
	_swirls.rotation.y -= ring_speed * 0.6 * delta
	for ring: Node3D in [_stars, _swirls]:
		for i: int in ring.get_child_count():
			var piece: Node3D = ring.get_child(i) as Node3D
			piece.rotation.y += spin_speed * delta
			piece.position.y = sin(_age * 4.0 + i * 2.1) * 0.05


## Whether each effect shows now: embers, skulls, stars, swirls. For tests.
func shown() -> Array[bool]:
	return [_embers.emitting, _skulls.emitting, _stars.visible, _swirls.visible]


func _setup_embers() -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3.ONE * 0.07
	box.material = EMBER
	_setup_particles(_embers, box, 14, 0.7, head_height * 0.45, 0.3)
	# From all around the body's surface, not inside it.
	_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_embers.emission_ring_axis = Vector3.UP
	_embers.emission_ring_height = head_height * 0.8
	_embers.emission_ring_radius = body_radius + 0.1
	_embers.emission_ring_inner_radius = body_radius
	_embers.spread = 30.0
	_embers.initial_velocity_min = 0.8
	_embers.initial_velocity_max = 1.8
	_embers.gravity = Vector3(0.0, 1.0, 0.0)
	_embers.scale_amount_min = 0.6
	_embers.scale_amount_max = 1.2


func _setup_skulls() -> void:
	_setup_particles(_skulls, skull_mesh(), 3, 1.4, head_height * 0.8, 0.25)
	_skulls.spread = 15.0
	_skulls.initial_velocity_min = 0.3
	_skulls.initial_velocity_max = 0.6
	_skulls.gravity = Vector3(0.0, 0.2, 0.0)
	_skulls.scale_amount_min = 1.5
	_skulls.scale_amount_max = 1.5


func _setup_particles(particles: CPUParticles3D, mesh: Mesh, count: int, life: float, height: float, spread_radius: float) -> void:
	particles.mesh = mesh
	particles.amount = count
	particles.lifetime = life
	particles.local_coords = false
	particles.emitting = false
	particles.position.y = height
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = spread_radius
	particles.direction = Vector3.UP
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fade: Curve = Curve.new()
	fade.add_point(Vector2(0.0, 0.4))
	fade.add_point(Vector2(0.2, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	particles.scale_amount_curve = fade


func _fill_ring(ring: Node3D, count: int, mesh: Mesh, radius: float) -> void:
	for i: int in count:
		var piece: MeshInstance3D = MeshInstance3D.new()
		piece.mesh = mesh
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var angle: float = TAU * i / count
		piece.position = Vector3(cos(angle), 0.0, sin(angle)) * radius
		ring.add_child(piece)


## A tiny green skull of boxes, with dark eyes on all four sides so that it looks at you from anywhere.
static func skull_mesh() -> ArrayMesh:
	if _skull_mesh != null:
		return _skull_mesh
	_skull_mesh = ArrayMesh.new()
	var bone: SurfaceTool = SurfaceTool.new()
	bone.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box(bone, Vector3(0.12, 0.1, 0.12), Vector3(0.0, 0.02, 0.0), Basis.IDENTITY)
	_append_box(bone, Vector3(0.08, 0.04, 0.08), Vector3(0.0, -0.05, 0.0), Basis.IDENTITY)
	bone.commit(_skull_mesh)
	_skull_mesh.surface_set_material(0, SKULL)
	var eyes: SurfaceTool = SurfaceTool.new()
	eyes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in 4:
		var turn: Basis = Basis(Vector3.UP, side * PI * 0.5)
		for x: float in [-0.028, 0.028]:
			_append_box(eyes, Vector3.ONE * 0.03, turn * Vector3(x, 0.025, 0.055), turn)
	eyes.commit(_skull_mesh)
	_skull_mesh.surface_set_material(1, EYES)
	return _skull_mesh


## A flat five-pointed star, in two crossed planes and seen from both sides.
static func star_mesh() -> ArrayMesh:
	if _star_mesh != null:
		return _star_mesh
	var outline: PackedVector2Array = []
	for i: int in 10:
		var angle: float = PI * 0.5 + TAU * i / 10.0
		outline.append(Vector2(cos(angle), sin(angle)) * (0.075 if i % 2 == 0 else 0.032))
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for plane: Basis in [Basis.IDENTITY, Basis(Vector3.UP, PI * 0.5)]:
		for i: int in outline.size():
			var a: Vector2 = outline[i]
			var b: Vector2 = outline[(i + 1) % outline.size()]
			_two_sided(tool, plane * Vector3.ZERO, plane * Vector3(a.x, a.y, 0.0), plane * Vector3(b.x, b.y, 0.0))
	_star_mesh = tool.commit()
	_star_mesh.surface_set_material(0, STAR)
	return _star_mesh


## A flat spiral ribbon of a turn and a quarter, in two crossed planes and seen from both sides.
static func swirl_mesh() -> ArrayMesh:
	if _swirl_mesh != null:
		return _swirl_mesh
	const STEPS: int = 16
	const WIDTH: float = 0.014
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for plane: Basis in [Basis.IDENTITY, Basis(Vector3.UP, PI * 0.5)]:
		var inner: Array[Vector3] = []
		var outer: Array[Vector3] = []
		for i: int in STEPS + 1:
			var along: float = float(i) / STEPS
			var angle: float = along * TAU * 1.25
			var radius: float = 0.015 + 0.06 * along
			var out: Vector2 = Vector2(cos(angle), sin(angle))
			inner.append(plane * Vector3(out.x * radius, out.y * radius, 0.0))
			outer.append(plane * Vector3(out.x * (radius + WIDTH), out.y * (radius + WIDTH), 0.0))
		for i: int in STEPS:
			_two_sided(tool, inner[i], outer[i], outer[i + 1])
			_two_sided(tool, inner[i], outer[i + 1], inner[i + 1])
	_swirl_mesh = tool.commit()
	_swirl_mesh.surface_set_material(0, SWIRL)
	return _swirl_mesh


static func _append_box(tool: SurfaceTool, size: Vector3, center: Vector3, turn: Basis) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	tool.append_from(box, 0, Transform3D(turn, center))


## One triangle, front and back.
static func _two_sided(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal: Vector3 = (b - a).cross(c - a).normalized()
	for corner: Vector3 in [a, b, c]:
		tool.set_normal(normal)
		tool.add_vertex(corner)
	for corner: Vector3 in [a, c, b]:
		tool.set_normal(-normal)
		tool.add_vertex(corner)
