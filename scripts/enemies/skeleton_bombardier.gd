class_name SkeletonBombardier
extends Enemy
## A small skeleton with a powder barrel for a chest. It runs at its target, stops near it for
## [constant Telegraph.TIME] while its fuse hisses and the barrel glows, then lunges and blows up on whatever
## it runs into, or where it lands. Knocked out it blows up too, at once. The blast knows no friends: it hurts
## enemies as hard as players.

enum Phase { RUN, FUSE, LUNGE }

@export_group("Blast")
## Stops to light its fuse this near a target it sees.
@export var fuse_range: float = 4.5
@export var fuse_time: float = Telegraph.TIME
@export var lunge_speed: float = 13.0
@export var lunge_lift: float = 4.5
## Blows up after this long in a lunge, whatever happens.
@export var lunge_time: float = 0.9
@export var blast_damage: float = 40.0
@export var blast_radius: float = 3.0
## Share of the damage at the edge.
@export_range(0.0, 1.0, 0.05) var blast_edge: float = 0.4
@export var blast_knockback: float = 14.0
## Only looks: shown while the fuse burns, blinking faster and faster.
@export var glow: Node3D
@export var hiss_sound: ChipSound = preload("res://resources/sounds/fuse_hiss.tres")

var phase: Phase = Phase.RUN
var _phase_left: float = 0.0
var _lunge_way: Vector2 = Vector2.ZERO
var _has_burst: bool = false


func _wish(target: Node3D) -> Vector2:
	match phase:
		Phase.FUSE:
			return Vector2.ZERO
		Phase.LUNGE:
			return _lunge_way
	return super(target)


func _speed() -> float:
	return lunge_speed if phase == Phase.LUNGE else speed


func _braking() -> float:
	return 200.0 if phase == Phase.LUNGE else braking


func _facing(target: Node3D, wish: Vector2) -> Vector2:
	if phase == Phase.LUNGE:
		return _lunge_way
	return _flat_to(target).normalized() if target != null and phase == Phase.FUSE else wish


func _advance_hit(delta: float, target: Node3D) -> void:
	_phase_left -= delta
	match phase:
		Phase.RUN:
			if target != null and is_on_floor() and _flat_to(target).length() <= fuse_range and _can_see(target):
				phase = Phase.FUSE
				_phase_left = fuse_time
				WorldLink.sound(hiss_sound, self)
		Phase.FUSE:
			if _phase_left <= 0.0:
				_lunge_way = _flat_to(target).normalized() if target != null else Vector2(-sin(facing_yaw), -cos(facing_yaw))
				phase = Phase.LUNGE
				_phase_left = lunge_time
				velocity.y = lunge_lift
		Phase.LUNGE:
			if _phase_left <= 0.0 or _touches():
				burst()


func _after_move(_delta: float) -> void:
	# Into a wall, or down again after the leap.
	if phase == Phase.LUNGE and (is_on_wall() or (is_on_floor() and _phase_left < lunge_time - 0.15)):
		burst()


## A stun or a blow puts the fuse out; what is already flying goes off all the same.
func _cancel() -> void:
	super()
	if phase == Phase.FUSE:
		phase = Phase.RUN


## Blows up, once, and is gone with it.
func burst() -> void:
	if _has_burst or not NetSession.decides(self):
		return
	WorldLink.tell(self, &"blast")
	_blast()
	_stats.die()


## The blast, on every machine: each hurts and throws those it decides about.
func _blast() -> void:
	_has_burst = true
	phase = Phase.RUN
	var center: Vector3 = HitQuery.center_of(self)
	# Whoever knocked it out gets what its blast does to its friends.
	var killer: Node3D = _stats.get_last_attacker()
	if not killer is Player:
		killer = self
	for body: Node3D in HitQuery.find(get_world_3d(), center, blast_radius, center, [get_rid()]):
		if not NetSession.decides(body):
			continue
		var is_prey: bool = body.is_in_group(PREY)
		var share: float = lerpf(1.0, blast_edge, clampf((HitQuery.center_of(body).distance_to(center) - 0.6) / blast_radius, 0.0, 1.0))
		var hit: Hit = Hit.make(blast_damage * share, DamageType.Kind.FIRE, center, self if is_prey else killer)
		hit.team = &""
		Stats.find_in(body).take_hit(hit)
	Knockback.explode(get_world_3d(), center, blast_radius, blast_knockback, [get_rid()], false)
	Explosion.spawn(get_parent(), center, blast_radius)


func take_moment(kind: StringName, args: Array) -> void:
	if kind == &"blast":
		_blast()
	else:
		super(kind, args)


func net_values() -> PackedFloat32Array:
	var values: PackedFloat32Array = super()
	values.append_array([float(phase), _phase_left])
	return values


func take_net_values(values: PackedFloat32Array) -> void:
	super(values)
	if values.size() >= VALUES + 2:
		phase = clampi(int(values[VALUES]), 0, Phase.LUNGE) as Phase
		_phase_left = values[VALUES + 1]


func _on_died() -> void:
	super()
	burst()


func _begin_rise() -> void:
	_has_burst = false
	phase = Phase.RUN
	super()


func _process(delta: float) -> void:
	super(delta)
	if glow != null:
		var burning: float = 1.0 - _phase_left / maxf(fuse_time, 0.01) if phase == Phase.FUSE else (1.0 if phase == Phase.LUNGE else 0.0)
		# Blinks faster towards the end, and stays lit in the leap.
		glow.visible = not is_down() and (phase == Phase.LUNGE or (burning > 0.0 and fmod(burning * burning * 7.0, 1.0) > 0.5))


func _touches() -> bool:
	for body: Node3D in _prey():
		if not Stats.find_in(body).is_dead() and HitQuery.center_of(body).distance_to(HitQuery.center_of(self)) <= reach:
			return true
	return false
