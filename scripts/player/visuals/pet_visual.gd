class_name PetVisual
extends EffectVisual
## Shows a [PetEffect]: its model where the pet is (the effect finds the ground or floats it beside its
## wearer), turned the way it goes, hopping or bobbing, and going for what it attacks. Larger for
## better tiers: a third of its model at F, all of it at Void+, where the model is as large as a new
## assassin. Hidden while its wearer is down or unseen. Only looks.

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
@export var smoothing: float = 20.0
@export var bob_height: float = 0.06
@export var bob_speed: float = 7.0
## Seconds of a jump at what it attacks.
@export var lunge_time: float = 0.25
## How much larger it gets for a moment after a special attack.
@export var special_pop: float = 0.3

var _built: Node3D
var _age: float = 0.0
var _lunge_left: float = 0.0
var _target: Vector3 = Vector3.ZERO
var _yaw: float = 0.0
var _pop: float = 0.0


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
	var bob: float = absf(sin(_age * bob_speed)) if on_ground else 0.5 + 0.5 * sin(_age * bob_speed * 0.5)
	_built.position = Vector3.UP * bob * bob_height
	_built.rotation = Vector3(0.0, _yaw, 0.0)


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
