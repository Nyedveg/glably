class_name BuildSpell
extends Spell
## Puts up something in front of the caster. With too many, the oldest goes.

## A scene with a [Build] as a direct child of its root.
@export var scene: PackedScene
## How many one player may have, of all kinds together.
@export var limit: int = 2
@export var distance: float = 1.6


func cast(player: Player, source: ItemInstance) -> void:
	var own: Array[Build] = Build.all_of(player)
	for i: int in own.size() - limit + 1:
		own[i].tear_down()
	var made: Node3D = scene.instantiate() as Node3D
	Build.find_in(made).set_up(player, source.quality if source != null else ItemQuality.lowest())
	player.get_parent().add_child(made)
	made.global_position = DropPoint.find(player, player.movement.motor.facing, distance)
	made.reset_physics_interpolation()
