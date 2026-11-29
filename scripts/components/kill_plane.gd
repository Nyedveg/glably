class_name KillPlane
extends Area3D
## Ends any [Player] that falls into it for good. Nobody can revive them.


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		(body as Player).queue_perish()
