class_name TrainingDummy
extends StaticBody3D
## Something to hit. Wobbles, and never goes down (its [Stats] are [member Stats.undying]).

@export var tilt_per_damage: float = 0.02
@export var max_tilt: float = 0.5

var _tilt: float = 0.0
var _tilt_velocity: float = 0.0

@onready var _stats: Stats = $Stats
@onready var _pivot: Node3D = $Pivot


func _ready() -> void:
	add_to_group(MapView.TARGET_GROUP)
	_stats.damaged.connect(_on_damaged)


func _process(delta: float) -> void:
	var step: float = minf(delta, 1.0 / 30.0)
	_tilt_velocity += (-_tilt * 160.0 - _tilt_velocity * 9.0) * step
	_tilt += _tilt_velocity * step
	# The wobble runs every frame and is shown on pose frames (PoseClock).
	if PoseClock.advance(delta):
		_pivot.rotation.x = -_tilt


func _on_damaged(amount: float, _type: DamageType.Kind, _is_critical: bool) -> void:
	_tilt_velocity += clampf(amount * tilt_per_damage, 0.1, max_tilt) * 14.0
