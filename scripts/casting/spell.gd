class_name Spell
extends Resource
## Base class for special moves. Entered as a sequence in casting mode.

@export var display_name: String = ""
## What it does, for the item card.
@export_multiline var description: String = ""
## Picture, see [StatIcon].
@export var icon: StringName = &"action_strength"
@export var gloop_cost: float = 0.0
## Button presses that trigger the spell, in order. See [constant InputActions.TOKENS].
@export var command: Array[StringName] = []


## Returns true if the entered sequence ends with this spell's command.
func matches(tokens: Array[InputRecord]) -> bool:
	if command.is_empty() or tokens.size() < command.size():
		return false
	var start: int = tokens.size() - command.size()
	for i: int in command.size():
		if tokens[start + i].action != command[i]:
			return false
	return true


## Performs the spell. The cost has already been paid. [param _source] is the item it comes from; its
## tier counts. May be null.
func cast(_player: Player, _source: ItemInstance) -> void:
	pass
