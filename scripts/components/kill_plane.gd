class_name KillPlane
extends Area3D
## Ends any [Player] that falls into it for good. Nobody can revive them. With [member catch_at] set it
## catches them instead: they are put there, unhurt and without speed (the estate drops them out of
## its arrival portal into the fountain).

## Optional: where a falling player is put instead of perishing.
@export var catch_at: Node3D


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	var player: Player = body as Player
	# Someone shown from another machine falls there.
	if player == null or player.mirror != null:
		return
	if catch_at == null:
		player.queue_perish()
		return
	player.global_position = catch_at.global_position
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
