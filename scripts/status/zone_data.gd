class_name ZoneData
extends Resource
## A patch of ground that gives a status to enemies in it.

@export var status: StatusData
@export var radius: float = 3.0
## Seconds.
@export var duration: float = 5.0
@export var color: Color = Color(0.50, 0.85, 0.25)
