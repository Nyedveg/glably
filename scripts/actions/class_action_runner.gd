class_name ClassActionRunner
extends Node
## Runs the class action of one player.

## The action was performed.
signal used
## There was not enough gloop.
signal failed

@export var player: Player

var action: ClassAction


## Replaces the action. [param definition] may be null.
func set_action(definition: ClassAction) -> void:
	if action != null:
		action.leave()
	action = definition.duplicate() as ClassAction if definition != null else null
	if action != null:
		action.enter(self)


## Processes one tick.
func step(frame: InputFrame, delta: float) -> void:
	if action != null:
		action.step(frame, delta)


## Stops everything, e.g. on respawn.
func reset() -> void:
	if action != null:
		action.reset()


## How far the action is charged, 0 to 1.
func charge() -> float:
	return action.charge() if action != null else 0.0
