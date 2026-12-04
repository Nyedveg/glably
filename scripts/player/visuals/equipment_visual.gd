class_name EquipmentVisual
extends Node3D
## Shows equipped items on the player. Hats sit on top, accessories drift inside the body. Armor and
## specials stay invisible. Complete sets change the whole character. Worn items of tier A and better
## now and then give off a spark of their colour, so good gear shows from afar.

const DUST_SHADER: Shader = preload("res://shaders/dust.gdshader")
## Rank of the lowest tier that sparks (A).
const SPARK_RANK: int = 5

## Slots shown on and in the body. The points depend on the class.
const WORN_SLOTS: Array[Equipment.Slot] = [
	Equipment.Slot.HAT, Equipment.Slot.ACCESSORY_1, Equipment.Slot.ACCESSORY_2, Equipment.Slot.ACCESSORY_3,
]

@export var player: Player
@export var visual: BlobVisual
@export var hand_right: FloatingHand
@export var hand_left: FloatingHand

@export_group("Drifting")
## Pulls accessories back to their points.
@export var drift_stiffness: float = 26.0
@export var drift_damping: float = 5.0
## Share of the body's changes of speed that accessories do not follow.
@export_range(0.0, 1.0, 0.05) var drift_inertia: float = 0.35
## Radians per second they turn with.
@export var drift_turn: float = 0.5

@export_group("Sparks")
## Seconds between two sparks of one item, at random within these. Only looks, so real randomness.
@export var spark_min: float = 4.0
@export var spark_max: float = 10.0
@export var spark_lifetime: float = 0.5
## Hats sit on the head; their sparks start this far above, out of the hat.
@export var hat_spark_height: float = 0.3

var _worn: Dictionary[Equipment.Slot, Node3D] = {}
## How far accessories have drifted from their points, in the world, and how fast they do.
var _drift: Dictionary[Equipment.Slot, Vector3] = {}
var _drift_velocity: Dictionary[Equipment.Slot, Vector3] = {}
## The drift and turn shown, taken on pose frames ([PoseClock]); the springs run every frame.
var _shown_drift: Dictionary[Equipment.Slot, Vector3] = {}
var _shown_age: float = 0.0
var _last_position: Vector3 = Vector3.ZERO
var _last_velocity: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _appearance: SetAppearance
var _trail: SetTrail
var _effects: Dictionary[ItemEffect, EffectVisual] = {}
## Seconds until the next spark of each slot whose item sparks.
var _spark_left: Dictionary[Equipment.Slot, float] = {}
var _spark_meshes: Dictionary[Color, Mesh] = {}
var _shrink: Curve = Curve.new()


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_shrink.add_point(Vector2(0.0, 1.0))
	_shrink.add_point(Vector2(1.0, 0.0))
	await player.ready
	player.inventory.equipment_changed.connect(_on_equipment_changed)
	player.combat.primed_changed.connect(_on_primed_changed)
	player.effects.started.connect(_on_effect_started)
	player.effects.ended.connect(_on_effect_ended)


func _process(delta: float) -> void:
	_age += delta
	var is_pose: bool = PoseClock.advance(delta)
	if is_pose:
		_shown_age = _age
	var change: Vector3 = _change_of_speed(delta)
	for slot: Equipment.Slot in _worn:
		_worn[slot].visible = visual.current_fade() < 0.5 and not player.is_gone
		var at: Transform3D = visual.body_transform(_point_of(slot))
		if slot != Equipment.Slot.HAT:
			_update_drift(slot, change, minf(delta, 1.0 / 30.0))
			if is_pose or not _shown_drift.has(slot):
				_shown_drift[slot] = _drift[slot]
			at.origin += _shown_drift[slot] * visual.current_size()
			at.basis = at.basis * Basis(Vector3.UP, _shown_age * drift_turn + slot * 2.0) * player.character_class.accessory_scale
		_worn[slot].global_transform = at
	_update_sparks(delta)


## Lets a worn item give off a spark now. Returns it, or null if the slot is empty.
func spark(slot: Equipment.Slot) -> CPUParticles3D:
	var item: ItemInstance = player.inventory.equipment.get_item(slot)
	if item == null:
		return null
	var sparks: CPUParticles3D = CPUParticles3D.new()
	sparks.one_shot = true
	sparks.amount = 4
	sparks.lifetime = spark_lifetime
	sparks.explosiveness = 0.85
	sparks.local_coords = false
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.12
	sparks.direction = Vector3.UP
	sparks.spread = 55.0
	sparks.initial_velocity_min = 0.8
	sparks.initial_velocity_max = 1.8
	sparks.gravity = Vector3.DOWN * 3.0
	sparks.scale_amount_curve = _shrink
	sparks.mesh = _spark_mesh(item.quality.color)
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)
	sparks.global_position = _spark_point(slot)
	VisualLayers.mark_character(sparks, player)
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)
	return sparks


func _update_sparks(delta: float) -> void:
	var is_hidden: bool = visual.current_fade() >= 0.5
	for slot: Equipment.Slot in Equipment.KIND_OF:
		var item: ItemInstance = player.inventory.equipment.get_item(slot)
		if item == null or slot in Hotbar.SLOTS or not item.has_tier() or item.quality.rank < SPARK_RANK:
			_spark_left.erase(slot)
			continue
		if not _spark_left.has(slot):
			_spark_left[slot] = randf_range(spark_min, spark_max)
		_spark_left[slot] -= delta
		if _spark_left[slot] <= 0.0:
			_spark_left[slot] = randf_range(spark_min, spark_max)
			# Nothing gives a hidden player away.
			if not is_hidden:
				spark(slot)


## Where an item sits: its model, the hand that holds it, or the middle of the body.
func _spark_point(slot: Equipment.Slot) -> Vector3:
	if slot == Equipment.Slot.HAT and _worn.has(slot):
		return _worn[slot].global_position + Vector3.UP * hat_spark_height * visual.current_size()
	if _worn.has(slot):
		return _worn[slot].global_position
	match slot:
		Equipment.Slot.WEAPON_RIGHT, Equipment.Slot.HANDS:
			return hand_right.global_position
		Equipment.Slot.WEAPON_LEFT:
			return hand_left.global_position
	return visual.body_transform(Vector3.UP * 0.5).origin


func _spark_mesh(color: Color) -> Mesh:
	if not _spark_meshes.has(color):
		var ball: SphereMesh = SphereMesh.new()
		ball.radius = 0.05
		ball.height = 0.1
		ball.radial_segments = 4
		ball.rings = 2
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = DUST_SHADER
		material.set_shader_parameter(&"dust_color", color)
		ball.material = material
		_spark_meshes[color] = ball
	return _spark_meshes[color]


## Returns how far an accessory has drifted from its point. Never more than the body has room for.
func drift_of(slot: Equipment.Slot) -> Vector3:
	return _drift.get(slot, Vector3.ZERO)


## Returns what shows a running effect, or null.
func visual_of(effect: ItemEffect) -> EffectVisual:
	return _effects.get(effect)


## Accessories hang in the slime: they lag behind when it speeds up and sink back to their points.
func _update_drift(slot: Equipment.Slot, change: Vector3, step: float) -> void:
	var offset: Vector3 = drift_of(slot)
	var speed: Vector3 = _drift_velocity.get(slot, Vector3.ZERO) - change * drift_inertia
	var rest: Vector3 = Vector3(sin(_age * 0.9 + slot * 2.1), sin(_age * 1.3 + slot), cos(_age * 0.8 + slot * 1.7)) * 0.02
	speed += ((rest - offset) * drift_stiffness - speed * drift_damping) * step
	offset = (offset + speed * step).limit_length(player.character_class.accessory_room)
	_drift[slot] = offset
	_drift_velocity[slot] = speed.limit_length(2.0)


## Change of the body's speed since the last picture. Respawning is none.
func _change_of_speed(delta: float) -> Vector3:
	var position_now: Vector3 = player.get_global_transform_interpolated().origin
	var velocity_now: Vector3 = (position_now - _last_position) / maxf(delta, 0.0001)
	_last_position = position_now
	if velocity_now.length() > 60.0:
		velocity_now = _last_velocity
	var change: Vector3 = velocity_now - _last_velocity
	_last_velocity = velocity_now
	return change


func _on_equipment_changed(slot: Equipment.Slot, item: ItemInstance) -> void:
	if slot in WORN_SLOTS:
		_show_worn(slot, _model_of(item))
	match slot:
		Equipment.Slot.WEAPON_RIGHT:
			hand_right.hold(_model_of(item))
		Equipment.Slot.WEAPON_LEFT:
			hand_left.hold(_model_of(item))
		Equipment.Slot.HANDS:
			hand_right.set_model(_model_of(item))
			hand_left.set_model(_model_of(item))
	var complete: ItemSet = player.inventory.complete_set()
	_show_appearance(complete.appearance if complete != null else null)


func _model_of(item: ItemInstance) -> Node3D:
	return item.create_model() if item != null else null


## Shows how a complete set changes the character. Null for the normal look.
func _show_appearance(appearance: SetAppearance) -> void:
	if appearance == _appearance:
		return
	_appearance = appearance
	visual.set_body_material(appearance.body_material if appearance != null else null)
	if _trail != null:
		_trail.queue_free()
		_trail = null
	if appearance != null and appearance.trail != null:
		_trail = appearance.trail.instantiate() as SetTrail
		_trail.player = player
		add_child(_trail)


## Point on or in the resting body (+Z forward, feet at 0).
func _point_of(slot: Equipment.Slot) -> Vector3:
	if slot == Equipment.Slot.HAT:
		return Vector3.UP * player.character_class.hat_height
	return player.character_class.accessory_points[slot - Equipment.Slot.ACCESSORY_1]


func _show_worn(slot: Equipment.Slot, model: Node3D) -> void:
	if _worn.has(slot):
		_worn[slot].queue_free()
		_worn.erase(slot)
		_drift.erase(slot)
		_drift_velocity.erase(slot)
	if model != null:
		add_child(model)
		VisualLayers.mark_character(model, player)
		_worn[slot] = model


func _on_effect_started(effect: ItemEffect) -> void:
	if effect.visual == null:
		return
	var shown: EffectVisual = effect.visual.instantiate() as EffectVisual
	shown.player = player
	shown.effect = effect
	add_child(shown)
	_effects[effect] = shown


func _on_effect_ended(effect: ItemEffect) -> void:
	if _effects.has(effect):
		_effects[effect].queue_free()
		_effects.erase(effect)


func _on_primed_changed(attack: AttackData) -> void:
	var model: PackedScene = null
	if attack != null and attack.projectile != null:
		model = attack.projectile.model
	var is_left: bool = player.combat.main_hand() == CombatController.Hand.LEFT
	hand_right.set_charge(null if is_left else model)
	hand_left.set_charge(model if is_left else null)
