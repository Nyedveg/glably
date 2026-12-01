class_name StrideAction
extends ClassAction
## Always on: walks faster ([member ClassAction.bonuses]), slides further and loses no speed in slide
## jumps. Lighter from level 10, and harder hitting in the air from level 20.

## Added to the length of slides, 0.6 is 60%.
@export var slide_bonus: float = 0.6

@export_group("Upgrades")
## Gravity from the first upgrade on, relative to normal.
@export var low_gravity: float = 0.8
## Damage of attacks in the air from the second upgrade on, relative to on the ground.
@export var air_damage: float = 1.25


func enter(new_runner: ClassActionRunner) -> void:
	super(new_runner)
	player.movement.motor.keeps_slide_jumps = true


func leave() -> void:
	player.movement.motor.keeps_slide_jumps = false
	player.movement.motor.slide_friction = 1.0
	player.movement.motor.gravity_scale = 1.0


func step(_frame: InputFrame, _delta: float) -> void:
	player.movement.motor.slide_friction = 1.0 / (1.0 + slide_bonus * strength())
	player.movement.motor.gravity_scale = low_gravity if upgrades() >= 1 else 1.0


func damage_factor() -> float:
	return air_damage if upgrades() >= 2 and not player.movement.motor.on_floor else 1.0
