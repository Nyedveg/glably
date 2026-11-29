class_name MomentumEffect
extends ItemEffect
## Melee damage follows the own speed: weak standing still, strong in a long slide.

## Factor without moving.
@export var standing: float = 0.6
## Added per m/s.
@export var per_speed: float = 0.07
@export var maximum: float = 2.2


func damage_factor(attack: AttackData) -> float:
	if attack.projectile != null:
		return 1.0
	var motor: MovementMotor = player.movement.motor
	var velocity: Vector3 = motor.surface_velocity() if motor.on_floor else motor.body.velocity
	return clampf(standing + velocity.length() * per_speed, standing, maximum)
