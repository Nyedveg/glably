class_name BuildSpell
extends Spell
## Puts up something in front of the caster. With too many, the oldest goes.

## A scene with a [Build] as a direct child of its root.
@export var scene: PackedScene
## How many one player may have, of all kinds together.
@export var limit: int = 2
@export var distance: float = 1.6


func cast(player: Player, source: ItemInstance) -> void:
	var quality: ItemQuality = source.quality if source != null else ItemQuality.lowest()
	var at: Vector3 = DropPoint.find(player, player.movement.motor.facing, distance)
	# The same name on every machine of a game with friends.
	var known_as: String = "Build%d_%d" % [NetSession.current.id_of(player) if NetSession.current != null else 0, Engine.get_physics_frames()]
	put_up(player, quality, known_as, at)
	if NetSession.current != null:
		NetSession.current.tell_event(&"built", [NetCheck.name_of(self, NetCheck.SPELLS), known_as, at, quality.rank])


## Puts it up at a point. Friends' machines do the same when they hear of it.
func put_up(player: Player, quality: ItemQuality, known_as: String, at: Vector3) -> void:
	var own: Array[Build] = Build.all_of(player)
	for i: int in own.size() - limit + 1:
		own[i].tear_down()
	var made: Node3D = scene.instantiate() as Node3D
	made.name = known_as
	Build.find_in(made).set_up(player, quality)
	player.get_parent().add_child(made)
	made.global_position = at
	made.reset_physics_interpolation()
