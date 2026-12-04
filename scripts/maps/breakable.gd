class_name Breakable
extends StaticBody3D
## Something that breaks when hit enough, like a pot: it bursts into pieces and its [LootDropper] drops
## what it holds. It stays broken unless it has a [member respawn_time]. Solid and hittable while whole.
## Helpers and turrets leave it alone; only those who mean to break it do.

const DUST_SHADER: Shader = preload("res://shaders/dust.gdshader")

## Seconds until it stands there again. 0 for never.
@export var respawn_time: float = 0.0
## What breaking it counts as, see [Records].
@export var record_name: String = "Pot"
## Optional: a shot that flies out when it breaks, at the nearest player it sees, like the stray
## flaming skull of a tombstone. Made in its own name, so its [Stats] team decides whom it hurts.
@export var stray: ProjectileData
@export var stray_damage: float = 12.0
## Optional: it blows up when it breaks, like a bombardier, a powder barrel: [member blast_damage] near its
## middle and less towards [member blast_radius], to everyone and everything (other barrels too), and a throw.
## Whoever broke it gets what it does to enemies.
@export var blast_damage: float = 0.0
@export var blast_radius: float = 3.5
@export_range(0.0, 1.0, 0.05) var blast_edge: float = 0.4
@export var blast_knockback: float = 14.0
@export var blast_colors: PackedColorArray = PackedColorArray()
## Colour of the pieces it bursts into.
@export var piece_color: Color = Color(0.76, 0.42, 0.28)
@export var piece_count: int = 14

var _layers: int = 0
var _back_left: float = 0.0

@onready var _stats: Stats = $Stats
@onready var _model: Node3D = $Model


func _ready() -> void:
	_layers = collision_layer
	_stats.died.connect(_on_died)
	add_to_group(WorldLink.STATE_GROUP)
	# Only something broken that comes back has anything to count.
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if _back_left <= 0.0:
		return
	_back_left -= delta
	if _back_left <= 0.0:
		_stats.reset()
		collision_layer = _layers
		_model.visible = true
		set_physics_process(false)


## Returns true while it lies in pieces.
func is_broken() -> bool:
	return _stats.is_dead()


## Breaks it at once, like a bull charging through.
func shatter() -> void:
	if not is_broken():
		_stats.take_damage(_stats.total_max_health() + _stats.total_max_armor() + 1.0)


func _on_died() -> void:
	collision_layer = 0
	_model.visible = false
	_back_left = respawn_time
	set_physics_process(respawn_time > 0.0)
	_burst()
	if stray != null and NetSession.decides(self):
		_release_stray()
	if blast_damage > 0.0:
		_blast()


func net_state() -> Array:
	return [true] if is_broken() else []


## For someone who comes when it lies in pieces already.
func take_net_state(state: Array) -> void:
	if not state.is_empty() and not is_broken():
		_stats.show_values(0.0, 0.0, 0.0, false)
		collision_layer = 0
		_model.visible = false


func _release_stray() -> void:
	var from: Vector3 = global_position + Vector3.UP * 0.6
	var target: Node3D = null
	for body: Node3D in HitQuery.find(get_world_3d(), from, stray.homing_range, from, [get_rid()]):
		if body is Player and not (body as Player).stats.is_dead():
			if target == null or body.global_position.distance_to(from) < target.global_position.distance_to(from):
				target = body
	var way: Vector3 = (HitQuery.center_of(target) - from).normalized() if target != null else Vector3.UP
	Projectile.launch(get_parent(), stray, from, from, way, self, Hit.make(stray_damage, stray.damage_type, from, self))


## On every machine: each hurts and throws what it decides about.
func _blast() -> void:
	var center: Vector3 = global_position + Vector3.UP * 0.6
	var killer: Node3D = _stats.get_last_attacker()
	if not killer is Player:
		killer = self
	for body: Node3D in HitQuery.find(get_world_3d(), center, blast_radius, center, [get_rid()]):
		if not NetSession.decides(body):
			continue
		var share: float = lerpf(1.0, blast_edge, clampf((HitQuery.center_of(body).distance_to(center) - 0.6) / blast_radius, 0.0, 1.0))
		var hit: Hit = Hit.make(blast_damage * share, DamageType.Kind.FIRE, center, self if body.is_in_group(Enemy.PREY) else killer)
		hit.team = &""
		Stats.find_in(body).take_hit(hit)
	Knockback.explode(get_world_3d(), center, blast_radius, blast_knockback, [get_rid()], false)
	Explosion.spawn(get_parent(), center, blast_radius, blast_colors)


## Only looks: pieces fly off and fall.
func _burst() -> void:
	var piece: BoxMesh = BoxMesh.new()
	piece.size = Vector3(0.09, 0.05, 0.07)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = DUST_SHADER
	material.set_shader_parameter(&"dust_color", piece_color)
	piece.material = material
	var pieces: CPUParticles3D = CPUParticles3D.new()
	pieces.mesh = piece
	pieces.amount = piece_count
	pieces.lifetime = 0.9
	pieces.one_shot = true
	pieces.explosiveness = 1.0
	pieces.direction = Vector3.UP
	pieces.spread = 70.0
	pieces.initial_velocity_min = 2.0
	pieces.initial_velocity_max = 4.5
	pieces.angular_velocity_min = -360.0
	pieces.angular_velocity_max = 360.0
	pieces.gravity = Vector3(0.0, -12.0, 0.0)
	pieces.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	pieces.emission_sphere_radius = 0.25
	pieces.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# In its own place under the pot, which never moves, and only started once it is there.
	pieces.local_coords = true
	pieces.emitting = false
	pieces.position = Vector3.UP * 0.35
	pieces.finished.connect(pieces.queue_free)
	add_child(pieces)
	pieces.restart()
