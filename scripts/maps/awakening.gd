class_name Awakening
extends Node3D
## Wakes the dormant enemies under [member sleepers]: they climb out one after another. A
## [DungeonRoom] calls [method wake] once a player is past its halfway mark. Once per visit.

@export var sleepers: Node
## Seconds between one rising and the next.
@export var stagger: float = 0.35

var is_awake: bool = false


## Lets every dormant enemy under [member sleepers] rise, one after another.
func wake() -> void:
	if is_awake:
		return
	is_awake = true
	var order: int = 0
	for child: Node in sleepers.get_children():
		var enemy: Enemy = child as Enemy
		if enemy != null and enemy.dormant:
			enemy.rise(order * stagger)
			order += 1
