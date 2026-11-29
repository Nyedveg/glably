class_name TeleportDoor
extends Interactable
## A door to another map. Using it saves the character and goes there with it (see [Travel] and
## [GameShell]). It needs the interact key, so nobody walks through by accident.

## The map it leads to.
@export_file("*.tscn") var destination: String = ""
## Written above it.
@export var sign_text: String = ""


func _ready() -> void:
	super()
	var label: Label3D = get_node_or_null("Sign") as Label3D
	if label != null:
		label.text = sign_text
