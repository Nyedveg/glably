class_name ThrowArc
extends Node3D
## While a primed throw is aimed (the right button held), the way it will fly: dots along the arc and a
## ring where it lands, as wide as what it leaves there. Only the thrower sees it. Only looks: it steps
## like [Projectile] does, tick by tick, so the throw follows it.

const DUST_SHADER: Shader = preload("res://shaders/dust.gdshader")

@export var player: Player
## Colour without a zone to take it from.
@export var color: Color = Color(0.92, 0.94, 1.0)
@export var max_dots: int = 40
## Ticks between two dots.
@export var dot_step: int = 2
## Width of the ring without a zone or explosion.
@export var plain_ring: float = 1.0
## No dots this close to the hand, where they would fill the view.
@export var clear_reach: float = 1.5

var _dots: MultiMeshInstance3D = MultiMeshInstance3D.new()
var _ring: ShadowDecal = ShadowDecal.new()
var _material: ShaderMaterial = ShaderMaterial.new()
## Where it lands, and whether it does within its time.
var landing: Vector3 = Vector3.ZERO
var lands: bool = false


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.06
	ball.height = 0.12
	ball.radial_segments = 4
	ball.rings = 2
	_material.shader = DUST_SHADER
	ball.material = _material
	var dots: MultiMesh = MultiMesh.new()
	dots.transform_format = MultiMesh.TRANSFORM_3D
	dots.mesh = ball
	dots.instance_count = max_dots
	dots.visible_instance_count = 0
	_dots.multimesh = dots
	_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dots)
	_ring.texture_albedo = ShadowDecal.pale_ring()
	_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_ring)
	VisualLayers.mark_character(self, player)
	visible = false


func _process(_delta: float) -> void:
	var attack: AttackData = player.combat.primed
	var is_aimed: bool = attack != null and attack.projectile != null and attack.projectile.gravity > 0.0
	visible = is_aimed and player.combat.is_zooming and not player.is_downed()
	if visible:
		trace(attack)


## Works out the arc of a thrown attack from where the player stands and looks.
func trace(attack: AttackData) -> void:
	var data: ProjectileData = player.combat.ability_projectile(attack)
	var tint: Color = data.zone.color if data.zone != null else color
	_material.set_shader_parameter(&"dust_color", tint)
	_ring.modulate = Color(tint, 0.9)
	var step: float = 1.0 / Engine.physics_ticks_per_second
	var feet: Vector3 = player.get_global_transform_interpolated().origin
	var at: Vector3 = player.combat.muzzle_at(feet, player.aim)
	var start: Vector3 = at
	var velocity: Vector3 = CombatController.shot_direction(attack, player.look, 0).normalized() * data.speed
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var dots: MultiMesh = _dots.multimesh
	var count: int = 0
	lands = false
	for tick: int in int(data.lifetime / step):
		velocity += Vector3.DOWN * data.gravity * step
		var next: Vector3 = at + velocity * step
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at, next, HitQuery.WORLD_MASK))
		if not hit.is_empty():
			lands = true
			landing = hit["position"]
			_ring.paint(landing, hit["normal"], _ring_width(data), 1.0)
			break
		at = next
		if tick % dot_step == 0 and count < max_dots and at.distance_to(start) > clear_reach:
			dots.set_instance_transform(count, Transform3D(Basis.IDENTITY, at))
			count += 1
	dots.visible_instance_count = count
	_ring.visible = lands


func _ring_width(data: ProjectileData) -> float:
	if data.zone != null:
		return data.zone.radius * 2.0
	if data.explosion_radius > 0.0:
		return data.explosion_radius * 2.0
	return plain_ring
