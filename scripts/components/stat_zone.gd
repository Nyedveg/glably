class_name StatZone
extends Area3D
## Changes the [Stats] of everything standing inside, every second, and may keep a status on them.

## Health lost per second. 0 disables it.
@export var damage_per_second: float = 0.0
## Gloop gained per second. 0 disables it.
@export var gloop_per_second: float = 0.0
## Health healed per second (healing received counts), like the estate's fountain. 0 disables it.
@export var health_per_second: float = 0.0
## Optional: given anew every tick to all inside, so it lasts its time after they leave (the ghastly
## room's silence).
@export var status: StatusData


func _physics_process(delta: float) -> void:
	for body: Node3D in get_overlapping_bodies():
		var stats: Stats = Stats.find_in(body)
		if stats == null:
			continue
		stats.take_damage(damage_per_second * delta, Stats.NO_SOURCE, DamageType.Kind.ENVIRONMENT)
		stats.add_gloop(gloop_per_second * delta)
		stats.heal(health_per_second * delta)
		var statuses: Statuses = Statuses.find_in(body)
		if status != null and statuses != null:
			statuses.apply(status)
