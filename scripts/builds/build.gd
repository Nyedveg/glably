class_name Build
extends Node
## Makes its parent something a player has put up: it belongs to them, lasts a while and can be
## destroyed. Needs [Stats] as a sibling. With friends every machine has one: the owner's decides about it, the
## others' only show it, and help their own player.

const GROUP: StringName = &"builds"

## Seconds.
@export var lifetime: float = 45.0
## Factor for what it does, from the attributes of its owner.
@export var scaling: AttributeValues

var owner_player: Player
var quality: ItemQuality = ItemQuality.lowest()


func _ready() -> void:
	add_to_group(GROUP)
	var stats: Stats = Stats.find_in(get_parent())
	stats.died.connect(tear_down)


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0 or not is_instance_valid(owner_player):
		tear_down()


## Called before it is added.
func set_up(player: Player, new_quality: ItemQuality) -> void:
	owner_player = player
	quality = new_quality
	Stats.find_in(get_parent()).team = player.stats.team
	var further: float = player.stats.total_effect_range()
	if get_parent() is PracticeTurret:
		(get_parent() as PracticeTurret).reach *= further
	elif get_parent() is MendingPost:
		(get_parent() as MendingPost).reach *= further


## Returns a base value with tier and attributes.
func strength_of(base: float) -> float:
	var extra: float = scaling.dot(owner_player.attributes.total) if scaling != null and is_instance_valid(owner_player) else 0.0
	return (base + extra) * quality.multiplier


## Removes it.
func tear_down() -> void:
	if not is_in_group(GROUP):
		return
	if NetSession.current != null and is_instance_valid(owner_player) and owner_player.mirror == null:
		NetSession.current.tell_event(&"torn", [String(get_parent().name)])
	remove_from_group(GROUP)
	get_parent().queue_free()


## Returns what a player has put up, the oldest first.
static func all_of(player: Player) -> Array[Build]:
	var result: Array[Build] = []
	for node: Node in player.get_tree().get_nodes_in_group(GROUP):
		if (node as Build).owner_player == player:
			result.append(node as Build)
	result.sort_custom(func(a: Build, b: Build) -> bool: return a.lifetime < b.lifetime)
	return result


## Returns the Build that is a direct child of [param node], or null.
static func find_in(node: Node) -> Build:
	for child: Node in node.get_children():
		if child is Build:
			return child as Build
	return null
