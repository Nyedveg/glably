class_name PaintSpell
extends Spell
## Paints a [Familiar] beside the caster, in place of the oldest once there are [member most]. The better the
## brush, the stronger the creature: the last of [member familiars] whose rank in [member from_ranks] the brush
## reaches.

@export var familiars: Array[PackedScene] = []
## The lowest tier rank of each, the first 0.
@export var from_ranks: PackedInt32Array = PackedInt32Array([0])
@export var distance: float = 1.8
## How many may stand at once.
@export_range(1, 6) var most: int = 3


## Returns the creature a brush of a tier paints.
func familiar_of(quality: ItemQuality) -> PackedScene:
	var found: PackedScene = null
	for i: int in mini(familiars.size(), from_ranks.size()):
		if quality.rank >= from_ranks[i]:
			found = familiars[i]
	return found


func cast(player: Player, source: ItemInstance) -> void:
	if NetSession.is_guest():
		# The host has it, like everything that walks about.
		WorldLink.ask(null, &"paint", [NetCheck.name_of(self, NetCheck.SPELLS)])
		return
	var before: Array[Familiar] = Familiar.all_of(player)
	if before.size() >= most:
		before[0].leave()
	var made: Familiar = familiar_of(source.quality if source != null else ItemQuality.lowest()).instantiate() as Familiar
	made.set_up(player, source)
	player.get_parent().add_child(made)
	# Beside the ones before, not into them.
	var ahead: Vector2 = player.movement.motor.facing.rotated(0.9 * (before.size() % most))
	made.global_position = DropPoint.find(player, ahead, distance) + Vector3.UP * 0.1
	made.reset_physics_interpolation()
	WorldLink.explode(player.get_parent(), HitQuery.center_of(made), 0.8, made.paint_colors)
