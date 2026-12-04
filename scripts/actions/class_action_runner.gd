class_name ClassActionRunner
extends Node
## Runs the class action of one player, and the shield bash every class has.

## The action was performed.
signal used
## There was not enough gloop.
signal failed

@export var player: Player

## The shield bash of every class, the same for all. A [ShieldBashAction], loaded on first use since its
## script refers back to this one.
const BASH: String = "res://resources/actions/shield_bash.tres"

var action: ClassAction
## The charge told by the machine that plays this player, see [PlayerMirror]; below 0 the action's own.
var shown_charge: float = -1.0
## The player's own copy of [constant BASH].
var bash: ShieldBashAction


## The shield bash every class shares, see [constant BASH].
static func bash_definition() -> ShieldBashAction:
	return load(BASH) as ShieldBashAction


## Replaces the action. [param definition] may be null.
func set_action(definition: ClassAction) -> void:
	if action != null:
		action.leave()
	action = definition.duplicate() as ClassAction if definition != null else null
	if action != null:
		action.enter(self)
	if bash == null:
		bash = bash_definition().duplicate() as ShieldBashAction
		bash.enter(self)


## Processes one tick.
func step(frame: InputFrame, delta: float) -> void:
	if action != null:
		action.step(frame, delta)
	bash.step(frame, delta)


## Stops everything, e.g. on respawn.
func reset() -> void:
	if action != null:
		action.reset()
	if bash != null:
		bash.reset()


## Factor for the damage of attacks, from the class action as things stand, like the Ranger's in the air.
func damage_factor() -> float:
	return action.damage_factor() if action != null else 1.0


## How far the action is charged, 0 to 1.
func charge() -> float:
	if shown_charge >= 0.0:
		return shown_charge
	return action.charge() if action != null else 0.0
