class_name StatZone
extends Area3D
## Changes the [Stats] of everything standing inside, every second.

## Health lost per second. 0 disables it.
@export var damage_per_second: float = 0.0
## Gloop gained per second. 0 disables it.
@export var gloop_per_second: float = 0.0


func _physics_process(delta: float) -> void:
	for body: Node3D in get_overlapping_bodies():
		var stats: Stats = Stats.find_in(body)
		if stats == null:
			continue
		stats.take_damage(damage_per_second * delta, Stats.NO_SOURCE, DamageType.Kind.ENVIRONMENT)
		stats.add_gloop(gloop_per_second * delta)
