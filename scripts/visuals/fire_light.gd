class_name FireLight
extends OmniLight3D
## Only looks: a light that flickers like the fire it stands over.

## Share of its energy it swings by, and how fast.
@export var flicker: float = 0.25
@export var speed: float = 9.0

var _energy: float = 1.0
var _age: float = randf() * 10.0


func _ready() -> void:
	_energy = light_energy


func _process(delta: float) -> void:
	_age += delta
	var wave: float = sin(_age * speed) * 0.5 + sin(_age * speed * 2.3 + 1.7) * 0.3 + sin(_age * speed * 0.7 + 4.1) * 0.2
	light_energy = _energy * (1.0 + flicker * wave)
