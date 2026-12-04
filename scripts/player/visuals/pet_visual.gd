class_name PetVisual
extends EffectVisual
## Shows a [PetEffect]: its model where the pet is (the effect finds the ground or floats it beside its
## wearer), turned the way it goes and, on the ground, tilted with it; hopping or bobbing, its wings (parts
## named Wing... and Hind...) fluttering, and going for what it attacks. A special that helps its wearer
## rings a jingle and throws sparkles instead. Larger for better tiers: a third of its model at F, all of it
## at Void+, where the model is as large as a new assassin. Hidden while its wearer is down or unseen. Only
## looks.

## The smallest share of the model, at F.
const SMALLEST: float = 1.0 / 3.0

@export var model: PackedScene
## Hops like something on the ground; otherwise it bobs like something hovering.
@export var on_ground: bool = true
## Jumps at what it attacks; otherwise a streak flies from it to what it hits.
@export var lunges: bool = true
## Colour of the ring of a special attack that hits around its target.
@export var burst_color: Color = Color(0.85, 0.75, 1.0)
## How tightly the picture follows the pet.
@export var smoothing: float = 40.0
@export var bob_height: float = 0.05
@export var bob_speed: float = 7.0
## Seconds of a jump at what it attacks.
@export var lunge_time: float = 0.25
## How much larger it gets for a moment after a special attack.
@export var special_pop: float = 0.3
## How far its wings swing, in radians, and how fast (shown at the pose clock's rate, so 12 is every pose
## the other way).
@export var flutter: float = 0.7
@export var flutter_speed: float = 22.0
## When its special helps its wearer.
@export var jingle: ChipSound = preload("res://resources/sounds/pet_jingle.tres")
@export var sparkle_color: Color = Color(1.0, 0.88, 0.45)

var _built: Node3D
var _age: float = 0.0
var _lunge_left: float = 0.0
var _target: Vector3 = Vector3.ZERO
var _yaw: float = 0.0
var _pop: float = 0.0
## The ground under it, for the tilt.
var _normal: Vector3 = Vector3.UP
## Wings and how they rest.
var _wings: Dictionary[Node3D, Transform3D] = {}
var _sparkles: CPUParticles3D = CPUParticles3D.new()


## Share of its model a pet of this tier is shown at.
static func scale_of(quality: ItemQuality) -> float:
	return lerpf(SMALLEST, 1.0, quality.rank / float(ItemQuality.all().size() - 1))


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_built = model.instantiate() as Node3D
	add_child(_built)
	var pet: PetEffect = effect as PetEffect
	global_position = pet.positions[0]
	pet.struck.connect(_on_struck)
	pet.gifted.connect(_on_gifted)
	for node: Node in _built.find_children("*", "Node3D", true, false):
		if node.name.begins_with("Wing") or node.name.begins_with("Hind"):
			_wings[node as Node3D] = (node as Node3D).transform
	_setup_sparkles()
	VisualLayers.mark_character(self, player)


func _process(delta: float) -> void:
	var pet: PetEffect = effect as PetEffect
	visible = not player.is_downed() and not player.statuses.is_invisible()
	_age += delta
	var wanted: Vector3 = pet.positions[0]
	if _lunge_left > 0.0:
		_lunge_left = maxf(_lunge_left - delta, 0.0)
		# Out to the target and back.
		wanted = wanted.lerp(_target, sin((1.0 - _lunge_left / lunge_time) * PI) * 0.7)
	var next: Vector3 = global_position.lerp(wanted, 1.0 - exp(-smoothing * delta))
	var heading: Vector3 = (_target - next) if _lunge_left > 0.0 else next - global_position
	heading.y = 0.0
	if heading.length() > 0.002:
		_yaw = lerp_angle(_yaw, atan2(-heading.x, -heading.z), 1.0 - exp(-12.0 * delta))
	global_position = next
	_pop = maxf(_pop - delta * 4.0, 0.0)
	scale = Vector3.ONE * scale_of(pet.quality) * (1.0 + special_pop * _pop)
	# Where it is moves smoothly; its bob and turn are shown on pose frames (PoseClock).
	if PoseClock.advance(delta):
		var bob: float = absf(sin(_age * bob_speed)) if on_ground else 0.5 + 0.5 * sin(_age * bob_speed * 0.5)
		_built.position = Vector3.UP * bob * bob_height
		_normal = _normal.lerp(_ground_normal(), 0.5).normalized()
		var facing: Basis = Basis(Vector3.UP, _yaw)
		_built.basis = (Basis(Quaternion(Vector3.UP, _normal)) if not _normal.is_equal_approx(Vector3.UP) else Basis.IDENTITY) * facing
		_flutter()


## The ground it stands on: level for a pet in the air or one that hovers. Only looks.
func _ground_normal() -> Vector3:
	if not on_ground:
		return Vector3.UP
	var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.4, global_position + Vector3.DOWN * 0.3, HitQuery.WORLD_MASK))
	return Vector3.UP if hit.is_empty() or (hit["normal"] as Vector3).y < 0.5 else hit["normal"]


## Wings beat about the body's length, left and right mirrored.
func _flutter() -> void:
	for wing: Node3D in _wings:
		var rest: Transform3D = _wings[wing]
		var side: float = signf(rest.origin.x)
		var beat: float = sin(_age * flutter_speed) * flutter * (0.6 if wing.name.begins_with("Hind") else 1.0)
		wing.transform = Transform3D(Basis(Vector3.BACK, beat * side), Vector3.ZERO) * rest


func _setup_sparkles() -> void:
	var cube: BoxMesh = BoxMesh.new()
	cube.size = Vector3.ONE * 0.06
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = sparkle_color
	cube.material = material
	_sparkles.mesh = cube
	_sparkles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sparkles.emitting = false
	_sparkles.one_shot = true
	_sparkles.amount = 22
	_sparkles.lifetime = 0.8
	_sparkles.explosiveness = 0.9
	_sparkles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_sparkles.emission_sphere_radius = 0.25
	_sparkles.direction = Vector3.UP
	_sparkles.spread = 70.0
	_sparkles.initial_velocity_min = 0.8
	_sparkles.initial_velocity_max = 2.0
	_sparkles.gravity = Vector3(0.0, -1.5, 0.0)
	add_child(_sparkles)


func _on_gifted() -> void:
	_pop = 1.0
	if visible:
		_sparkles.restart()
		jingle.play(self)


func _on_struck(_index: int, target: Vector3) -> void:
	var pet: PetEffect = effect as PetEffect
	_target = target
	if pet.last_was_special:
		_pop = 1.0
		if pet.special_radius > 0.0:
			Pulse.spawn(player.get_parent(), target, pet.special_radius, burst_color)
	if lunges:
		_lunge_left = lunge_time
	elif visible:
		Tracer.spawn(player.get_parent(), global_position + Vector3.UP * 0.3 * scale.y, target)
