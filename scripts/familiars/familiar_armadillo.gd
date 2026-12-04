class_name FamiliarArmadillo
extends Familiar
## The painted armadillo: curls up and rolls at its target, through everything on the way, hitting each once a
## roll and throwing them aside. Then it uncurls and comes back.

enum Phase { WALK, CURL, ROLL, REST }

@export_group("Roll")
@export var roll_range: float = 8.0
@export var curl_time: float = 0.35
@export var roll_speed: float = 14.0
@export var roll_time: float = 0.7
@export var rest_time: float = 0.5
## How near the middle of what it rolls through counts.
@export var roll_reach: float = 1.1

var phase: Phase = Phase.WALK
var _phase_left: float = 0.0
var _roll_way: Vector2 = Vector2.ZERO
var _rolled: Array[Node3D] = []


func _wish(target: Node3D) -> Vector2:
	match phase:
		Phase.WALK:
			return super(target)
		Phase.ROLL:
			return _roll_way
	return Vector2.ZERO


func _speed() -> float:
	return roll_speed if phase == Phase.ROLL else speed


func _braking() -> float:
	return 90.0 if phase == Phase.ROLL else braking


func _facing(_target: Node3D, wish: Vector2) -> Vector2:
	return _roll_way if phase in [Phase.CURL, Phase.ROLL] else wish


## Returns true while it is a ball. For looks.
func is_curled() -> bool:
	return phase in [Phase.CURL, Phase.ROLL]


func _advance_hit(delta: float, target: Node3D) -> void:
	_phase_left -= delta
	match phase:
		Phase.WALK:
			if target != null and _wait <= 0.0 and is_on_floor() and _flat_to(target).length() <= roll_range and _can_see(target):
				phase = Phase.CURL
				_phase_left = curl_time
				_roll_way = _flat_to(target).normalized()
		Phase.CURL:
			if target != null:
				_roll_way = _flat_to(target).normalized()
			if _phase_left <= 0.0:
				phase = Phase.ROLL
				_phase_left = roll_time
				_rolled.clear()
		Phase.ROLL:
			for body: Node3D in _prey():
				if not body in _rolled and _flat_to(body).length() <= roll_reach and absf(body.global_position.y - global_position.y) < 1.5:
					_rolled.append(body)
					_strike(body)
			if _phase_left <= 0.0 or is_on_wall():
				phase = Phase.REST
				_phase_left = rest_time
		Phase.REST:
			if _phase_left <= 0.0:
				phase = Phase.WALK
				_wait = interval


func _cancel() -> void:
	super()
	phase = Phase.WALK


func net_values() -> PackedFloat32Array:
	var values: PackedFloat32Array = super()
	values.append(phase)
	return values


func take_net_values(values: PackedFloat32Array) -> void:
	super(values)
	if values.size() > VALUES:
		phase = clampi(int(values[VALUES]), 0, Phase.REST) as Phase
