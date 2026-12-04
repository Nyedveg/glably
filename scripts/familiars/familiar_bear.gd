class_name FamiliarBear
extends Familiar
## The painted bear: swipes at everything in front of it, and roars now and then, which makes every enemy
## around go for it instead of its owner.

@export_group("Bear")
## Everything this near its paw is hit.
@export var swipe_radius: float = 1.5
@export var roar_radius: float = 9.0
@export var roar_interval: float = 9.0
@export var taunt: StatusData = preload("res://resources/statuses/taunted.tres")
@export var roar_color: Color = Color(0.95, 0.45, 0.6)
@export var roar_sound: ChipSound = preload("res://resources/sounds/bull_bellow.tres")

## Seconds since it last roared, for looks.
var since_roar: float = INF
var _roar_wait: float = 1.0


func _advance_hit(delta: float, target: Node3D) -> void:
	since_roar += delta
	_roar_wait = maxf(_roar_wait - delta, 0.0)
	if target != null and _roar_wait <= 0.0 and _hit_in < 0.0 and _flat_to(target).length() <= roar_radius:
		_roar()
	super(delta, target)


func _roar() -> void:
	_roar_wait = roar_interval
	since_roar = 0.0
	for body: Node3D in _prey():
		var statuses: Statuses = Statuses.find_in(body)
		if statuses != null and body.global_position.distance_to(global_position) <= roar_radius:
			# From itself, not from its owner: whoever is taunted comes to the bear.
			statuses.apply(taunt, self)
	WorldLink.ring(get_parent(), global_position, roar_radius, roar_color)
	WorldLink.sound(roar_sound, self)


## One swipe for all in front of it.
func _strike(target: Node3D) -> void:
	var paw: Vector3 = global_position + global_position.direction_to(target.global_position) * reach * 0.6
	for body: Node3D in _prey():
		if body == target or body.global_position.distance_to(paw) <= swipe_radius:
			super._strike(body)


func net_values() -> PackedFloat32Array:
	var values: PackedFloat32Array = super()
	values.append(since_roar)
	return values


func take_net_values(values: PackedFloat32Array) -> void:
	super(values)
	if values.size() > VALUES:
		since_roar = values[VALUES]
