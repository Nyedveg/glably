class_name TrainingDummy
extends StaticBody3D
## Something to hit. Wobbles, and recovers after being knocked out.

@export var recover_time: float = 1.5
@export var tilt_per_damage: float = 0.02
@export var max_tilt: float = 0.5

var _tilt: float = 0.0
var _tilt_velocity: float = 0.0
var _recover_left: float = 0.0

@onready var _stats: Stats = $Stats
@onready var _pivot: Node3D = $Pivot


func _ready() -> void:
	add_to_group(MapView.TARGET_GROUP)
	_stats.damaged.connect(_on_damaged)
	_stats.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	if _recover_left > 0.0:
		_recover_left -= delta
		if _recover_left <= 0.0:
			_stats.reset()


func _process(delta: float) -> void:
	var step: float = minf(delta, 1.0 / 30.0)
	var rest: float = 1.3 if _stats.is_dead() else 0.0
	_tilt_velocity += ((rest - _tilt) * 160.0 - _tilt_velocity * 9.0) * step
	_tilt += _tilt_velocity * step
	_pivot.rotation.x = -_tilt


func _on_damaged(amount: float, _type: DamageType.Kind, _is_critical: bool) -> void:
	_tilt_velocity += clampf(amount * tilt_per_damage, 0.1, max_tilt) * 14.0


func _on_died() -> void:
	_recover_left = recover_time
