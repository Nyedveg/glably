class_name VisualLayers
extends RefCounted
## Render layers. Everything is on exactly one: the level, the own character, items on the ground or
## other players. So the character viewer can show the own character alone, and shadows can be painted
## on the level alone.

const WORLD: int = 1
const CHARACTER: int = 2
const ITEM: int = 4
const OTHER: int = 8


## Puts a node that belongs to a player and everything below it on the layer of that player. Without
## a player it is the own character.
static func mark_character(node: Node, player: Player = null) -> void:
	_mark(node, OTHER if player != null and player.is_remote else CHARACTER)


## Puts a node and everything below it on the item layer.
static func mark_item(node: Node) -> void:
	_mark(node, ITEM)


static func _mark(node: Node, layer: int) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).layers = layer
	for child: Node in node.get_children():
		_mark(child, layer)
