class_name EnemySpawn
extends Marker3D
## Where a dungeon puts one enemy, rolled by weight for the players there when the dungeon starts (see
## [DungeonLayout] and [DungeonScaling]). The enemy goes beside it, under the same parent.

## What may stand here; empty for the dungeon's own pool.
@export var pool: Array[PackedScene] = []
## Lies under the ground until its room wakes (see [Awakening]).
@export var dormant: bool = true
## Never walks from here, like a caster on a roof.
@export var posted: bool = false

## The enemy rolled here, once the dungeon has started.
var enemy: Enemy
