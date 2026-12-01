class_name CombatTests
extends RefCounted
## Attacks, zoom, projectiles and the Scroll of Fireball.

const DUMMY_SCENE: PackedScene = preload("res://scenes/maps/training_dummy.tscn")
const ARENA: Vector3 = Vector3(5.0, 0.05, 38.0)

var t: TestRunner
var items: ItemTests
var combat: CombatController
var dummy: Node3D


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	combat = t.player.combat


func run() -> void:
	t.player.inventory.character_class = &"caster"
	dummy = DUMMY_SCENE.instantiate() as Node3D
	t.player.get_parent().add_child(dummy)
	await _test_unarmed()
	await _test_melee()
	await _test_out_of_reach()
	await _test_behind_wall()
	await _test_alternating()
	await _test_auto_attack()
	await _test_auto_attack_pauses()
	await _test_auto_attack_and_casting()
	await _test_auto_attack_and_shield()
	await _test_magic_cost()
	await _test_left_only()
	await _test_sword_special()
	await _test_dagger_lunge()
	await _test_zoom()
	await _test_crossbow()
	await _test_bolt_stops_at_wall()
	await _test_fireball()
	await _test_fireball_wrong_order()
	await _test_fireball_needs_scroll()
	await _test_fireball_needs_gloop()
	await _test_fireball_lost()
	await _test_fireball_explosion()
	await _test_casting_blocks_attacks()
	await _test_longest_command_wins()
	await _test_hands()
	dummy.queue_free()
	items.clear()
	await t.step(2)


func _test_unarmed() -> void:
	await _start(1.2)
	await _click()
	t.check("unarmed punch", _damage_dealt() == 5.0, _damage_dealt())
	items.wear("stone_fists")
	await _start(1.2, false)
	await _click()
	# At F they have no attributes yet.
	t.check("stone fists add damage", is_equal_approx(_damage_dealt(), 5.0 + 20.0 / 3.0), _damage_dealt())
	items.wear("short_sword")
	await _start(1.2, false)
	await _click()
	t.check("but not to weapons", is_equal_approx(_damage_dealt(), hit_of("short_sword")), _damage_dealt())


func _test_melee() -> void:
	await _start(1.3)
	items.wear("short_sword")
	t.input.attack = true
	await t.step(3)
	t.check("a windup comes first", _damage_dealt() == 0.0 and combat.current != null, _damage_dealt())
	await t.step(15)
	t.input.attack = false
	await t.step(40)
	t.check("a swing hits exactly once", is_equal_approx(_damage_dealt(), hit_of("short_sword")), _damage_dealt())
	await _start(1.3, false)
	items.wear("short_sword")
	for i: int in 3:
		t.input.attack = true
		await t.step(2)
		t.input.attack = false
		await t.step(2)
	t.check("clicks during an attack do not stack", _damage_dealt() <= hit_of("short_sword") + 0.001, _damage_dealt())
	await t.step(60)


func _test_out_of_reach() -> void:
	await _start(3.5)
	items.wear("short_sword")
	await _click()
	t.check("out of reach misses", _damage_dealt() == 0.0, _damage_dealt())
	await _start(1.3)
	items.wear("short_sword")
	t.input.aim = TestRunner.SOUTH
	await _click()
	t.check("facing away misses", _damage_dealt() == 0.0, _damage_dealt())


func _test_behind_wall() -> void:
	await _start(1.6)
	items.wear("short_sword")
	var wall: BlockoutBox = _add_wall(ARENA + Vector3(0.0, 0.0, -0.8))
	await t.step(2)
	await _click()
	t.check("melee does not hit through walls", _damage_dealt() == 0.0, _damage_dealt())
	wall.queue_free()
	await t.step(2)


func _test_alternating() -> void:
	await _start(1.2)
	items.wear("short_sword")
	items.wear("dagger")
	var hands: Array[int] = []
	var listen: Callable = func(hand: CombatController.Hand, _attack: AttackData) -> void: hands.append(hand)
	combat.attack_started.connect(listen)
	await _click()
	await _click()
	await _click()
	combat.attack_started.disconnect(listen)
	t.check("left click alternates hands", hands == [0, 1, 0], hands)
	t.check("each hand uses its own weapon", is_equal_approx(_damage_dealt(), hit_of("short_sword") * 2.0 + hit_of("dagger")), _damage_dealt())


# --- Holding the button ---

func _test_auto_attack() -> void:
	await _start(1.2)
	items.wear("short_sword")
	items.wear("dagger")
	var hands: Array[int] = []
	var listen: Callable = func(hand: CombatController.Hand, _attack: AttackData) -> void: hands.append(hand)
	combat.attack_started.connect(listen)
	t.input.attack = true
	await t.step(80)
	t.check("holding the button repeats, with both hands", hands.size() >= 3 and hands.slice(0, 3) == [0, 1, 0], hands)
	t.input.attack = false
	await t.step(40)
	var count: int = hands.size()
	await t.step(40)
	t.check("letting go ends it", hands.size() == count and combat.current == null, [count, hands.size()])
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(60)
	t.check("a click is still one attack", hands.size() == count + 1, hands.size())
	combat.attack_started.disconnect(listen)
	items.clear()
	items.wear("short_sword")
	var specials: Array[int] = [0]
	var listen_special: Callable = func(_hand: CombatController.Hand, _attack: AttackData) -> void: specials[0] += 1
	combat.attack_started.connect(listen_special)
	t.input.attack_alt = true
	await t.step(120)
	t.check("special attacks do not repeat", specials[0] == 1, specials[0])
	combat.attack_started.disconnect(listen_special)
	t.input.release_all()


func _test_auto_attack_pauses() -> void:
	var dagger: WeaponData = ItemTests.load_item("dagger") as WeaponData
	await _start(6.0)
	items.wear("dagger")
	t.input.attack = true
	await t.step(20)
	t.player.queue_respawn()
	await t.step(30)
	t.check("a respawn ends it, even with the button down", combat.current == null and not combat._repeats, "")
	t.input.release_all()
	await t.step(2)
	t.input.attack = true
	await t.step_until(func() -> bool: return combat.elapsed < 0.02, 60)
	t.input.attack_alt = true
	await t.step(2)
	t.input.attack_alt = false
	var special_seen: bool = await t.step_until(func() -> bool: return combat.current == dagger.special, 30)
	t.check("a special attack gets in between", special_seen, "")
	var again: bool = await t.step_until(func() -> bool: return combat.current == dagger.primary, 60)
	t.check("and then it goes on", again, "")
	t.input.release_all()
	await t.step(60)
	# As if the button was held in a menu: down, but never pressed.
	t.input.attack = true
	t.input._previous[InputActions.ATTACK] = true
	await t.step(20)
	t.check("a button that was never pressed does nothing", combat.current == null, "")
	t.input.release_all()
	await t.step(2)


func _test_auto_attack_and_casting() -> void:
	await _start(6.0)
	items.wear("dagger")
	t.input.attack = true
	await t.step(10)
	t.input.cast = true
	await t.step(40)
	t.check("casting pauses it", combat.current == null, "")
	t.input.cast = false
	await t.step(4)
	t.check("afterwards it goes on", combat.current != null, "")
	t.input.release_all()
	await t.step(40)
	t.input.cast = true
	await t.step(2)
	t.input.attack = true
	await t.step(5)
	t.input.cast = false
	await t.step(30)
	t.check("a press made while casting never starts it, however long it is held", combat.current == null, "")
	t.input.release_all()
	await t.step(2)
	t.input.attack = true
	await t.step(5)
	t.input.cast = true
	await t.step(2)
	t.input.attack = false
	await t.step(2)
	t.input.attack = true
	await t.step(30)
	t.input.cast = false
	await t.step(30)
	t.check("nor if it was let go and pressed again meanwhile", combat.current == null, "")
	t.input.release_all()
	await t.step(2)
	items.wear("scroll_of_fireball")
	t.input.attack = true
	await t.step(10)
	await _cast_fireball()
	await t.step(2)
	t.check("a spell is thrown by the held button", combat.current != null and combat.current.display_name == "Fireball", "")
	t.input.release_all()
	await t.step(60)


func _test_auto_attack_and_shield() -> void:
	await _start(6.0)
	items.wear("short_sword")
	items.wear("shield")
	t.input.attack = true
	await t.step(20)
	t.input.attack_alt = true
	await t.step(60)
	t.check("blocking pauses it", t.player.block.is_blocking and combat.current == null, "")
	t.input.attack_alt = false
	await t.step(4)
	t.check("afterwards it goes on again", combat.current != null and not t.player.block.is_blocking, "")
	t.input.release_all()
	await t.step(40)


# --- Magic weapons ---

func _test_magic_cost() -> void:
	var staff: WeaponData = ItemTests.load_item("staff") as WeaponData
	await _start(1.3)
	items.wear("staff")
	t.player.stats.gloop_regen_paused = true
	await t.step(1)
	var flashes: Array[int] = [0]
	var listen: Callable = func() -> void: flashes[0] += 1
	combat.starved.connect(listen)
	# Into the sky, or the explosion would throw the player out of reach.
	t.input.look = Vector3.UP
	t.player.stats.spend_gloop(100.0 - staff.primary.gloop_cost - 1.0)
	t.input.attack = true
	await t.step(2)
	t.check("a shot is paid when it starts", absf(t.player.stats.gloop - 1.0) < 0.3 and combat.current == staff.primary, t.player.stats.gloop)
	var bonked: bool = await t.step_until(func() -> bool: return combat.current == staff.fallback, 120)
	t.check("without enough gloop it becomes a weak free hit", bonked and t.player.stats.gloop < staff.primary.gloop_cost, [bonked, t.player.stats.gloop])
	t.input.attack = false
	t.check("and the interface is told", flashes[0] == 1, flashes[0])
	var before: float = _damage_dealt()
	# A slow weapon: its free hit takes as long as a shot.
	await t.step(70)
	t.check("that only hurts a little", is_equal_approx(_damage_dealt() - before, staff.fallback.total_damage()), _damage_dealt() - before)
	t.player.stats.reset()
	await _click()
	t.check("with gloop it shoots again", t.player.stats.gloop < 99.0 and flashes[0] == 1, t.player.stats.gloop)
	combat.starved.disconnect(listen)
	items.clear()
	await _start(1.2)
	t.player.stats.reset()
	for id: String in ["short_sword", "dagger", "crossbow", "maul"]:
		items.clear()
		items.wear(id)
		await _click()
	t.check("other weapons are free", t.player.stats.gloop == 100.0, t.player.stats.gloop)
	items.clear()


func _test_left_only() -> void:
	await _start(1.2)
	items.wear("dagger", Equipment.Slot.WEAPON_LEFT)
	var hands: Array[int] = []
	var listen: Callable = func(hand: CombatController.Hand, _attack: AttackData) -> void: hands.append(hand)
	combat.attack_started.connect(listen)
	await _click()
	await _click()
	combat.attack_started.disconnect(listen)
	t.check("a lone left weapon is the main weapon", hands == [1, 1] and is_equal_approx(_damage_dealt(), hit_of("dagger") * 2.0), [hands, _damage_dealt()])


func _test_sword_special() -> void:
	await _start(1.6)
	items.wear("short_sword")
	t.input.aim = TestRunner.SOUTH
	await _click_alt()
	t.check("spin slash hits all around", is_equal_approx(_damage_dealt(), special_of("short_sword")), _damage_dealt())
	t.check("melee right click does not zoom", not combat.is_zooming, "")


func _test_dagger_lunge() -> void:
	await _start(3.2)
	items.wear("dagger")
	var start: float = t.player.position.z
	await _click_alt()
	t.check("lunge moves forward", start - t.player.position.z > 1.2, start - t.player.position.z)
	t.check("lunge hits what it reaches", is_equal_approx(_damage_dealt(), special_of("dagger")), _damage_dealt())


func _test_zoom() -> void:
	await _start(6.0)
	t.input.attack_alt = true
	await t.step(3)
	t.check("unarmed right click zooms", combat.is_zooming, "")
	items.wear("short_sword")
	await t.step(2)
	t.check("a melee weapon ends the zoom", not combat.is_zooming, "")
	items.wear("crossbow")
	await t.step(2)
	t.check("a ranged weapon zooms", combat.is_zooming, "")
	t.input.cast = true
	await t.step(3)
	t.check("casting keeps the zoom", combat.is_zooming, "")
	t.input.release_all()
	await t.step(3)
	t.check("letting go ends the zoom", not combat.is_zooming, "")


func _test_crossbow() -> void:
	await _start(8.0)
	items.wear("crossbow")
	_aim_at(dummy.global_position + Vector3.UP * 0.9)
	var shots: Array[int] = [0]
	var listen: Callable = func(_projectile: Projectile) -> void: shots[0] += 1
	combat.projectile_launched.connect(listen)
	await _click()
	t.check("a bolt hits where it is aimed", absf(_damage_dealt() - hit_of("crossbow")) < 0.01, _damage_dealt())
	_aim_at(dummy.global_position + Vector3(2.5, 0.9, 0.0))
	await _click()
	t.check("and misses next to it", absf(_damage_dealt() - hit_of("crossbow")) < 0.01, _damage_dealt())
	t.check("one shot per click", shots[0] == 2, shots[0])
	combat.projectile_launched.disconnect(listen)


func _test_bolt_stops_at_wall() -> void:
	await _start(6.0)
	items.wear("crossbow")
	var far_wall: BlockoutBox = _add_wall(ARENA + Vector3(0.0, 0.0, -3.0))
	await t.step(2)
	_aim_at(dummy.global_position + Vector3.UP * 0.9)
	await _click()
	t.check("walls stop bolts", _damage_dealt() == 0.0, _damage_dealt())
	far_wall.queue_free()
	# Closer than the muzzle: the shot must not start on the other side.
	var near_wall: BlockoutBox = _add_wall(ARENA + Vector3(0.0, 0.0, -0.65))
	await t.step(2)
	await _click()
	t.check("no shooting through a wall at the muzzle", _damage_dealt() == 0.0, _damage_dealt())
	near_wall.queue_free()
	await t.step(2)


func _test_fireball() -> void:
	await _start(8.0)
	items.wear("scroll_of_fireball")
	t.input.cast = true
	await t.step(2)
	for action: StringName in [InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.MOVE_LEFT]:
		await t.tap(action)
	t.check("the command is recognised", t.player.casting.current_match() != null, "")
	t.check("nothing is cast before release", combat.primed == null and t.player.stats.gloop == 100.0, t.player.stats.gloop)
	t.input.cast = false
	await t.step(2)
	t.check("release primes the next attack", combat.primed != null, "")
	t.check("and costs gloop", absf(t.player.stats.gloop - 75.0) < 0.5, t.player.stats.gloop)
	_aim_at(dummy.global_position + Vector3.UP * 0.6)
	await _click()
	t.check("the next attack is a fireball", absf(_damage_dealt() - 35.0) < 2.0, _damage_dealt())
	t.check("only one", combat.primed == null, "")
	# It burns now: put the fire out to compare.
	Statuses.find_in(dummy).clear()
	var before: float = _damage_dealt()
	await _click()
	t.check("then attacks are normal again", _damage_dealt() == before, _damage_dealt())


func _test_fireball_wrong_order() -> void:
	await _start(8.0)
	# The cast that works uses one up.
	items.wear("scroll_of_fireball")
	items.wear("scroll_of_fireball")
	await _cast([InputActions.MOVE_RIGHT, InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT])
	t.check("a wrong sequence does nothing", combat.primed == null and t.player.stats.gloop == 100.0, "")
	await _cast([InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT])
	t.check("an incomplete sequence does nothing", combat.primed == null, "")
	await _cast([InputActions.MOVE_UP, InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.MOVE_LEFT])
	t.check("a sequence ending in the command works", combat.primed != null, "")
	combat.clear_primed()
	t.player.stats.reset()
	await _cast([InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.MOVE_LEFT, InputActions.MOVE_UP])
	t.check("input after the command cancels it", combat.primed == null, "")


func _test_fireball_needs_scroll() -> void:
	await _start(8.0)
	items.give("scroll_of_fireball")
	await _cast_fireball()
	t.check("a scroll in the bag does nothing", combat.primed == null and t.player.stats.gloop == 100.0, "")


func _test_fireball_needs_gloop() -> void:
	await _start(8.0)
	items.wear("scroll_of_fireball")
	t.player.stats.spend_gloop(95.0)
	var failures: Array[int] = [0]
	var listen: Callable = func(_spell: Spell) -> void: failures[0] += 1
	t.player.casting.cast_failed.connect(listen)
	await _cast_fireball()
	t.player.casting.cast_failed.disconnect(listen)
	t.check("no fireball without gloop", combat.primed == null and failures[0] == 1, failures[0])


func _test_fireball_lost() -> void:
	await _start(8.0)
	var scroll: ItemInstance = items.wear("scroll_of_fireball")
	await _cast_fireball()
	t.check("casting uses the scroll up, and its fireball stays primed", t.player.inventory.find(scroll.uid) == null and combat.primed != null and combat.primed_source == scroll, "")
	t.player.stats.take_damage(1000.0)
	await t.step(4)
	t.check("so does going down", combat.primed == null, "")
	await t.place(t.player.position)


func _test_fireball_explosion() -> void:
	await _start(5.0)
	items.wear("scroll_of_fireball")
	items.wear("scroll_of_fireball")
	await _cast_fireball()
	# At the ground beside the dummy.
	_aim_at(dummy.global_position + Vector3(1.8, 0.0, 0.0))
	await _click()
	t.check("explosions hit things nearby, but less", _damage_dealt() > 8.0 and _damage_dealt() < 32.0, _damage_dealt())
	t.player.stats.reset()
	await _cast_fireball()
	var health: float = t.player.stats.health
	_aim_at(t.player.position + Vector3(0.0, 0.0, -0.9))
	await _click()
	t.check("no damage to yourself", t.player.stats.health == health, t.player.stats.health)


func _test_casting_blocks_attacks() -> void:
	await _start(1.3)
	items.wear("short_sword")
	t.input.cast = true
	await t.step(2)
	t.input.attack = true
	await t.step(3)
	t.input.attack = false
	await t.step(3)
	t.check("clicks while casting do not attack", combat.current == null and _damage_dealt() == 0.0, "")
	t.check("they become tokens", t.player.casting.tokens.size() == 1, t.player.casting.tokens.size())
	t.input.cast = false
	await t.step(20)
	t.check("not even after release", _damage_dealt() == 0.0, _damage_dealt())


func _test_longest_command_wins() -> void:
	await _start(8.0)
	var short_spell: Spell = Spell.new()
	short_spell.command = [InputActions.MOVE_LEFT]
	var long_spell: Spell = Spell.new()
	long_spell.command = [InputActions.MOVE_UP, InputActions.MOVE_LEFT]
	t.player.casting.spells = [short_spell, long_spell]
	t.input.cast = true
	await t.step(2)
	await t.tap(InputActions.MOVE_UP)
	await t.tap(InputActions.MOVE_LEFT)
	t.check("the longest command wins", t.player.casting.current_match() == long_spell, "")
	t.input.cast = false
	await t.step(2)
	t.player.casting.spells = []


## Hands are only looks. They pass through everything and never end up far away.
func _test_hands() -> void:
	items.clear()
	var right: FloatingHand = t.player.get_node("HandRight") as FloatingHand
	# Along a wall, close enough for the right hand to be inside it. The wall is at x = 17.6.
	await t.place(Vector3(17.0, 0.05, -21.0))
	await t.step(60)
	var offset: Vector3 = right.global_position - t.player.position
	t.input.move = TestRunner.NORTH
	var furthest: float = 0.0
	for i: int in 30:
		await t.step(1)
		furthest = maxf(furthest, (right.global_position - t.player.position).distance_to(offset))
	t.check("hands do not get stuck on walls", furthest < 0.45, furthest)
	t.input.release_all()
	await t.place(ARENA)
	t.player.movement.motor.request_dash(TestRunner.EAST, 20.0, 0.4, 11.0)
	furthest = 0.0
	for i: int in 40:
		await t.step(1)
		furthest = maxf(furthest, right.global_position.distance_to(t.player.position))
	t.check("hands keep up with a dash", furthest < 2.0, furthest)
	await t.step(90)
	var resting: float = right.global_position.distance_to(t.player.position + Vector3.UP * 0.6)
	t.check("hands come to rest beside the body", resting > 0.6 and resting < 1.0, resting)


# --- Helpers ---

## Puts the player in the arena, facing a fresh dummy at the given distance.
func _start(distance: float, empty_inventory: bool = true) -> void:
	if empty_inventory:
		items.clear()
	await t.place(ARENA)
	dummy.global_position = ARENA + Vector3(0.0, 0.0, -distance)
	(dummy.get_node("Stats") as Stats).reset()
	# A fireball before may have left it burning.
	Statuses.find_in(dummy).clear()
	await t.step(2)


## Damage of the normal attack of a weapon at F, without attributes.
static func hit_of(id: String) -> float:
	return (ItemTests.load_item(id) as WeaponData).primary.total_damage()


## Damage of the special attack of a weapon at F, without attributes.
static func special_of(id: String) -> float:
	return (ItemTests.load_item(id) as WeaponData).special.total_damage()


func _damage_dealt() -> float:
	return 100.0 - (dummy.get_node("Stats") as Stats).health


func _aim_at(point: Vector3) -> void:
	var muzzle: Vector3 = CombatController.muzzle_position(t.player.position, t.input.aim)
	t.input.look = (point - muzzle).normalized()


## Clicks and waits until the attack, and anything it shot, is over.
func _click() -> void:
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(50)


func _click_alt() -> void:
	t.input.attack_alt = true
	await t.step(2)
	t.input.attack_alt = false
	await t.step(60)


func _cast(sequence: Array[StringName]) -> void:
	t.input.cast = true
	await t.step(2)
	for action: StringName in sequence:
		await t.tap(action)
	t.input.cast = false
	await t.step(2)


func _cast_fireball() -> void:
	await _cast([InputActions.MOVE_LEFT, InputActions.MOVE_RIGHT, InputActions.MOVE_LEFT])


func _add_wall(where: Vector3) -> BlockoutBox:
	var wall: BlockoutBox = BlockoutBox.new()
	wall.size = Vector3(4.0, 3.0, 0.2)
	wall.position = where
	t.player.get_parent().add_child(wall)
	return wall
