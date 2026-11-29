class_name Interactable
extends StaticBody3D
## Something in the world that a player uses with the interact key from close by, like a door or a
## merchant. The [Interactor] finds it and tells through [signal Interactor.interacted]; what happens
## then is up to whoever listens.

const GROUP: StringName = &"interactables"

## What the prompt says after the key, e.g. "Enter".
@export var prompt: String = "Use"
## Metres from its origin a player may stand to use it.
@export var reach: float = 2.4


func _ready() -> void:
	add_to_group(GROUP)
