class_name ChargedJumpAction
extends ClassAction
## The high jump: crouching on the ground charges, and the next jump goes higher. Standing up or
## sliding loses the charge for free. Without enough gloop the jump uses what there is. From level 10
## a charged take-off shakes the ground around, and from level 20 so does every hard landing.

## Colour of the ring a shockwave shows. Only looks.
const SHOCK_COLOR: Color = Color(0.92, 0.80, 0.58)

@export var charge_time: float = 1.0
## Height of a fully charged jump, relative to a normal one.
@export var height_factor: float = 3.0

@export_group("Upgrades")
## From the first upgrade on, a charged take-off hurts enemies around: this much, plus per point of
## Might, and throws everything there.
@export var jump_damage: float = 10.0
@export var jump_might_ratio: float = 0.4
@export var jump_radius: float = 3.0
@export var jump_knockback: float = 5.0
## From the second upgrade on, a hard landing ([member MovementConfig.hard_landing_speed], the one that
## thuds) does too: per m/s of it, plus per point of Might.
@export var landing_damage_per_speed: float = 2.0
@export var landing_might_ratio: float = 0.3
@export var landing_radius: float = 3.5
@export var landing_knockback: float = 8.0

var _charge: float = 0.0


func enter(new_runner: ClassActionRunner) -> void:
	super(new_runner)
	player.movement.motor.jump_boost = _boost
	player.movement.motor.landed.connect(_on_landed)


func leave() -> void:
	player.movement.motor.jump_boost = Callable()
	player.movement.motor.landed.disconnect(_on_landed)


func step(frame: InputFrame, delta: float) -> void:
	var can_charge: bool = (player.movement.current == MovementState.CROUCH and player.movement.motor.on_floor
		and frame.is_held(InputActions.CROUCH) and not frame.is_casting)
	_charge = minf(_charge + delta / maxf(charge_time, 0.01), 1.0) if can_charge else 0.0


func reset() -> void:
	_charge = 0.0


func charge() -> float:
	return _charge


## Asked by the motor for the height of a jump from the ground.
func _boost(height: float) -> float:
	var share: float = minf(_charge, player.stats.gloop / maxf(gloop_cost, 0.01))
	var was_charged: bool = _charge > 0.0
	_charge = 0.0
	if share <= 0.0:
		if was_charged:
			runner.failed.emit()
		return height
	pay(gloop_cost * share)
	if upgrades() >= 1:
		_shockwave(jump_damage + player.attributes.total.might * jump_might_ratio, jump_radius, jump_knockback)
	return height * (1.0 + (height_factor - 1.0) * share * strength())


func _on_landed(impact_speed: float) -> void:
	if upgrades() >= 2 and impact_speed >= player.movement.config.hard_landing_speed:
		_shockwave(impact_speed * landing_damage_per_speed + player.attributes.total.might * landing_might_ratio, landing_radius, landing_knockback)


## Hurts the enemies around the feet and throws everything there, the player excepted.
func _shockwave(amount: float, reach: float, knockback: float) -> void:
	var radius: float = reach * player.stats.total_effect_range()
	var world: World3D = player.get_world_3d()
	var feet: Vector3 = player.global_position
	var origin: Vector3 = feet + Vector3.UP * CombatController.CENTER_HEIGHT
	var exclude: Array[RID] = [player.get_rid()]
	for victim: Node3D in HitQuery.find(world, feet + Vector3.UP * 0.5, radius, origin, exclude):
		var critical: float = player.combat.roll_critical()
		Stats.find_in(victim).take_hit(Hit.make(amount * critical, DamageType.Kind.PHYSICAL, feet, player, critical > 1.0))
	Knockback.explode(world, feet, radius, knockback, exclude)
	WorldLink.ring(player.get_parent(), feet, radius, SHOCK_COLOR)
