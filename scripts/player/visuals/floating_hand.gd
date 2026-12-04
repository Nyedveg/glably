class_name FloatingHand
extends Node3D
## A hand that floats beside the body without being attached to it.
##
## Behaves like a small physics body: a spring pulls it toward its pose and it has inertia. It
## passes through everything. Looks only; nothing in the simulation depends on it.

@export var player: Player
@export var visual: BlobVisual
@export var hand: CombatController.Hand = CombatController.Hand.RIGHT
## The other hand. Holds two-handed weapons together with this one.
@export var partner: FloatingHand

@export_group("Spring")
@export var stiffness: float = 190.0
@export var damping: float = 15.0
## Stiffer during attacks, so swings read clearly.
@export var attack_stiffness: float = 900.0
@export var attack_damping: float = 42.0
## Share of the body's movement the hand follows directly. Lower trails more.
@export_range(0.0, 1.0, 0.05) var follow: float = 0.8
@export var turn_smoothing: float = 18.0
@export var bob_height: float = 0.05
@export var bob_speed: float = 2.4

@export_group("Body")
## How far apart the hands grip a ledge, from its middle.
@export var latch_spread: float = 0.3
## Where the hands scrape on a wall: sideways and above the body's middle.
@export var scrape_offset: Vector2 = Vector2(0.34, 0.4)
## Shaking while scraping.
@export var scrape_shake: float = 0.03
## Speed a shield bash throws the shield forward with.
@export var bash_kick: float = 16.0
## Speed a poke throws the hand forward with.
@export var poke_kick: float = 13.0
## Speed a broken block throws the shield back with.
@export var break_kick: float = 9.0
## Further away than this it jumps back to the body.
@export var max_distance: float = 3.0
## Size of the default hand, relative to the body.
@export var default_scale: float = 0.3
## A staff's cast flash: how much larger and longer than a gun's, and how far in front of the hand.
@export var cast_flash_size: float = 1.8
@export var cast_flash_ahead: float = 0.3

var velocity: Vector3 = Vector3.ZERO

var _last_body: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _model: Node3D
var _has_default_model: bool = true
var _held: Node3D
var _charge: Node3D
var _summoned: Node3D
var _summoned_scene: PackedScene
## Between the body's pose frames (see [PoseClock]) the hand shows the pose of the last
## one, carried along with the body, while its spring moves on underneath in [member _smooth].
var _pose_offset: Vector3 = Vector3.ZERO
var _pose_basis: Basis = Basis.IDENTITY
var _smooth: Transform3D = Transform3D.IDENTITY
var _showing_pose: bool = false


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	player.respawned.connect(_snap)
	await player.ready
	set_model(null)
	visual.body_changed.connect(_on_body_changed)
	player.block.broken.connect(_on_block_broken)
	player.action.used.connect(_on_action_used)
	player.interactor.poked.connect(_on_poked)
	player.combat.attack_struck.connect(_on_attack_struck)
	add_child(ChannelMotes.new())
	_snap()


func _process(delta: float) -> void:
	if _model == null:
		return
	if _showing_pose:
		global_transform = _smooth
		_showing_pose = false
	_move(delta)
	if visual.is_pose_frame:
		_pose_offset = global_position - visual.global_position
		_pose_basis = global_basis
	else:
		_smooth = global_transform
		global_transform = Transform3D(_pose_basis, visual.global_position + _pose_offset)
		_showing_pose = true


## Moves the hand's spring toward its pose for this frame.
func _move(delta: float) -> void:
	_age += delta
	var step: float = minf(delta, 1.0 / 30.0)
	var body: Vector3 = _body_center()
	var body_velocity: Vector3 = (body - _last_body) / maxf(delta, 0.0001)
	_last_body = body
	var pose: HandPose = _current_pose()
	var size: float = visual.current_size()
	var target: Vector3 = body + _to_world(pose.offset) * size + Vector3.UP * _bob()
	var is_latched: bool = player.movement.motor.vault != null
	if is_latched:
		target = _latch_point(player.movement.motor.vault)
	var is_scraping: bool = player.movement.current == MovementState.WALL_SLIDE
	if is_scraping:
		target = _scrape_point(body)
	var grip: Vector3 = _off_hand_grip()
	if grip.is_finite() and not is_latched and not is_scraping and not visual.is_emoting():
		# On the other hand's two-handed weapon: exactly there, turned the same way.
		velocity = partner.velocity
		global_position = grip
		global_basis = partner.global_basis
		_update_glow()
		return
	if global_position.distance_to(target) > max_distance:
		_snap()
		return
	var is_attacking: bool = _is_attacking() or is_latched or is_scraping
	var pull: float = attack_stiffness if is_attacking else stiffness
	var drag: float = attack_damping if is_attacking else damping
	var follow_velocity: Vector3 = body_velocity * (1.0 if is_attacking else follow)
	if is_latched:
		# The ledge does not move.
		follow_velocity = Vector3.ZERO
	velocity += ((target - global_position) * pull + (follow_velocity - velocity) * drag) * step
	global_position += velocity * step
	_turn(pose, is_attacking, delta)
	_update_glow()
	_show_summoned(player.combat.current.model if _is_attacking() else null)


## Replaces the hand. Null brings back the default, which copies the body's mesh and material.
func set_model(model: Node3D) -> void:
	if _model != null:
		_model.queue_free()
	_has_default_model = model == null
	if model != null:
		_model = model
		_model.scale = Vector3(_side(), 1.0, 1.0)
	else:
		var copy: MeshInstance3D = MeshInstance3D.new()
		copy.mesh = visual.body_mesh.mesh
		copy.material_override = visual.body_mesh.material_override
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Some bodies are turned, like the torus.
		copy.basis = visual.body_mesh.basis.scaled(Vector3.ONE * default_scale)
		_model = copy
	add_child(_model)
	VisualLayers.mark_character(_model, player)


## Puts a weapon model into the hand, or takes it away with null.
func hold(model: Node3D) -> void:
	if _held != null:
		_held.queue_free()
		_held = null
	if model != null:
		_held = model
		add_child(_held)
		VisualLayers.mark_character(_held, player)


## Returns the model in the hand, or null.
func held() -> Node3D:
	return _held


## Shows something hovering above the hand, e.g. a primed fireball.
func set_charge(scene: PackedScene) -> void:
	if _charge != null:
		_charge.queue_free()
		_charge = null
	if scene != null:
		_charge = scene.instantiate() as Node3D
		_charge.scale = Vector3.ONE * 0.6
		_charge.position = Vector3(0.0, 0.34, 0.0)
		add_child(_charge)
		VisualLayers.mark_character(_charge, player)


## Shows what an attack summons.
func _show_summoned(scene: PackedScene) -> void:
	if scene == _summoned_scene:
		return
	_summoned_scene = scene
	if _summoned != null:
		_summoned.queue_free()
		_summoned = null
	if scene != null:
		_summoned = scene.instantiate() as Node3D
		add_child(_summoned)
		VisualLayers.mark_character(_summoned, player)


## Where this hand grips the two-handed weapon in the other hand, or a point that is not finite.
func _off_hand_grip() -> Vector3:
	var weapon: WeaponData = player.combat.weapon_in(partner.hand) if partner != null else null
	if weapon == null or not weapon.is_two_handed() or weapon.off_hand_point == Vector3.ZERO:
		return Vector3.INF
	return partner.global_transform * weapon.off_hand_point


func _side() -> float:
	return 1.0 if hand == CombatController.Hand.RIGHT else -1.0


func _is_attacking() -> bool:
	var current: AttackData = player.combat.current
	return current != null and (player.combat.current_hand == hand or HandMotion.uses_both_hands(current.motion))


func _current_pose() -> HandPose:
	var combat: CombatController = player.combat
	var pitch: float = rad_to_deg(asin(clampf(_pointed().y, -1.0, 1.0)))
	var rest: HandPose = HandMotion.idle(combat.weapon_in(hand), _side(), pitch, combat.is_zooming, player.block.is_blocking)
	if _is_attacking():
		var weapon: WeaponData = combat.weapon_in(hand)
		var is_held_shot: bool = combat.current.motion == &"shoot" and weapon != null and weapon.style == WeaponData.Style.RANGED
		return HandMotion.attack(combat.current, combat.elapsed, _side(), pitch, rest, is_held_shot)
	var index: int = 0 if hand == CombatController.Hand.RIGHT else 1
	var gesture: Emote = visual.gesture()
	return HandPose.make(rest.offset + gesture.hands[index], rest.angles + Vector3(0.0, 0.0, gesture.rolls[index]))


## Where the weapon in this hand points: where its shots go, which for a cone (a tome) is where the
## view looks.
func _pointed() -> Vector3:
	var weapon: WeaponData = player.combat.weapon_in(hand)
	var primary: AttackData = weapon.primary if weapon != null else null
	var by_view: bool = primary != null and primary.cone_angle > 0.0
	return player.view if by_view else player.look


func _body_center() -> Vector3:
	var height: float = 0.6 * visual.current_height() + visual.gesture().lift
	return player.get_global_transform_interpolated().origin + Vector3.UP * height * visual.current_size()


## Turns an offset (right, up, forward) into world space.
func _to_world(offset: Vector3) -> Vector3:
	var aim: Vector2 = player.movement.motor.facing
	var ahead: Vector3 = Vector3(-aim.y, 0.0, aim.x) * offset.x + Vector3.UP * offset.y + Vector3(aim.x, 0.0, aim.y) * offset.z
	return ahead.rotated(Vector3.UP, visual.gesture().turn)


func _bob() -> float:
	return 0.0 if _is_attacking() else sin(_age * bob_speed + _side()) * bob_height


func _turn(pose: HandPose, is_attacking: bool, delta: float) -> void:
	var aim: Vector2 = player.movement.motor.facing
	var weapon: WeaponData = player.combat.weapon_in(hand)
	var pointed: Vector3 = _pointed()
	var flat_look: Vector2 = Vector2(pointed.x, pointed.z)
	if weapon != null and weapon.style == WeaponData.Style.RANGED and flat_look.length() > 0.01:
		# Pointed where its shots go: the look runs from the muzzle to the crosshair.
		aim = flat_look.normalized()
	var view: Basis = Basis.looking_at(Vector3(aim.x, 0.0, aim.y).rotated(Vector3.UP, visual.gesture().turn))
	var turned: Basis = view * Basis.from_euler(Vector3(deg_to_rad(pose.angles.x), deg_to_rad(pose.angles.y), deg_to_rad(pose.angles.z)))
	var weight: float = 1.0 - exp(-turn_smoothing * (2.5 if is_attacking else 1.0) * delta)
	var rotated: Quaternion = global_basis.get_rotation_quaternion().slerp(turned.get_rotation_quaternion(), weight)
	global_basis = Basis(rotated).scaled(Vector3.ONE * visual.current_size())


func _update_glow() -> void:
	if _model is GeometryInstance3D:
		var glow: float = 1.0 if player.combat.primed != null else 0.0
		(_model as GeometryInstance3D).set_instance_shader_parameter(&"glow", glow)
		(_model as GeometryInstance3D).set_instance_shader_parameter(&"fade", visual.current_fade())
	# What is left of a character that is gone has no hands.
	var is_seen: bool = visual.current_fade() < 0.5 and not player.is_gone
	_model.visible = not player.is_gone
	if not _has_default_model:
		_model.visible = is_seen
	if _held != null:
		_held.visible = is_seen


## On the wall the body slides down, beside and above it.
func _scrape_point(body: Vector3) -> Vector3:
	var wall: WallSensor = player.movement.motor.wall
	var right: Vector3 = wall.normal.cross(Vector3.UP)
	var beside: Vector3 = body + (right * _side() * scrape_offset.x + Vector3.UP * scrape_offset.y) * visual.current_size()
	var on_wall: Vector3 = beside - wall.normal * (beside - wall.point).dot(wall.normal)
	return on_wall + wall.normal * 0.06 + Vector3.UP * sin(_age * 55.0 + _side()) * scrape_shake


## On the edge, beside its middle.
func _latch_point(ledge: Ledge) -> Vector3:
	var right: Vector3 = ledge.normal.cross(Vector3.UP)
	return ledge.edge + right * _side() * latch_spread * visual.current_size() + Vector3.UP * 0.08


func _on_body_changed() -> void:
	if _has_default_model:
		set_model(null)


func _on_block_broken() -> void:
	var weapon: WeaponData = player.combat.weapon_in(hand)
	if weapon != null and weapon.style == WeaponData.Style.SHIELD:
		velocity += _to_world(Vector3(0.4 * _side(), 0.5, -1.0)) * break_kick


## Only a bash is performed while blocking.
func _on_action_used() -> void:
	var weapon: WeaponData = player.combat.weapon_in(hand)
	if player.block.is_blocking and weapon != null and weapon.style == WeaponData.Style.SHIELD:
		velocity += _to_world(Vector3(0.0, 0.1, 1.0)) * bash_kick


## A gun flashes at its barrel when it fires; a staff bursts at the hand in the colours of its shot.
func _on_attack_struck(which: CombatController.Hand, attack: AttackData) -> void:
	if which != hand or attack.projectile == null:
		return
	if _held != null and attack.projectile.hitscan:
		MuzzleFlash.spawn(_held, player)
	elif attack.projectile.flash:
		var burst: MuzzleFlash = MuzzleFlash.spawn(self, player, attack.projectile.colors, cast_flash_size)
		burst.position = Vector3.FORWARD * cast_flash_ahead


## With the right hand.
func _on_poked(other: Player) -> void:
	if hand == CombatController.Hand.RIGHT:
		velocity += (other.global_position + Vector3.UP * 0.6 - global_position).normalized() * poke_kick


func _snap() -> void:
	_showing_pose = false
	_last_body = _body_center()
	global_position = _last_body + _to_world(_current_pose().offset) * visual.current_size()
	velocity = Vector3.ZERO
