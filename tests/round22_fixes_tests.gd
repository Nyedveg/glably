class_name Round22FixesTests
extends RefCounted
## Round 22 fixes: a pet that stays on the ground, swings past by a hair and waits behind where its
## wearer goes; a body that stands square on the ground below its middle, not on the collider's floor;
## physical resistance from Hardness;
## white physical and pale blue magic damage numbers.

## Free ground for a staircase, away from the rest.
const STAIRS: Vector3 = Vector3(30.0, 0.0, 40.0)
## The 25° ramp of the test map: its foot, and where its flat top begins.
const RAMP_FOOT: Vector3 = Vector3(-29.0, 0.05, -9.0)
const RAMP_TOP_Z: float = -23.5
## Partway up the 45° ramp.
const STEEP_RAMP: Vector3 = Vector3(-15.0, 3.1, -15.0)
## Just past the east edge of Platform1 (top 1 m, edge at x = 17).
const BOX_EDGE: Vector3 = Vector3(17.25, 1.05, 12.0)

var t: TestRunner
var items: ItemTests
var player: Player


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player


func run() -> void:
	items.clear()
	player.queue_class(&"assassin")
	await t.step(2)
	items.wear("pill_bug")
	await t.step(2)
	await _test_pet_landing()
	await _test_pet_stairs()
	await _test_pet_ramp()
	await _test_pet_stop()
	await _test_pet_behind()
	items.clear()
	await _test_tilt()
	await _test_physical_resistance()
	_test_number_colours()
	items.clear()
	t.input.release_all()
	await t.step(2)


# --- The pet ---

func _test_pet_landing() -> void:
	await t.place(TestRunner.OPEN_GROUND + Vector3.UP * 6.0, false)
	var deepest: float = await _deepest(90)
	t.check("a pet never sinks into the floor when its wearer lands from high up", deepest > -0.01, deepest)


func _test_pet_stairs() -> void:
	var steps: Array[BlockoutBox] = []
	for i: int in range(1, 5):
		var length: float = 6.0 - 0.8 * i
		steps.append(_box(STAIRS + Vector3(0.0, 0.0, -0.8 * i - length * 0.5), Vector3(4.0, 0.3 * i, length)))
	await t.place(STAIRS + Vector3(0.0, 0.05, 1.5))
	await t.step(30)
	t.input.move = TestRunner.NORTH
	var up: float = await _deepest_until(func() -> bool: return player.global_position.z < STAIRS.z - 4.5, 120)
	t.input.move = Vector2.ZERO
	var settled: float = await _deepest(40)
	t.input.move = TestRunner.SOUTH
	var down: float = await _deepest_until(func() -> bool: return player.global_position.z > STAIRS.z + 1.5, 120)
	t.input.move = Vector2.ZERO
	var after: float = await _deepest(30)
	var deepest: float = minf(minf(up, settled), minf(down, after))
	t.check("nor in the steps of stairs it follows up and down", deepest > -0.01 and player.global_position.z > STAIRS.z + 1.0, [up, settled, down, after])
	for step: BlockoutBox in steps:
		step.queue_free()
	await t.step(2)


func _test_pet_ramp() -> void:
	await t.place(RAMP_FOOT)
	t.input.move = TestRunner.NORTH
	var up: float = await _deepest_until(func() -> bool: return player.global_position.z < RAMP_TOP_Z, 180)
	t.input.move = Vector2.ZERO
	var crest: float = await _deepest(40)
	t.input.move = TestRunner.SOUTH
	var down: float = await _deepest_until(func() -> bool: return player.global_position.z > RAMP_FOOT.z, 180)
	t.input.move = Vector2.ZERO
	var deepest: float = minf(minf(up, crest), down)
	t.check("nor in a ramp and over its crest", deepest > -0.01 and player.global_position.z > RAMP_FOOT.z, [up, crest, down])


func _test_pet_stop() -> void:
	var pet: PetEffect = _pet()
	await t.place(TestRunner.OPEN_GROUND)
	t.input.move = TestRunner.EAST
	await t.step(60)
	t.input.move = Vector2.ZERO
	var trail: Array[float] = []
	for i: int in 120:
		await t.step(1)
		trail.append(pet.positions[0].x)
	var place: float = pet._place_of(0).x
	var past: float = 0.0
	for x: float in trail:
		past = maxf(past, x - place)
	t.check("when its wearer stops, it swings past its place by less than 4 cm and settles", past < 0.04 and absf(trail.back() - place) < 0.02, [past, trail.back() - place])


func _test_pet_behind() -> void:
	var pet: PetEffect = _pet()
	await t.place(TestRunner.OPEN_GROUND)
	t.input.move = TestRunner.EAST
	await t.step(40)
	t.input.move = Vector2.ZERO
	await t.step(40)
	var place: Vector3 = pet._place_of(0)
	t.check("it waits behind where its wearer went", place.x < player.global_position.x - 0.5, place - player.global_position)
	t.input.aim = TestRunner.SOUTH
	await t.step(10)
	t.input.aim = TestRunner.EAST
	await t.step(10)
	var turned: Vector3 = pet._place_of(0)
	t.check("turning the camera does not swing it around", turned.distance_to(place) < 0.01, turned - place)
	t.input.aim = InputFrame.DEFAULT_AIM
	t.input.move = TestRunner.SOUTH
	await t.step(30)
	var running: Vector3 = pet._place_of(0)
	t.input.move = Vector2.ZERO
	t.check("running toward the camera, it stays behind, not ahead", running.z < player.global_position.z - 0.5, running - player.global_position)
	await t.step(20)


## How far the pet went below the ground under it, at most, over some ticks. Negative is below.
func _deepest(ticks: int) -> float:
	return await _deepest_until(func() -> bool: return false, ticks)


func _deepest_until(done: Callable, max_ticks: int) -> float:
	var pet: PetEffect = _pet()
	var deepest: float = INF
	for i: int in max_ticks:
		await t.step(1)
		var at: Vector3 = pet.positions[0]
		var hit: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at + Vector3.DOWN * 3.0, HitQuery.WORLD_MASK))
		if not hit.is_empty():
			deepest = minf(deepest, at.y - (hit["position"] as Vector3).y)
		if done.call():
			break
	return deepest


func _pet() -> PetEffect:
	for effect: ItemEffect in player.effects.all():
		if effect is PetEffect:
			return effect as PetEffect
	return null


# --- The body's lean ---

func _test_tilt() -> void:
	var blob: BlobVisual = player.get_node("BlobVisual") as BlobVisual
	# Velocity and pokes lean it by at most this much.
	var most: float = rad_to_deg(atan(1.5 * tan(deg_to_rad(blob.lean_angle)))) + 0.5
	await t.place(STEEP_RAMP)
	await t.step(40)
	var ramp: Vector3 = player.movement.motor.floor_normal
	var standing: float = _tilt(ramp)
	t.check("standing on a 45° ramp the body stands square on it", standing < 1.0 and player.movement.motor.floor_angle() > 40.0, [standing, player.movement.motor.floor_angle()])
	t.input.move = TestRunner.NORTH
	var climbing: float = 0.0
	for i: int in 30:
		await t.step(1)
		if player.movement.motor.floor_angle() > 40.0:
			climbing = maxf(climbing, _tilt(ramp))
	t.input.move = Vector2.ZERO
	t.check("walking up it, it leans from the ramp no more than on flat ground", climbing <= most, [climbing, most])
	await t.place(BOX_EDGE, false)
	# What it leaned on the steep ramp just before dies down first (shown at 12 poses a second).
	await t.step(15)
	var on_edge: float = 0.0
	var floor_tilt: float = 0.0
	for i: int in 30:
		await t.step(1)
		on_edge = maxf(on_edge, _tilt())
		floor_tilt = maxf(floor_tilt, player.movement.motor.floor_angle())
	t.check("on the edge of a box, whose collider's floor tilts, it does not tilt with it", on_edge <= most and floor_tilt > 5.0, [on_edge, floor_tilt])


## Degrees between the body's up and world up, or another up.
func _tilt(up: Vector3 = Vector3.UP) -> float:
	var lean: Node3D = player.get_node("BlobVisual/Lean") as Node3D
	return rad_to_deg((lean.quaternion * Vector3.UP).angle_to(up))


# --- Physical resistance ---

func _test_physical_resistance() -> void:
	var real: AttributeConfig = load("res://resources/attribute_config.tres") as AttributeConfig
	var hard: AttributeValues = AttributeValues.new()
	hard.hardness = 200.0
	var gives: float = real.bonuses_for(hard).physical_resistance
	t.check("200 Hardness give 50% physical resistance", is_equal_approx(Stats.soft(gives, real.physical_resistance_half), 0.5), gives)
	var tank: float = Stats.soft(real.bonuses_for(ClassRegistry.find(&"tank").max_attributes).physical_resistance, real.physical_resistance_half)
	t.check("a Tank has 18% at its class maximum", absf(tank - 0.18) < 0.01, tank)
	var lone: Stats = Stats.new()
	lone.max_health = 1000.0
	lone.health_regen = 0.0
	t.add_child(lone)
	var bonus: StatBonuses = StatBonuses.new()
	bonus.physical_resistance = 1.0
	lone.set_bonuses(bonus)
	t.check("it halves physical hits at 50%", is_equal_approx(_lost(lone, 20.0, DamageType.Kind.PHYSICAL), 10.0), _lost(lone, 20.0, DamageType.Kind.PHYSICAL))
	var others: Array[float] = []
	for type: DamageType.Kind in [DamageType.Kind.FIRE, DamageType.Kind.FROST, DamageType.Kind.POISON, DamageType.Kind.ENVIRONMENT]:
		others.append(_lost(lone, 20.0, type))
	t.check("and leaves magic, poison and the environment alone", others.all(func(lost: float) -> bool: return is_equal_approx(lost, 20.0)), others)
	lone.queue_free()
	items.clear()
	var data: ItemData = ItemTests.load_item("candle_stub").duplicate() as ItemData
	data.bonuses = StatBonuses.new()
	data.bonuses.physical_resistance = 0.1
	data.secondary = null
	data.tertiary = null
	var worn: ItemInstance = ItemInstance.create(data)
	player.inventory.pick_up(worn)
	player.inventory.apply(InventoryCommand.to_slot(worn, InventoryCommand.ANY_SLOT))
	await t.step(2)
	var from_gear: float = player.inventory.total_bonuses().physical_resistance
	var total: float = player.stats.total_physical_resistance()
	t.check("gear adds to it, before the curve", from_gear > 0.0 and is_equal_approx(total, Stats.soft(from_gear, player.stats.physical_resistance_half)), [from_gear, total])
	var lines: PackedStringArray = worn.bonuses().describe()
	t.check("and says so on its card", Array(lines).any(func(line: String) -> bool: return line.ends_with("% physical resistance")), lines)
	var row: CharacterSheet.Row = null
	var hardness: CharacterSheet.Row = null
	for each: CharacterSheet.Row in CharacterSheet.rows(player):
		if each.key == &"physical_resistance":
			row = each
		if each.kind == AttributeValues.Kind.HARDNESS:
			hardness = each
	t.check("the stats page has a row for it among the defences, with its own icon", row != null and row.group == 2 and row.value == "%d%%" % roundi(total * 100.0) and not row.gear.is_empty() and StatIcon.SHAPES.has(row.icon), row.value if row != null else "")
	var tip: String = CharacterSheet.tip(player, hardness).text if hardness != null else ""
	t.check("Hardness tells what it gives", tip.contains("200 points give 50% physical resistance"), tip)
	items.clear()
	await t.step(2)


## Health lost to one hit.
func _lost(target: Stats, amount: float, type: DamageType.Kind) -> float:
	target.reset()
	target.take_hit(Hit.make(amount, type, Stats.NO_SOURCE))
	return 1000.0 - target.health


# --- Damage numbers ---

func _test_number_colours() -> void:
	var physical: Color = DamageNumber.color_of(DamageType.Kind.PHYSICAL)
	t.check("physical damage numbers are white", minf(physical.r, minf(physical.g, physical.b)) > 0.95, physical)
	var magic: Array[Color] = []
	for type: DamageType.Kind in DamageType.MAGIC:
		magic.append(DamageNumber.color_of(type))
	var blue: Color = DamageNumber.MAGIC_COLOR
	t.check("every magic type is the same pale blue", magic.size() == 4 and magic.all(func(color: Color) -> bool: return color == blue) and blue.b > 0.95 and blue.r < blue.b - 0.2, magic)
	t.check("poison and environment keep their colours", DamageNumber.color_of(DamageType.Kind.POISON) == DamageType.COLORS[DamageType.Kind.POISON] and DamageNumber.color_of(DamageType.Kind.ENVIRONMENT) == DamageType.COLORS[DamageType.Kind.ENVIRONMENT], "")
	var number: DamageNumber = DamageNumber.spawn(t, Vector3.ZERO, 12.0, DamageType.Kind.FROST, true)
	t.check("a critical magic hit is pale blue with its red outline, size and mark", Color(number.modulate, 1.0).is_equal_approx(blue) and number.outline_modulate == DamageType.CRITICAL_OUTLINE and number.font_size == DamageNumber.CRITICAL_SIZE and number.text == "12!", [number.modulate, number.text])
	number.queue_free()


func _box(where: Vector3, size: Vector3) -> BlockoutBox:
	var box: BlockoutBox = BlockoutBox.new()
	box.size = size
	player.get_parent().add_child(box)
	box.global_position = where
	return box
