class_name ClassTests
extends RefCounted
## Classes, blocking, knockback and regeneration.

const ARENA: Vector3 = Vector3(15.0, 0.05, 38.0)
const FRONT: Vector3 = Vector3(0.0, 0.6, -5.0)
const BACK: Vector3 = Vector3(0.0, 0.6, 5.0)
const CRATE: PackedScene = preload("res://scenes/props/crate.tscn")

var t: TestRunner
var items: ItemTests
var stats: Stats
var block: BlockController


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	stats = t.player.stats
	block = t.player.block


func run() -> void:
	await _test_definitions()
	await _test_becoming()
	await _test_unknown_class()
	await _test_staff()
	await _test_block_front_and_back()
	await _test_block_only_while_held()
	await _test_block_break()
	await _test_block_cooldown()
	await _test_block_and_attacks()
	await _test_block_while_casting()
	await _test_block_lost_with_shield()
	await _test_block_reduction()
	await _test_shield_without_weapon()
	await _test_turret()
	await _test_knockback_direction()
	await _test_rocket_jump()
	await _test_push_objects()
	await _test_bolts_do_not_push()
	await _test_nudge()
	await _test_prop_returns()
	await _test_regeneration()
	items.clear()
	await t.step(2)


# --- Classes ---

func _test_definitions() -> void:
	var shapes: Array[PackedScene] = []
	for definition: CharacterClass in ClassRegistry.all():
		shapes.append(definition.body)
		var body: Node = definition.body.instantiate()
		t.check("%s has a body" % definition.id, body.get_node_or_null("Body") is MeshInstance3D, "")
		body.free()
		t.check("%s has three accessory points" % definition.id, definition.accessory_points.size() == 3, definition.accessory_points.size())
		t.check("%s is found by its id" % definition.id, ClassRegistry.find(definition.id) == definition, "")
	t.check("four classes with four shapes", shapes.size() == 4 and not shapes.any(func(shape: PackedScene) -> bool: return shapes.count(shape) > 1), shapes.size())
	await t.step(1)


func _test_becoming() -> void:
	var expected: Dictionary[StringName, Array] = {
		&"caster": [&"staff", &""], &"assassin": [&"dagger", &"dagger"], &"tank": [&"short_sword", &"shield"], &"ranger": [&"twig_bow", &""],
	}
	await t.place(ARENA)
	var capsule: CapsuleShape3D = t.player.movement.collider.shape as CapsuleShape3D
	for id: StringName in expected:
		items.give("leaf_pin")
		stats.take_damage(20.0)
		var accepted: bool = t.player.queue_class(id)
		t.check("%s waits for the tick" % id, accepted and t.player.character_class.id != id or id == &"assassin", "")
		await t.step(2)
		t.check("becomes %s" % id, t.player.character_class.id == id and t.player.inventory.character_class == id, t.player.character_class.id)
		t.check("%s starts with the right weapons" % id, [_id_in(Equipment.Slot.WEAPON_RIGHT), _id_in(Equipment.Slot.WEAPON_LEFT)] == expected[id], [_id_in(Equipment.Slot.WEAPON_RIGHT), _id_in(Equipment.Slot.WEAPON_LEFT)])
		t.check("%s starts with nothing else" % id, t.player.inventory.bag.items().is_empty(), "")
		t.check("%s starts healthy" % id, stats.health == 100.0, stats.health)
		t.check("%s has the same collider" % id, is_equal_approx(capsule.height, t.config.stand_height) and is_equal_approx(capsule.radius, t.config.collider_radius), capsule.height)
		var visual: BlobVisual = t.player.get_node("BlobVisual") as BlobVisual
		var hand: FloatingHand = t.player.get_node("HandRight") as FloatingHand
		t.check("%s hands copy the body" % id, (hand._model as MeshInstance3D).mesh == visual.body_mesh.mesh, "")
	t.player.queue_class(&"caster")
	await t.step(2)
	items.wear("scroll_of_fireball")
	t.check("a wizard can use the scroll", not t.player.casting.spells.is_empty(), "")
	t.player.queue_class(&"tank")
	await t.step(2)
	t.check("changing class takes the moves away", t.player.casting.spells.is_empty(), "")


func _test_unknown_class() -> void:
	var before: StringName = t.player.character_class.id
	t.check("unknown classes are refused", not t.player.queue_class(&"dragon") and not t.player.queue_class(&""), "")
	await t.step(2)
	t.check("and change nothing", t.player.character_class.id == before, "")


func _test_staff() -> void:
	await _as(&"caster")
	var dummy: Node3D = _add_dummy(ARENA + Vector3(0.0, 0.0, -6.0))
	# The first hit is the shot; the burning it leaves hurts later (round 25).
	var hits: Array[float] = []
	(dummy.get_node("Stats") as Stats).damaged.connect(func(amount: float, _type: DamageType.Kind, _critical: bool) -> void: hits.append(amount))
	await t.step(2)
	t.input.look = (dummy.global_position + Vector3.UP * 0.7 - CombatController.muzzle_position(t.player.position, t.input.aim)).normalized()
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(50)
	var dealt: float = hits[0] if not hits.is_empty() else 0.0
	var staff: WeaponData = ItemTests.load_item("staff") as WeaponData
	t.check("the staff shoots fireballs, which burn", absf(dealt - CombatTests.hit_of("staff")) < 1.0 and Statuses.find_in(dummy).has(&"burning"), dealt)
	t.check("for some gloop", absf(stats.gloop - (100.0 - staff.primary.gloop_cost) - 52.0 * 4.0 / 60.0) < 0.2, stats.gloop)
	t.input.attack_alt = true
	await t.step(2)
	t.check("and zooms", t.player.combat.is_zooming, "")
	dummy.queue_free()


# --- Blocking ---

func _test_block_front_and_back() -> void:
	await _guard()
	t.check("right click blocks", block.is_blocking, "")
	t.check("and does not zoom", not t.player.combat.is_zooming, "")
	stats.take_damage(20.0, t.player.position + FRONT)
	t.check("damage from the front costs gloop", stats.health == 100.0 and is_equal_approx(stats.gloop, 80.0), [stats.health, stats.gloop])
	stats.take_damage(20.0, t.player.position + Vector3(4.9, 0.0, -1.0))
	t.check("so does damage from the front side", stats.health == 100.0 and is_equal_approx(stats.gloop, 60.0), [stats.health, stats.gloop])
	stats.take_damage(20.0, t.player.position + BACK)
	t.check("damage from behind does not", is_equal_approx(stats.health, 80.0) and is_equal_approx(stats.gloop, 60.0), [stats.health, stats.gloop])
	stats.take_damage(10.0)
	t.check("sourceless damage is not blocked", is_equal_approx(stats.health, 70.0) and is_equal_approx(stats.gloop, 60.0), [stats.health, stats.gloop])
	t.input.aim = TestRunner.SOUTH
	await t.step(1)
	var health: float = stats.health
	stats.take_damage(20.0, t.player.position + BACK)
	t.check("turning around turns the shield", is_equal_approx(stats.health, health), stats.health)


func _test_block_only_while_held() -> void:
	await _guard()
	var gloop: float = stats.gloop
	stats.spend_gloop(50.0)
	await t.step(30)
	t.check("no gloop regeneration while blocking", is_equal_approx(stats.gloop, gloop - 50.0), stats.gloop)
	t.input.attack_alt = false
	await t.step(30)
	t.check("letting go ends the block", not block.is_blocking and stats.gloop > gloop - 50.0, stats.gloop)
	stats.take_damage(10.0, t.player.position + FRONT)
	t.check("then damage hurts", stats.health < 95.0, stats.health)


func _test_block_break() -> void:
	await _guard()
	var breaks: Array[int] = [0]
	var listen: Callable = func() -> void: breaks[0] += 1
	block.broken.connect(listen)
	stats.spend_gloop(70.0)
	stats.take_damage(30.0, t.player.position + FRONT)
	t.check("exactly all gloop still blocks", stats.health == 100.0 and stats.gloop == 0.0 and breaks[0] == 0, [stats.health, stats.gloop])
	stats.reset()
	stats.spend_gloop(70.0)
	stats.take_damage(50.0, t.player.position + FRONT)
	t.check("more than that breaks the block", breaks[0] == 1 and not block.is_blocking and stats.gloop == 0.0, [breaks[0], stats.gloop])
	t.check("the rest hits health", is_equal_approx(stats.health, 80.0), stats.health)
	block.broken.disconnect(listen)


func _test_block_cooldown() -> void:
	await _guard()
	stats.take_damage(150.0, t.player.position + FRONT)
	await t.step(30)
	t.check("no blocking after a break", not block.is_blocking and block.cooldown_left > 3.0, block.cooldown_left)
	t.input.attack_alt = false
	await t.step(3)
	t.input.attack_alt = true
	await t.step(4)
	t.check("and no special attack instead", t.player.combat.current == null, "")
	var health: float = stats.health
	stats.take_damage(5.0, t.player.position + FRONT)
	t.check("damage goes through meanwhile", stats.health < health, stats.health)
	await t.step(230)
	t.check("holding on blocks again after the cooldown", block.is_blocking, block.cooldown_left)


func _test_block_and_attacks() -> void:
	await _guard()
	t.input.attack = true
	await t.step(3)
	t.check("no attacks while blocking", t.player.combat.current == null, "")
	t.input.release_all()
	await t.step(20)
	var hands: Array[int] = []
	var listen: Callable = func(hand: CombatController.Hand, _attack: AttackData) -> void: hands.append(hand)
	t.player.combat.attack_started.connect(listen)
	for i: int in 2:
		t.input.attack = true
		await t.step(2)
		t.input.attack = false
		await t.step(40)
	t.player.combat.attack_started.disconnect(listen)
	t.check("the shield hand does not attack", hands == [0, 0], hands)
	t.input.attack = true
	await t.step(2)
	t.input.attack_alt = true
	await t.step(2)
	t.check("no block in the middle of an attack", not block.is_blocking and t.player.combat.current != null, "")
	t.input.attack = false
	await t.step(40)
	t.check("but right after it", block.is_blocking, "")
	t.check("the special stays off with a shield", t.player.combat.current == null, "")


func _test_block_while_casting() -> void:
	await _guard()
	t.input.cast = true
	await t.step(5)
	t.check("casting keeps the block up", block.is_blocking, "")
	t.input.release_all()
	await t.step(3)
	t.input.cast = true
	await t.step(2)
	t.input.attack_alt = true
	await t.step(3)
	t.check("but cannot start one", not block.is_blocking, "")


func _test_block_lost_with_shield() -> void:
	await _guard()
	var shield: ItemInstance = t.player.inventory.equipment.get_item(Equipment.Slot.WEAPON_LEFT)
	t.player.queue_command(InventoryCommand.to_bag(shield))
	await t.step(2)
	t.check("taking the shield off ends the block", not block.is_blocking, "")
	t.player.queue_command(InventoryCommand.to_slot(shield, Equipment.Slot.WEAPON_LEFT))
	await t.step(2)
	t.check("putting it on starts it again", block.is_blocking, "")
	t.player.queue_command(InventoryCommand.drop(shield))
	await t.step(2)
	stats.take_damage(10.0, t.player.position + FRONT)
	t.check("the block's click never becomes a special", t.player.combat.current == null, "")
	t.check("a dropped shield does not block", not block.is_blocking and stats.health < 95.0, stats.health)
	t.check("gloop regeneration is back on", not stats.gloop_regen_paused, "")


func _test_block_reduction() -> void:
	await _guard()
	items.wear("bark_vest")
	await t.step(1)
	stats.reset()
	var bonus: StatBonuses = t.player.inventory.total_bonuses()
	bonus.damage_reduction = 0.1
	stats.set_bonuses(bonus)
	# Damage reduction has diminishing returns: 10% before the curve.
	# Less than the vest's armor (halved in round 25), so it all goes into the armor.
	var kept: float = 10.0 * (1.0 - Stats.soft(0.1, stats.damage_reduction_half))
	stats.take_damage(10.0, t.player.position + FRONT)
	t.check("reductions count before the shield, armor after it", is_equal_approx(stats.gloop, 100.0 - kept) and stats.armor == stats.total_max_armor(), [stats.gloop, stats.armor])
	stats.take_damage(10.0, t.player.position - FRONT)
	t.check("hits from behind go into the armor", is_equal_approx(stats.gloop, 100.0 - kept) and is_equal_approx(stats.armor, stats.total_max_armor() - kept) and stats.health == stats.total_max_health(), [stats.gloop, stats.armor])
	t.player.refresh_stats()


func _test_shield_without_weapon() -> void:
	await _guard()
	t.player.inventory.apply(InventoryCommand.drop(t.player.inventory.equipment.get_item(Equipment.Slot.WEAPON_RIGHT)))
	await t.step(2)
	t.check("a shield alone blocks", block.is_blocking, "")
	t.input.release_all()
	await t.step(2)
	var hands: Array[int] = []
	var listen: Callable = func(hand: CombatController.Hand, attack: AttackData) -> void: hands.append(hand if attack == t.player.combat.unarmed else 9)
	t.player.combat.attack_started.connect(listen)
	for i: int in 2:
		t.input.attack = true
		await t.step(2)
		t.input.attack = false
		await t.step(40)
	t.player.combat.attack_started.disconnect(listen)
	t.check("the free hand punches", hands == [0, 0], hands)


func _test_turret() -> void:
	await _as(&"tank")
	var turret: Node3D = t.map.get_node("PracticeTurret") as Node3D
	await t.place(turret.position + Vector3(0.0, 0.05, 6.0))
	await t.step(150)
	t.check("the turret hits players", stats.health < 90.0, stats.health)
	await t.place(turret.position + Vector3(0.0, 0.05, 6.0))
	t.input.attack_alt = true
	await t.step(150)
	t.check("a raised shield stops its bolts", stats.health == 100.0 and stats.gloop < 95.0, [stats.health, stats.gloop])
	t.input.release_all()
	await t.place(ARENA)


# --- Knockback ---

func _test_knockback_direction() -> void:
	var right: Vector3 = Knockback.velocity_for(Vector3(1.0, 0.0, 0.0), 3.0, 16.0)
	var far: Vector3 = Knockback.velocity_for(Vector3(2.8, 0.0, 0.0), 3.0, 16.0)
	t.check("pushes away and up", right.x > 8.0 and right.y > 3.0 and is_zero_approx(right.z), right)
	t.check("less further out", far.length() < right.length() * 0.8, [far.length(), right.length()])
	t.check("straight up from below", Knockback.velocity_for(Vector3.ZERO, 3.0, 16.0).is_equal_approx(Vector3(0.0, 16.0, 0.0)), "")
	t.check("never faster than the limit", Knockback.velocity_for(Vector3.UP, 3.0, 500.0).length() <= Knockback.MAX_SPEED + 0.01, "")
	await t.step(1)


func _test_rocket_jump() -> void:
	await _as(&"caster")
	items.wear("scroll_of_fireball")
	await t.place(ARENA)
	t.player.combat.prime((t.player.casting.spells[0] as PrimeAttackSpell).attack)
	t.input.look = Vector3(0.0, -1.0, -0.15).normalized()
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	var highest: float = 0.0
	for i: int in 60:
		await t.step(1)
		highest = maxf(highest, t.player.position.y)
	t.check("a fireball at your feet throws you up", highest > 2.5, highest)
	t.check("without hurting you", stats.health == 100.0, stats.health)
	await t.place(ARENA)
	t.player.velocity = Vector3(9.0, 0.0, 0.0)
	t.player.movement.motor.queue_impulse(Vector3(5.0, 6.0, 0.0))
	await t.step(3)
	t.check("a push adds to your momentum", t.speed() > 13.5 and t.state() == MovementState.AIRBORNE, t.speed())
	await t.step(8)
	t.check("which stays in the air", t.speed() > 13.5, t.speed())


func _test_push_objects() -> void:
	await _as(&"caster")
	var near: RigidBody3D = _add_crate(ARENA + Vector3(0.0, 0.46, -6.0))
	var hidden: RigidBody3D = _add_crate(ARENA + Vector3(0.0, 0.46, -7.6))
	var wall: BlockoutBox = BlockoutBox.new()
	wall.size = Vector3(4.0, 3.0, 0.2)
	wall.position = ARENA + Vector3(0.0, -0.05, -6.8)
	t.player.get_parent().add_child(wall)
	await t.step(20)
	var hidden_before: Vector3 = hidden.global_position
	t.input.look = (near.global_position + Vector3(0.0, 0.0, 0.5) - CombatController.muzzle_position(t.player.position, t.input.aim)).normalized()
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	var fastest: float = 0.0
	for i: int in 40:
		await t.step(1)
		fastest = maxf(fastest, near.linear_velocity.length())
	t.check("fireballs push physics objects", fastest > 4.0, fastest)
	t.check("but not behind walls", hidden.global_position.distance_to(hidden_before) < 0.1, hidden.global_position.distance_to(hidden_before))
	for node: Node in [near, hidden, wall]:
		node.queue_free()
	await t.step(2)


func _test_bolts_do_not_push() -> void:
	await _as(&"assassin")
	items.wear("crossbow")
	var crate: RigidBody3D = _add_crate(ARENA + Vector3(0.0, 0.46, -5.0))
	await t.step(20)
	t.input.look = (crate.global_position - CombatController.muzzle_position(t.player.position, t.input.aim)).normalized()
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	var fastest: float = 0.0
	for i: int in 40:
		await t.step(1)
		fastest = maxf(fastest, crate.linear_velocity.length())
	t.check("bolts do not push", fastest < 0.2, fastest)
	crate.queue_free()
	await t.step(2)


func _test_nudge() -> void:
	await _as(&"assassin")
	await t.place(ARENA)
	var crate: RigidBody3D = _add_crate(ARENA + Vector3(2.0, 0.46, 0.0))
	await t.step(10)
	t.input.move = TestRunner.EAST
	await t.step(60)
	t.check("walking into a crate moves it", crate.global_position.x > ARENA.x + 2.4, crate.global_position.x - ARENA.x)
	t.check("without climbing it", t.player.position.y < 0.3, t.player.position.y)
	t.input.release_all()
	crate.queue_free()
	await t.step(2)


func _test_prop_returns() -> void:
	var crate: RigidBody3D = _add_crate(ARENA + Vector3(0.0, 0.46, -5.0))
	await t.step(5)
	crate.global_position = Vector3(0.0, -30.0, 0.0)
	await t.step(5)
	t.check("a lost object comes back", crate.global_position.distance_to(ARENA + Vector3(0.0, 0.46, -5.0)) < 1.0, crate.global_position)
	crate.queue_free()
	await t.step(2)


# --- Regeneration ---

func _test_regeneration() -> void:
	await _as(&"assassin")
	await t.place(ARENA)
	stats.take_damage(50.0)
	stats.spend_gloop(50.0)
	await t.step(120)
	t.check("health regenerates at its rate", absf(stats.health - 50.0 - 2.0 * stats.health_regen) < 0.1, stats.health)
	t.check("gloop regenerates at its rate", absf(stats.gloop - 50.0 - 2.0 * stats.gloop_regen) < 0.2, stats.gloop)
	stats.heal(49.0)
	stats.add_gloop(49.0)
	await t.step(120)
	t.check("never above the maximum", stats.health == 100.0 and stats.gloop == 100.0, [stats.health, stats.gloop])
	var lone: Stats = Stats.new()
	t.add_child(lone)
	lone.take_damage(1000.0)
	await t.step(30)
	t.check("the dead do not regenerate", lone.health == 0.0 and lone.is_dead(), lone.health)
	lone.reset()
	lone.take_damage(50.0)
	var bonus: StatBonuses = StatBonuses.new()
	bonus.health_regen = 5.0
	lone.set_bonuses(bonus)
	await t.step(60)
	t.check("bonuses add to the rate", absf(lone.health - 56.0) < 0.3, lone.health)
	lone.queue_free()
	await t.step(1)


# --- Helpers ---

func _as(id: StringName) -> void:
	t.player.queue_class(id)
	await t.place(ARENA)


## A knight with a raised shield, looking north, at full health and gloop.
func _guard() -> void:
	await _as(&"tank")
	t.input.attack_alt = true
	await t.step(3)


func _id_in(slot: Equipment.Slot) -> StringName:
	var item: ItemInstance = t.player.inventory.equipment.get_item(slot)
	return item.data.id if item != null else &""


func _add_crate(where: Vector3) -> RigidBody3D:
	var crate: RigidBody3D = CRATE.instantiate() as RigidBody3D
	crate.position = where
	t.player.get_parent().add_child(crate)
	return crate


func _add_dummy(where: Vector3) -> Node3D:
	var dummy: Node3D = CombatTests.DUMMY_SCENE.instantiate() as Node3D
	dummy.position = where
	t.player.get_parent().add_child(dummy)
	return dummy
