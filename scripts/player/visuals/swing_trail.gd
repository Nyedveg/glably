class_name SwingTrail
extends Node3D
## While a melee weapon swings, a pale streak follows its blade and fades, and motes fly off its tip.
## Punches and shots have none. Only looks: it reads the attack and where the hand holds the weapon.

@export var player: Player
@export var hand_right: FloatingHand
@export var hand_left: FloatingHand
@export var color: Color = Color(0.92, 0.95, 1.0)
## Seconds a piece of the streak lasts.
@export var fade_time: float = 0.18
@export var max_points: int = 14
## Share of the weapon, from the grip, where the streak begins.
@export_range(0.0, 1.0, 0.05) var inner_share: float = 0.4
## Share of the recovery that still leaves a streak, after the windup and the hit.
@export_range(0.0, 1.0, 0.05) var follow_through: float = 0.3

## The streak itself.
var streak: Streak = Streak.new()


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	streak.color = color
	streak.fade_time = fade_time
	streak.max_points = max_points
	add_child(streak)
	VisualLayers.mark_character(self, player)


func _process(_delta: float) -> void:
	var blade: PackedVector3Array = _blade()
	if not blade.is_empty():
		streak.add(blade[0], blade[1])
		streak.shed_motes(blade[1])


## Returns true while a streak is seen.
func is_shown() -> bool:
	return streak.is_shown()


## Where the swinging blade is now, from its inner point to its tip, or nothing.
func _blade() -> PackedVector3Array:
	var attack: AttackData = player.combat.current
	if attack == null or attack.projectile != null or player.is_downed():
		return PackedVector3Array()
	if player.combat.elapsed > attack.windup + attack.active + attack.recovery * follow_through:
		return PackedVector3Array()
	var hand: FloatingHand = hand_right if player.combat.current_hand == CombatController.Hand.RIGHT else hand_left
	var model: Node3D = hand.held()
	if model == null or not model.is_visible_in_tree():
		return PackedVector3Array()
	# Weapons point along -Z with the grip at the origin.
	var tip: Vector3 = Vector3(0.0, 0.0, -_length_of(model))
	return PackedVector3Array([model.global_transform * (tip * inner_share), model.global_transform * tip])


func _length_of(model: Node3D) -> float:
	var longest: float = 0.3
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		if part.mesh == null:
			continue
		var box: AABB = (model.global_transform.affine_inverse() * part.global_transform) * part.mesh.get_aabb()
		longest = maxf(longest, -box.position.z)
	return longest
