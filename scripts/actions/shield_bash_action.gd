class_name ShieldBashAction
extends ClassAction
## Attack while blocking: spends all gloop, hurts enemies in front and throws everything there,
## allies included. The gloop cost is the least it needs.

## Damage per point of Might, on top of gloop times [member WeaponData.bash_ratio].
@export var might_ratio: float = 0.4
## Distance of the hit sphere in front of the body, and its radius.
@export var reach: float = 1.2
@export var radius: float = 1.15

@export_group("Push")
@export var base_push: float = 5.0
## Extra speed per gloop spent.
@export var push_per_gloop: float = 0.14
## Upward part of the push.
@export_range(0.0, 1.0, 0.05) var lift: float = 0.35


func step(frame: InputFrame, _delta: float) -> void:
	var shield: ItemInstance = player.block.find_shield_item()
	if frame.is_casting or not player.block.is_blocking or shield == null:
		return
	if not player.input_buffer.consume_press(InputActions.ATTACK, 0.0):
		return
	var gloop: float = player.stats.gloop
	if gloop < gloop_cost:
		runner.failed.emit()
	elif pay(gloop):
		_bash(frame.aim, gloop, shield)


## Returns the damage for an amount of gloop.
func damage_for(gloop: float, shield: ItemInstance) -> float:
	var ratio: float = (shield.data as WeaponData).bash_ratio_for(shield.quality)
	return gloop * ratio + player.attributes.total.might * might_ratio


## Returns the speed things are thrown with.
func push_for(gloop: float) -> float:
	return minf((base_push + push_per_gloop * gloop) * strength(), Knockback.MAX_SPEED)


func _bash(aim: Vector2, gloop: float, shield: ItemInstance) -> void:
	var world: World3D = player.get_world_3d()
	var forward: Vector3 = Vector3(aim.x, 0.0, aim.y)
	var size: float = player.stats.total_size()
	var origin: Vector3 = player.global_position + Vector3.UP * CombatController.CENTER_HEIGHT
	var center: Vector3 = origin + forward * reach * size
	var exclude: Array[RID] = [player.get_rid()]
	for victim: Node3D in HitQuery.find(world, center, radius * size, origin, exclude):
		var critical: float = player.combat.roll_critical()
		Stats.find_in(victim).take_hit(Hit.make(damage_for(gloop, shield) * critical, DamageType.Kind.PHYSICAL, origin, player, critical > 1.0))
	var push: Vector3 = (forward + Vector3.UP * lift).normalized() * push_for(gloop)
	for body: Node3D in HitQuery.find_bodies(world, center, radius * size, origin, HitQuery.PUSH_MASK, exclude):
		Knockback.push(body, push)
