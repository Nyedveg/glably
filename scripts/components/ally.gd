class_name Ally
extends Node
## Tags its parent as an ally: whoever fights on the player's side and is shown at the top left of the
## screen (see [AllyList]). Put it next to a [Stats]; every [Player] has one, and so do familiars. Says
## nothing about who may hurt whom, which is [member Stats.team].

const GROUP: StringName = &"allies"

## For those who are no players; they have a username.
@export var display_name: String = ""

## Whose it is, if it belongs to someone: then only they see it.
var keeper: Player
## The tier shown instead of a level, for those without one.
var quality: ItemQuality


func _ready() -> void:
	add_to_group(GROUP)


func title() -> String:
	var player: Player = get_parent() as Player
	return player.username if player != null else display_name


## Its level, or 0 without one.
func level() -> int:
	var player: Player = get_parent() as Player
	return player.progression.level if player != null else 0


func stats() -> Stats:
	return Stats.find_in(get_parent())


## Seconds it still lies down, 0 while it stands.
func down_left() -> float:
	var player: Player = get_parent() as Player
	return player.down_left if player != null and player.is_downed() else 0.0


## Returns true for someone else on the player's side who is anybody's ally, or the player's own.
func is_of(player: Player) -> bool:
	var is_lost: bool = get_parent().is_queued_for_deletion() or (get_parent() is Player and (get_parent() as Player).is_gone)
	return get_parent() != player and not is_lost and (keeper == null or keeper == player) and stats().is_ally(player.stats.team)


## Returns the allies of a player: other players first, then what belongs to them, oldest first.
static func all_of(player: Player) -> Array[Ally]:
	var found: Array[Ally] = []
	var owned: Array[Ally] = []
	for node: Node in player.get_tree().get_nodes_in_group(GROUP):
		var ally: Ally = node as Ally
		if ally.is_of(player):
			if ally.keeper == null:
				found.append(ally)
			else:
				owned.append(ally)
	found.append_array(owned)
	return found
