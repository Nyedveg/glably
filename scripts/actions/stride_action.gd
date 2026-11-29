class_name StrideAction
extends ClassAction
## Always on: walks faster ([member ClassAction.bonuses]), slides further and loses no speed in slide
## jumps.

## Added to the length of slides, 0.6 is 60%.
@export var slide_bonus: float = 0.6


func enter(new_runner: ClassActionRunner) -> void:
	super(new_runner)
	player.movement.motor.keeps_slide_jumps = true


func leave() -> void:
	player.movement.motor.keeps_slide_jumps = false
	player.movement.motor.slide_friction = 1.0


func step(_frame: InputFrame, _delta: float) -> void:
	player.movement.motor.slide_friction = 1.0 / (1.0 + slide_bonus * strength())
