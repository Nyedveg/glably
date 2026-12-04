class_name PracticeTurret
extends StaticBody3D
## Shoots at enemies of its team in range. Goes down for a while when it is destroyed, unless it is the
## [Build] of a player.

@export var projectile: ProjectileData
@export var interval: float = 1.6
@export var reach: float = 12.0
@export var muzzle_height: float = 1.0
## Seconds until it works again.
@export var repair_time: float = 8.0
@export var shot_sound: ChipSound = preload("res://resources/sounds/shot.tres")
## False keeps it off the map, like the belfry's caster, which nobody sees.
@export var marked: bool = true
## Optional: what it draws on, like the belfry's core. While that lies broken it shoots no more.
@export var power: Breakable

var _wait: float = 0.0
var _repair_left: float = 0.0

@onready var _head: Node3D = $Head
@onready var _stats: Stats = $Stats


func _ready() -> void:
	if marked and Build.find_in(self) == null:
		add_to_group(MapView.TARGET_GROUP)
	_stats.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	if power != null and power.is_broken():
		return
	if _stats.is_dead():
		_repair(delta)
		return
	_wait = maxf(_wait - delta, 0.0)
	var own: Statuses = Statuses.find_in(self)
	if own != null and own.is_stunned():
		return
	var target: Node3D = _find_target()
	if target == null:
		return
	var muzzle: Vector3 = global_position + Vector3.UP * muzzle_height
	var direction: Vector3 = HitQuery.center_of(target) - muzzle
	_head.look_at(_head.global_position + Vector3(direction.x, 0.0, direction.z))
	if _wait <= 0.0 and NetSession.decides(self):
		_wait = interval
		Projectile.launch(get_parent(), projectile, muzzle, muzzle + direction.normalized() * 0.6, direction, self, _make_hit(muzzle))
		WorldLink.sound_at(shot_sound, get_parent(), muzzle)


## What a player has built hits for that player.
func _make_hit(muzzle: Vector3) -> Hit:
	var build: Build = Build.find_in(self)
	var by: Node3D = self
	var amount: float = projectile.damage
	if build != null:
		by = build.owner_player
		amount = build.strength_of(projectile.damage)
	return Hit.make(amount, projectile.damage_type, muzzle, by)


func _on_died() -> void:
	_repair_left = repair_time
	# The barrel hangs down.
	_head.rotation.x = -0.9


func _repair(delta: float) -> void:
	_repair_left -= delta
	if _repair_left <= 0.0:
		_head.rotation.x = 0.0
		_wait = interval
		_stats.reset()


## Whoever taunted it if in range and in sight, else the closest enemy. Invisible ones are lost.
func _find_target() -> Node3D:
	var muzzle: Vector3 = global_position + Vector3.UP * muzzle_height
	var own: Statuses = Statuses.find_in(self)
	var taunter: Node3D = own.taunter() if own != null else null
	var best: Node3D = null
	var best_distance: float = reach
	for body: Node3D in HitQuery.find(get_world_3d(), muzzle, reach, muzzle, [get_rid()]):
		var stats: Stats = Stats.find_in(body)
		var statuses: Statuses = Statuses.find_in(body)
		var distance: float = global_position.distance_to(body.global_position)
		var is_hidden: bool = statuses != null and statuses.is_invisible()
		if body == taunter and not is_hidden:
			return body
		if distance <= best_distance and not stats.is_ally(_stats.team) and not stats.is_dead() and not is_hidden and not body is Breakable:
			best = body
			best_distance = distance
	return best
