class_name Round24Tests
extends RefCounted
## Round 24: four classes whose actions get better at levels 10 and 20, subclasses from the worn special,
## old class ids, the trophies gone, resting regeneration, the Blunderbuss's scatter, the mouse pointer
## and smaller damage numbers.

## Free ground, away from the rest.
const SPOT: Vector3 = Vector3(-30.0, 0.05, 40.0)
const DUMMY: PackedScene = preload("res://scenes/maps/training_dummy.tscn")

var t: TestRunner
var items: ItemTests
var player: Player


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player


func run() -> void:
	items.clear()
	_test_classes()
	await _test_air_jumps()
	await _test_dash()
	await _test_shockwaves()
	await _test_ranger()
	await _test_resting()
	_test_scatter()
	_test_cursor()
	await _test_subclass()
	player.queue_class(&"assassin")
	await t.place(TestRunner.OPEN_GROUND)
	items.clear()


func _as(id: StringName, level: int) -> void:
	player.queue_class(id)
	await t.place(SPOT)
	player.progression.queue_level(level)
	await t.step(2)
	items.clear()
	player.stats.reset()


func _add_dummy(offset: Vector3) -> Node3D:
	var dummy: Node3D = DUMMY.instantiate() as Node3D
	dummy.position = SPOT + offset
	player.get_parent().add_child(dummy)
	return dummy


# --- Classes ---

func _test_classes() -> void:
	var names: Array[String] = []
	for definition: CharacterClass in ClassRegistry.all():
		names.append(definition.display_name)
	t.check("four classes", names == ["Caster", "Assassin", "Tank", "Ranger"], names)
	t.check("old class ids are unknown", ClassRegistry.find(&"brute") == null and ClassRegistry.find(&"wizard") == null, "")
	var tank: CharacterClass = ClassRegistry.find(&"tank")
	t.check("the Tank has the cube, sword and shield, and the high jump", tank.body.resource_path.ends_with("cube.tscn") and tank.starting_items.size() == 2 and tank.action is ChargedJumpAction and tank.action.display_name == "High jump", tank.action.display_name)
	var gone: Array[String] = []
	for path: String in ["res://resources/items/strawman_trophy.tres", "res://resources/items/turret_trophy.tres", "res://resources/spells/call_strawman.tres", "res://resources/statuses/turret_spirit.tres"]:
		if ResourceLoader.exists(path):
			gone.append(path)
	t.check("the trophies and their spirits are gone", gone.is_empty(), gone)
	t.check("damage numbers are small: 8, criticals and sums 16", DamageNumber.NORMAL_SIZE == 8 and DamageNumber.CRITICAL_SIZE == 16 and DamageNumbers.TOTAL_SIZE == 16, "")


# --- Upgrades ---

## Jumps in the air the Caster has, asked of its action as the motor would.
func _air_jumps() -> int:
	var action: DoubleJumpAction = player.action.action as DoubleJumpAction
	player.velocity = Vector3(0.0, 6.0, 0.0)
	var count: int = 0
	while count < 6 and action._take_jump() > 0.0:
		count += 1
	action.reset()
	player.stats.reset()
	return count


func _test_air_jumps() -> void:
	var counts: Array[int] = []
	for level: int in [1, 10, 20]:
		await _as(&"caster", level)
		counts.append(_air_jumps())
	t.check("the Caster jumps once in the air, twice from level 10, three times from 20", counts == [1, 2, 3], counts)


func _test_dash() -> void:
	var costs: Array[float] = []
	for level: int in [1, 10]:
		await _as(&"assassin", level)
		player.stats.gloop_regen = 0.0
		await t.double_tap(InputActions.MOVE_UP)
		await t.step(20)
		costs.append(100.0 - player.stats.gloop)
	var dash: DashAction = player.action.action as DashAction
	player.refresh_stats()
	t.check("the dash costs half from level 10", is_equal_approx(costs[0], dash.gloop_cost) and is_equal_approx(costs[1], dash.cheap_cost) and dash.cheap_cost < dash.gloop_cost, costs)
	await _as(&"assassin", 10)
	var dummy: Node3D = _add_dummy(Vector3(0.0, 0.0, -2.0))
	await t.step(2)
	await t.double_tap(InputActions.MOVE_UP)
	await t.step(30)
	t.check("before level 20 a dummy stops the dash", Stats.find_in(dummy).health == 100.0 and player.global_position.z > dummy.global_position.z, player.global_position.z - dummy.global_position.z)
	await _as(&"assassin", 20)
	dummy.global_position = SPOT + Vector3(0.0, 0.0, -2.0)
	Stats.find_in(dummy).reset()
	await t.step(2)
	await t.double_tap(InputActions.MOVE_UP)
	await t.step(30)
	t.check("from level 20 the dash goes through it and hurts it once", Stats.find_in(dummy).health < 100.0 and player.global_position.z < dummy.global_position.z - 0.5, [Stats.find_in(dummy).health, player.global_position.z - dummy.global_position.z])
	t.check("and it is solid again after", not player.get_collision_exceptions().has(dummy as PhysicsBody3D), "")
	dummy.queue_free()
	await t.step(2)


func _test_shockwaves() -> void:
	var hurt: Array[float] = []
	for level: int in [1, 10]:
		await _as(&"tank", level)
		var dummy: Node3D = _add_dummy(Vector3(1.6, 0.0, 0.0))
		await t.step(2)
		t.input.crouch = true
		await t.step(70)
		t.input.jump = true
		await t.step(3)
		t.input.release_all()
		hurt.append(100.0 - Stats.find_in(dummy).health)
		await t.step_until(func() -> bool: return player.movement.motor.on_floor, 180)
		dummy.queue_free()
	var high: ChargedJumpAction = player.action.action as ChargedJumpAction
	t.check("from level 10 a high jump's take-off shakes the ground", hurt[0] == 0.0 and absf(hurt[1] - (high.jump_damage + player.attributes.total.might * high.jump_might_ratio)) < 0.01, hurt)
	var landings: Array[float] = []
	# Dropped from a height: about 11, 18 and 22 m/s on landing; hard from 15 (round 25).
	for spec: Array in [[10, 4.0], [20, 1.5], [20, 4.0], [20, 6.0]]:
		await _as(&"tank", spec[0])
		var dummy: Node3D = _add_dummy(Vector3(1.6, 0.0, 0.0))
		player.global_position = SPOT + Vector3.UP * float(spec[1])
		player.reset_physics_interpolation()
		await t.step(2)
		await t.step_until(func() -> bool: return player.movement.motor.on_floor, 90)
		await t.step(1)
		landings.append(100.0 - Stats.find_in(dummy).health)
		dummy.queue_free()
		await t.step(1)
	t.check("from level 20 a hard landing does too, the harder the more, and a soft one does not", landings[0] == 0.0 and landings[1] == 0.0 and landings[2] > 0.0 and landings[3] > landings[2] + 3.0, landings)
	await t.step(2)


func _test_ranger() -> void:
	var gravity: Array[float] = []
	for level: int in [1, 10]:
		await _as(&"ranger", level)
		gravity.append(player.movement.motor.gravity_scale)
	t.check("the Ranger falls lighter from level 10", gravity == [1.0, 0.8], gravity)
	t.check("but hits no harder in the air before 20", is_equal_approx(player.action.damage_factor(), 1.0), "")
	await _as(&"ranger", 20)
	var on_ground: float = player.action.damage_factor()
	player.global_position = SPOT + Vector3.UP * 3.0
	player.reset_physics_interpolation()
	await t.step(3)
	t.check("from level 20 it hits a quarter harder in the air", is_equal_approx(on_ground, 1.0) and is_equal_approx(player.action.damage_factor(), 1.25) and not player.movement.motor.on_floor, [on_ground, player.action.damage_factor()])
	await t.step_until(func() -> bool: return player.movement.motor.on_floor, 120)


# --- Regeneration ---

func _test_resting() -> void:
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	await _as(&"caster", 1)
	var stats: Stats = player.stats
	stats.spend_gloop(stats.gloop - 10.0)
	stats.combat_left = 0.0
	var rate: float = stats.gloop_regen_rate()
	await t.step(60)
	var resting: float = stats.gloop - 10.0
	stats.spend_gloop(stats.gloop - 10.0)
	stats.enter_combat()
	await t.step(60)
	var fighting: float = stats.gloop - 10.0
	t.check("out of combat gloop comes back three times as fast", absf(resting - rate * 3.0) < 0.2 and absf(fighting - rate) < 0.2, [resting, fighting, rate])
	t.use_config(TestRunner.neutral_config())
	stats.reset()


# --- The Blunderbuss ---

func _test_scatter() -> void:
	var shot: AttackData = load("res://resources/attacks/blunderbuss_shot.tres") as AttackData
	var look: Vector3 = Vector3(0.2, 0.1, -1.0).normalized()
	var angles: Array[float] = []
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 3
	var first: Array[Vector3] = []
	for i: int in shot.projectile_count:
		var direction: Vector3 = CombatController.shot_direction(shot, look, i, random)
		first.append(direction)
		angles.append(rad_to_deg(direction.angle_to(look)))
	random.seed = 3
	var again: bool = true
	for i: int in shot.projectile_count:
		again = again and CombatController.shot_direction(shot, look, i, random).is_equal_approx(first[i])
	var half: float = shot.spread * 0.5
	var inside: bool = angles.slice(1).all(func(angle: float) -> bool: return angle <= half + 0.01 and angle >= half * (1.0 - shot.scatter) - 0.01)
	var spread_out: float = (angles.slice(1).max() as float) - (angles.slice(1).min() as float)
	t.check("the middle pellet flies on the aim, the others scatter inside the cone", is_zero_approx(angles[0]) and inside and spread_out > 0.5, angles)
	t.check("the same way every time from the same seed", again, "")


# --- The mouse pointer ---

func _test_cursor() -> void:
	var picture: Image = MouseCursor.image(2)
	var size: Vector2i = (Vector2i(MouseCursor.ARROW[0].length(), MouseCursor.ARROW.size()) + MouseCursor.SHADOW_OFFSET) * 2
	t.check("the pointer is a doubled arrow with room for its shadow", picture.get_size() == size, picture.get_size())
	t.check("its tip is the top left corner, outlined", _near(picture.get_pixel(0, 0), MouseCursor.OUTLINE), picture.get_pixel(0, 0))
	# Below the end of the arrow's right edge only the shadow falls.
	t.check("with a soft shadow down and right", _near(picture.get_pixel(24, 24), MouseCursor.SHADOW), picture.get_pixel(24, 24))
	t.check("larger on large windows", MouseCursor.scale_for(1080) == 2 and MouseCursor.scale_for(2160) == 4, "")


## Equal within what 8 bits a channel keep.
static func _near(a: Color, b: Color) -> bool:
	return Vector4(a.r - b.r, a.g - b.g, a.b - b.b, a.a - b.a).length() < 0.01


# --- Subclasses ---

func _test_subclass() -> void:
	await _as(&"caster", 1)
	items.wear("pact")
	t.check("the worn special names the subclass", InventoryPanel.class_title(player) == "Caster: Warlock", InventoryPanel.class_title(player))
	items.clear()
	t.check("without one there is only the class", InventoryPanel.class_title(player) == "Caster", InventoryPanel.class_title(player))
	var card: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("whistle")), player)
	t.check("a special's card says its subclass", card.kind_text.ends_with(", Summoner"), card.kind_text)
	var tagged: Array[StringName] = []
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		var data: SpecialData = load(ItemTests.ITEM_FOLDER + file) as SpecialData
		if data != null and data.subclass.is_empty():
			tagged.append(data.id)
	t.check("every special has a subclass but the Chain", tagged == [&"chain"], tagged)
