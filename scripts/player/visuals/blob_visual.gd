class_name BlobVisual
extends Node3D
## Body shape of the class, squash, stretch, lean and facing. Reads the player and never
## writes to it.
##
## Top-level and driven in [method _process] from the interpolated transform, so nothing here
## can affect the collider.

## The body or its material was replaced.
signal body_changed

## Emotes go on only in these states.
const EMOTING: Array[StringName] = [MovementState.IDLE, MovementState.WALK, MovementState.CROUCH]

@export var player: Player

@export_group("Spring")
@export var stiffness: float = 260.0
@export var damping: float = 15.0

@export_group("Shape")
## How fast the size follows Might.
@export var size_smoothing: float = 6.0
## Extra flattening while a class action is fully charged.
@export_range(0.0, 0.8, 0.05) var charge_squash: float = 0.25
## Height scale while crouching or sliding.
@export_range(0.2, 1.0, 0.05) var crouch_scale: float = 0.6
## Height scale while wall sliding.
@export_range(0.5, 1.5, 0.05) var wall_slide_scale: float = 1.15
## Extra height per m/s of vertical speed while airborne.
@export var air_stretch: float = 0.018
## Spring kick when jumping.
@export var jump_kick: float = 6.0
## Spring kick (flattening) when a dash starts.
@export var dash_kick: float = 7.0
## Spring kick per m/s of landing speed.
@export var landing_kick: float = 0.55
## Spring kick (flattening) when poked.
@export var poke_kick: float = 5.0
## How far the body leans away from a poke, like m/s of movement.
@export var poke_lean: float = 7.0
@export var min_scale: float = 0.45
@export var max_scale: float = 1.6

@export_group("Lean")
## How far below the feet the ground still tilts the body, in m.
@export var ground_reach: float = 0.5
## Lean at walk speed, in degrees.
@export var lean_angle: float = 10.0
@export var lean_smoothing: float = 12.0
## How fast the body turns to the view direction.
@export var turn_smoothing: float = 20.0

@export_group("Gone")
## Seconds a character that is gone takes to melt into a puddle, how flat that gets and how wide.
@export var melt_time: float = 1.6
@export var puddle_height: float = 0.1
@export var puddle_width: float = 1.5
## Lumps of the same slime that run out of it.
@export var puddle_lumps: int = 7

@export_group("Casting")
## Slime glow in casting mode.
@export_range(0.0, 1.0, 0.05) var casting_glow: float = 0.8
@export var glow_smoothing: float = 12.0

var body_mesh: MeshInstance3D
## Replaces the slime, or null. See [member SetAppearance.body_material].
var body_material: ShaderMaterial
## True on a frame the pose (squash, lean, turn) was shown anew, see [PoseClock]; the pose itself
## moves on every frame. The hands follow it.
var is_pose_frame: bool = true

var _body: Node3D
var _size: float = 1.0
var _height: float = 1.0
var _height_velocity: float = 0.0
var _up: Vector3 = Vector3.UP
var _glow: float = 0.0
## 1 while invisible.
var _fade: float = 0.0
## Fades after a poke.
var _poke: Vector2 = Vector2.ZERO
var _facing_yaw: float = 0.0
var _shown_height: float = 1.0
## Where the player stands, which an emote may lift the body off.
var _feet: Vector3 = Vector3.ZERO
## The emote going on, or -1, for how long it is, and what it adds to the pose.
var _emote: int = -1
var _emote_age: float = 0.0
var _gesture: Emote = Emote.new()
var _shown_lift: float = 0.0
## How far it has melted, 0 to 1, and the lumps around.
var _melted: float = 0.0
var _puddle: Node3D

@onready var _lean: Node3D = $Lean
@onready var _squash: Node3D = $Lean/Squash
@onready var _facing: Node3D = $Lean/Squash/Facing


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	player.respawned.connect(_on_respawned)
	player.class_changed.connect(_show_class)
	player.emoted.connect(_on_emoted)
	_show_class(player.character_class)
	# The motor and the stats exist once the whole player is ready.
	await player.ready
	_size = player.stats.total_size()
	player.movement.motor.jumped.connect(_on_jumped)
	player.movement.motor.wall_jumped.connect(_on_wall_jumped)
	player.movement.motor.landed.connect(_on_landed)
	player.movement.motor.dashed.connect(_on_dashed)
	player.interactor.got_poked.connect(_on_got_poked)


func _process(delta: float) -> void:
	if player.movement == null or player.movement.motor == null:
		return
	_feet = player.get_global_transform_interpolated().origin
	_advance_emote(delta)
	_size = lerpf(_size, player.stats.total_size(), 1.0 - exp(-size_smoothing * delta))
	_update_height(minf(delta, 1.0 / 30.0))
	_update_lean(delta)
	var facing: Vector2 = player.movement.motor.facing
	_facing_yaw = lerp_angle(_facing_yaw, atan2(facing.x, facing.y), 1.0 - exp(-turn_smoothing * delta))
	_update_glow(delta)
	_melted = minf(_melted + delta / melt_time, 1.0) if player.is_gone else 0.0
	if _puddle == null and _melted > 0.0:
		_puddle = _make_puddle()
	elif _puddle != null and _melted <= 0.0:
		_puddle.queue_free()
		_puddle = null
	is_pose_frame = PoseClock.advance(delta)
	if is_pose_frame:
		_shown_lift = _gesture.lift * _size
	global_position = _feet + Vector3.UP * _shown_lift
	if is_pose_frame:
		_show_pose()


## Shows the pose as it is now: squash, lean and turn.
func _show_pose() -> void:
	_shown_height = _height * _gesture.stretch
	var width: float = current_width()
	var melt: float = smoothstep(0.0, 1.0, _melted)
	# The body sinks into the puddle's middle and is gone.
	_squash.scale = Vector3(width, _shown_height, width).lerp(Vector3(puddle_width * 0.6, puddle_height, puddle_width * 0.6), melt) * _size
	body_mesh.visible = _melted < 1.0
	if _puddle != null:
		_puddle.scale = Vector3(melt, 1.0, melt) * _size + Vector3.ONE * 0.001
	var tilt: Vector3 = Vector3(-_gesture.lean.x, 0.0, _gesture.lean.y).rotated(Vector3.UP, _facing_yaw)
	_lean.quaternion = Quaternion(Vector3.UP, (_up + tilt).normalized())
	_facing.rotation.y = _facing_yaw + _gesture.turn


## What an emote adds to the pose now. Nothing without one.
func gesture() -> Emote:
	return _gesture


func is_emoting() -> bool:
	return _emote >= 0


## Until it is over, or the player does anything but stand and walk.
func _advance_emote(delta: float) -> void:
	if _emote < 0:
		return
	_emote_age += delta
	var is_busy: bool = player.is_downed() or player.combat.current != null or player.casting.is_casting or player.block.is_blocking
	if is_busy or not player.movement.current in EMOTING or _emote_age >= Emote.LENGTHS[_emote as Emote.Kind]:
		_emote = -1
		_gesture = Emote.new()
		return
	# With the hand that holds nothing.
	_gesture = Emote.at(_emote as Emote.Kind, _emote_age, player.combat.weapon_in(CombatController.Hand.RIGHT) != null)


func _on_emoted(kind: Emote.Kind) -> void:
	_emote = kind
	_emote_age = 0.0


## Returns the height shown, relative to the resting shape.
func current_height() -> float:
	return _shown_height


## Returns the size relative to normal. Only looks: the collider is always the same.
func current_size() -> float:
	return _size


## World transform of a point on the resting body (+Z forward, feet at 0). Follows squash,
## lean and facing without being deformed itself, but grows with the body.
func body_transform(point: Vector3) -> Transform3D:
	var width: float = current_width()
	var body_basis: Basis = _lean.global_basis * Basis(Vector3.UP, _facing.rotation.y)
	var offset: Vector3 = Vector3(point.x * width, point.y * _shown_height, point.z * width) * _size
	return Transform3D(body_basis.scaled(Vector3.ONE * _size), global_position + body_basis * offset)


## How invisible the body is, 0 to 1. Everything on it hides above half.
func current_fade() -> float:
	return _fade


## Returns the current width relative to the resting shape.
func current_width() -> float:
	return 1.0 / sqrt(_shown_height)


func _show_class(character_class: CharacterClass) -> void:
	if _body != null:
		_body.queue_free()
	_body = character_class.body.instantiate() as Node3D
	_facing.add_child(_body)
	VisualLayers.mark_character(_body, player)
	body_mesh = _body.get_node("Body") as MeshInstance3D
	_dress()


## Replaces the slime with another material. Null brings it back.
func set_body_material(material: ShaderMaterial) -> void:
	if material != body_material:
		body_material = material
		_dress()


## A flat middle and uneven lumps round it, of the body's own slime: the same shader, only tinted as much as
## the thick body was, since so little slime would be clear as water.
func _make_puddle() -> Node3D:
	var puddle: Node3D = Node3D.new()
	var material: ShaderMaterial = (body_mesh.material_override if body_mesh.material_override != null else body_mesh.mesh.surface_get_material(0)).duplicate() as ShaderMaterial
	if material != null:
		material.set_shader_parameter(&"full_depth", 0.12)
		material.set_shader_parameter(&"near_tint", 0.6)
		material.set_shader_parameter(&"faceted", false)
	for i: int in puddle_lumps + 1:
		var lump: MeshInstance3D = MeshInstance3D.new()
		var ball: SphereMesh = SphereMesh.new()
		ball.radius = 0.28 + 0.16 * absf(sin(i * 2.3))
		ball.height = ball.radius * 2.0
		ball.radial_segments = 12
		ball.rings = 6
		ball.material = material
		lump.mesh = ball
		var angle: float = TAU * i / puddle_lumps + 0.35 * sin(i * 5.1)
		lump.position = Vector3(cos(angle), 0.0, sin(angle)) * (0.75 + 0.25 * sin(i * 3.7))
		lump.rotation.y = -angle
		if i == puddle_lumps:
			lump.position = Vector3.ZERO
			ball.radius = puddle_width * 0.5
			ball.height = puddle_width
		lump.position.y = 0.02
		lump.scale = Vector3(1.25, puddle_height / ball.radius, 1.0)
		puddle.add_child(lump)
	_lean.add_child(puddle)
	VisualLayers.mark_character(puddle, player)
	return puddle


func _dress() -> void:
	body_mesh.material_override = fitted_material(body_material, body_mesh) if body_material != null else null
	body_changed.emit()


## A body material for a body: bodies with hard edges keep them, whatever they are made of.
static func fitted_material(material: ShaderMaterial, mesh: MeshInstance3D) -> ShaderMaterial:
	var fitted: ShaderMaterial = material.duplicate() as ShaderMaterial
	var slime: ShaderMaterial = mesh.mesh.surface_get_material(0) as ShaderMaterial
	fitted.set_shader_parameter(&"faceted", slime.get_shader_parameter(&"faceted") == true)
	return fitted


func _update_height(delta: float) -> void:
	var force: float = (_target_height() - _height) * stiffness - _height_velocity * damping
	_height_velocity += force * delta
	_height = clampf(_height + _height_velocity * delta, min_scale, max_scale)


func _target_height() -> float:
	if player.is_downed():
		# Lies flat while waiting for an ally.
		return min_scale
	if player.movement.motor.crouch.crouched:
		return crouch_scale * (1.0 - charge_squash * player.action.charge())
	match player.movement.current:
		MovementState.WALL_SLIDE:
			return wall_slide_scale
		MovementState.AIRBORNE:
			return 1.0 + minf(absf(player.velocity.y) * air_stretch, 0.3)
	return 1.0


func _update_lean(delta: float) -> void:
	var motor: MovementMotor = player.movement.motor
	_poke = _poke.lerp(Vector2.ZERO, 1.0 - exp(-lean_smoothing * delta))
	var lean: Vector2 = (motor.horizontal_velocity() + _poke) / motor.config.walk_speed
	lean = lean.limit_length(1.5) * tan(deg_to_rad(lean_angle))
	var target: Vector3 = (_ground_up() + Vector3(lean.x, 0.0, lean.y)).normalized()
	_up = _up.lerp(target, 1.0 - exp(-lean_smoothing * delta)).normalized()


## The up of the ground straight below the middle while standing, so the body stands square on slopes;
## world up in the air or with no ground right below. Not the collider's floor normal: on edges and
## step lips that points away from what the body stands on, which tilted it the wrong way.
func _ground_up() -> Vector3:
	if not player.movement.motor.on_floor:
		return Vector3.UP
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		_feet + Vector3.UP * ground_reach, _feet + Vector3.DOWN * ground_reach, HitQuery.WORLD_MASK, [player.get_rid()])
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return hit["normal"] if not hit.is_empty() else Vector3.UP


func _update_glow(delta: float) -> void:
	var target: float = casting_glow if player.casting.is_casting else player.action.charge()
	_glow = lerpf(_glow, target, 1.0 - exp(-glow_smoothing * delta))
	body_mesh.set_instance_shader_parameter(&"glow", _glow)
	_fade = lerpf(_fade, 1.0 if player.statuses.is_invisible() else 0.0, 1.0 - exp(-glow_smoothing * delta))
	body_mesh.set_instance_shader_parameter(&"fade", _fade)


func _on_jumped() -> void:
	_height_velocity += jump_kick


func _on_wall_jumped(_normal: Vector3) -> void:
	_height_velocity += jump_kick


func _on_dashed(_direction: Vector2) -> void:
	_height_velocity -= dash_kick


func _on_got_poked(by: Player) -> void:
	_height_velocity -= poke_kick
	var away: Vector3 = player.global_position - by.global_position
	_poke = Vector2(away.x, away.z).normalized() * poke_lean


func _on_landed(impact_speed: float) -> void:
	_height_velocity -= impact_speed * landing_kick


func _on_respawned() -> void:
	_height = 1.0
	_height_velocity = 0.0
	_up = Vector3.UP
