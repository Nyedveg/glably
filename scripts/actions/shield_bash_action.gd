class_name ShieldBashAction
extends ClassAction
## Attack while blocking with a shield. Every class can, the same way (see
## [member ClassActionRunner.bash]). Costs a flat
## [member ClassAction.gloop_cost], hurts enemies in front and throws everything there, allies
## included, the harder the more it hurts.

## Damage before Might, times the shield's [member WeaponData.bash_ratio] at its tier.
@export var damage: float = 15.0
## Damage per point of Might.
@export var might_ratio: float = 0.4
## Distance of the hit sphere in front of the body, and its radius.
@export var reach: float = 1.2
@export var radius: float = 1.15

@export_group("Push")
@export var base_push: float = 6.0
## Extra speed per point of damage.
@export var push_per_damage: float = 0.2
## Upward part of the push.
@export_range(0.0, 1.0, 0.05) var lift: float = 0.35


func step(frame: InputFrame, _delta: float) -> void:
	var shield: ItemInstance = player.block.find_shield_item()
	if frame.is_casting or not player.block.is_blocking or shield == null:
		return
	if not player.input_buffer.consume_press(InputActions.ATTACK, 0.0):
		return
	if pay(gloop_cost):
		_bash(frame.aim, shield)


## Returns the damage of a bash with a shield.
func damage_for(shield: ItemInstance) -> float:
	return damage * (shield.data as WeaponData).bash_ratio_for(shield.quality) + player.attributes.total.might * might_ratio


## Returns the speed things are thrown with by a bash of this much damage.
func push_for(amount: float) -> float:
	return minf(base_push + push_per_damage * amount, Knockback.MAX_SPEED)


func _bash(aim: Vector2, shield: ItemInstance) -> void:
	var world: World3D = player.get_world_3d()
	var forward: Vector3 = Vector3(aim.x, 0.0, aim.y)
	var size: float = player.stats.total_size()
	var origin: Vector3 = player.global_position + Vector3.UP * CombatController.CENTER_HEIGHT
	var center: Vector3 = origin + forward * reach * size
	var exclude: Array[RID] = [player.get_rid()]
	var amount: float = damage_for(shield)
	for victim: Node3D in HitQuery.find(world, center, radius * size, origin, exclude):
		var critical: float = player.combat.roll_critical()
		var hit: Hit = Hit.make(amount * critical, DamageType.Kind.PHYSICAL, origin, player, critical > 1.0)
		hit.is_melee = true
		Stats.find_in(victim).take_hit(hit)
	var push: Vector3 = (forward + Vector3.UP * lift).normalized() * push_for(amount)
	for body: Node3D in HitQuery.find_bodies(world, center, radius * size, origin, HitQuery.PUSH_MASK, exclude):
		Knockback.push(body, push)
