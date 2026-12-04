class_name TestRunner
extends Node
## Headless simulation tests on the real test map, driven by scripted input.
##
## godot --headless --fixed-fps 60 --path . res://tests/run_tests.tscn
## The exit code is the number of failed checks. Items and combat have their own suites.

const MAP: PackedScene = preload("res://scenes/maps/test_map.tscn")
const NORTH: Vector2 = Vector2(0.0, -1.0)
const SOUTH: Vector2 = Vector2(0.0, 1.0)
const EAST: Vector2 = Vector2(1.0, 0.0)
const WEST: Vector2 = Vector2(-1.0, 0.0)
const OPEN_GROUND: Vector3 = Vector3(0.0, 0.05, 30.0)
## Where the character slots are saved during tests.
const SAVE_FILE: String = "user://test_characters.json"

## The test map, with the shell of the player and its menus in it.
var map: Node
var player: Player
var motor: MovementMotor
var config: MovementConfig
var input: ScriptedInputSource
var _failures: int = 0
var _checks: int = 0


func _ready() -> void:
	# No test asks the router, calls out on the network or starts Steam.
	NetSession.is_private = true
	map = MAP.instantiate()
	# Settings of whoever plays here must not change what is tested.
	(map.get_node("Shell/StartMenu") as StartMenu).loads_settings = false
	# Nor may tests touch the characters saved on it.
	(map.get_node("Shell/CharacterSlots") as CharacterSlots).save_path = SAVE_FILE
	# Nor travel to the estate when a test makes a character.
	(map.get_node("Shell/CharacterSlots") as CharacterSlots).home_map = ""
	clear_saves()
	add_child(map)
	# Drops must be the same in every run.
	LootDropper.world_seed = 1
	GameSettings.use_defaults(get_tree())
	player = map.get_node("Shell/Player") as Player
	input = ScriptedInputSource.new()
	add_child(input)
	player.input_source = input
	motor = player.movement.motor
	config = player.movement.config
	# Round numbers in every test; attributes and critical hits have their own.
	use_config(neutral_config())
	player.stats.critical_chance = 0.0
	await _run_all()
	clear_saves()
	print("\n%d checks, %d failed" % [_checks, _failures])
	await ChipSound.stop_all(get_tree())
	get_tree().quit(_failures)


## Removes the save file of the tests and what writing it leaves beside it.
static func clear_saves() -> void:
	for suffix: String in ["", ".tmp", ".broken"]:
		DirAccess.remove_absolute(SAVE_FILE + suffix)


func _run_all() -> void:
	await _test_walk()
	await _test_jump()
	await _test_jump_cut()
	await _test_coyote()
	await _test_jump_buffer()
	await _test_crouch()
	await _test_crouch_headroom()
	await _test_slide_on_ramps()
	await _test_no_slide_when_flat()
	await _test_slide_exit()
	await _test_slide_jump()
	await _test_run_out()
	await _test_slide_steering()
	await _test_steep_slope()
	await _test_wall_slide()
	await _test_wall_jump()
	await _test_wall_jump_cost()
	await _test_slide_dust()
	await _test_chimney()
	await _test_single_wall()
	await _test_single_wall_not_climbable()
	await _test_platform_gaps()
	await _test_air_momentum()
	await _test_air_turn()
	await _test_air_brake()
	await _test_flat_slide_at_speed()
	await _test_slide_hopping()
	await _test_casting_blocks_movement()
	await _test_casting_blocks_jump()
	await _test_casting_tokens()
	await _test_casting_keeps_slide()
	await _test_dash_directions()
	await _test_dash_cost()
	await _test_dash_timing()
	await _test_dash_in_air()
	await _test_dash_wall()
	await _test_dash_momentum()
	await _test_dash_into_slide()
	await _test_dash_not_while_casting()
	await _test_stats()
	await _test_zones()
	await _test_death()
	await _test_kill_plane()
	_test_input_frame()
	await _test_input_buffer()
	await ItemTests.new(self).run()
	await CombatTests.new(self).run()
	await VaultTests.new(self).run()
	await ClassTests.new(self).run()
	await DamageTests.new(self).run()
	await InterfaceTests.new(self).run()
	await AttributeTests.new(self).run()
	await ActionTests.new(self).run()
	await LootTests.new(self).run()
	await TierTests.new(self).run()
	await GearTests.new(self).run()
	await ArmorTests.new(self).run()
	await CardTests.new(self).run()
	await SocialTests.new(self).run()
	await StatusTests.new(self).run()
	await HotbarTests.new(self).run()
	await SpecialTests.new(self).run()
	await ThirdSpecialTests.new(self).run()
	await Round11Tests.new(self).run()
	await Round12Tests.new(self).run()
	await Round13Tests.new(self).run()
	await Round14Tests.new(self).run()
	await Round15Tests.new(self).run()
	await Round16Tests.new(self).run()
	await SoundTests.new(self).run()
	await Round18Tests.new(self).run()
	await Round19Tests.new(self).run()
	await Round20Tests.new(self).run()
	await Round22FixesTests.new(self).run()
	await Round22WeaponsTests.new(self).run()
	await Round22SpellsTests.new(self).run()
	await Round22InventoryTests.new(self).run()
	await Round22ProjectilesTests.new(self).run()
	await Round22ArsenalTests.new(self).run()
	await Round23Tests.new(self).run()
	await Round24Tests.new(self).run()
	await Round25Tests.new(self).run()
	await Round26Tests.new(self).run()
	await Round27Tests.new(self).run()
	await Round28Tests.new(self).run()
	await Round29Tests.new(self).run()
	await Round30Tests.new(self).run()
	await Round31Tests.new(self).run()
	await Round32Tests.new(self).run()
	await Round33Tests.new(self).run()
	await Round34Tests.new(self).run()
	await Round34Stage2Tests.new(self).run()
	await Round34Stage3Tests.new(self).run()
	await Round34Stage4Tests.new(self).run()
	await Round34Stage5Tests.new(self).run()
	await NetTests.new(self).run()
	await SteamTests.new(self).run()
	await TalkTests.new(self).run()


## Attributes that give nothing: 100 health and gloop, normal size, speed and damage.
static func neutral_config() -> AttributeConfig:
	var neutral: AttributeConfig = AttributeConfig.new()
	neutral.start_share = 0.0
	# Gear gives attributes too, and they must not matter either.
	for property: Dictionary in neutral.get_property_list():
		var field: String = property["name"]
		if field.ends_with("_per_point"):
			neutral.set(field, 0.0)
	neutral.base_health = 100.0
	neutral.base_health_regen = 1.0
	neutral.base_gloop = 100.0
	neutral.base_gloop_regen = 4.0
	neutral.resting_regen = 1.0
	neutral.base_size = 1.0
	neutral.size_growth = 0.0
	return neutral


## Replaces the attribute rules of the player.
func use_config(new_config: AttributeConfig) -> void:
	player.attributes.config = new_config
	player.progression.config = new_config
	player.progression.reset()
	player.refresh_stats()
	player.stats.reset()


# --- Movement ---

func _test_walk() -> void:
	await place(OPEN_GROUND)
	check("idle at rest", state() == MovementState.IDLE, state())
	input.move = EAST
	await step(2)
	var early: float = speed()
	check("acceleration is gradual", early > 0.1 and early < config.walk_speed * 0.6, early)
	await step(40)
	check("reaches walk speed", is_equal_approx(speed(), config.walk_speed), speed())
	check("walk state", state() == MovementState.WALK, state())
	input.move = Vector2.ZERO
	await step(2)
	check("deceleration is gradual", speed() > 1.0, speed())
	await step(40)
	check("stops", speed() < 0.01 and state() == MovementState.IDLE, speed())


func _test_jump() -> void:
	await place(OPEN_GROUND)
	var apex: float = await _jump_apex(60)
	check("full jump reaches jump_height", absf(apex - config.jump_height) < 0.08, apex)


func _test_jump_cut() -> void:
	await place(OPEN_GROUND)
	var apex: float = await _jump_apex(4)
	check("early release cuts the jump", apex > 0.3 and apex < config.jump_height * 0.75, apex)


func _test_coyote() -> void:
	# Walk east off Platform3 (top 3.5 m) and jump late.
	for late: bool in [false, true]:
		await place(Vector3(28.0, 3.55, 12.0))
		input.move = EAST
		await step_until(func() -> bool: return not motor.on_floor, 60)
		await step(10 if late else 3)
		input.jump = true
		await step(2)
		if late:
			check("no jump after coyote time", player.velocity.y < 0.0, player.velocity.y)
		else:
			check("coyote jump works", player.velocity.y > 5.0, player.velocity.y)


func _test_jump_buffer() -> void:
	await place(OPEN_GROUND + Vector3.UP * 2.0, false)
	await step_until(func() -> bool: return player.position.y < 0.8, 60)
	check("still airborne when pressing early", not motor.on_floor, player.position.y)
	input.jump = true
	var rose: bool = await step_until(func() -> bool: return player.velocity.y > 5.0, 10)
	check("buffered jump fires on landing", rose, player.velocity.y)


func _test_crouch() -> void:
	await place(OPEN_GROUND)
	var capsule: CapsuleShape3D = player.movement.collider.shape as CapsuleShape3D
	input.crouch = true
	input.move = EAST
	await step(40)
	check("crouch state", state() == MovementState.CROUCH, state())
	check("crouch shrinks collider", is_equal_approx(capsule.height, config.crouch_height), capsule.height)
	check("crouch speed", is_equal_approx(speed(), config.crouch_speed), speed())
	check("feet stay on the ground", absf(player.position.y) < 0.05, player.position.y)
	input.release_all()
	await step(20)
	check("standing restores collider", is_equal_approx(capsule.height, config.stand_height), capsule.height)


func _test_crouch_headroom() -> void:
	var ceiling: BlockoutBox = BlockoutBox.new()
	ceiling.size = Vector3(3.0, 0.5, 3.0)
	ceiling.position = OPEN_GROUND + Vector3(5.0, 1.0, 0.0)
	add_child(ceiling)
	await place(OPEN_GROUND)
	input.crouch = true
	input.move = EAST
	await step_until(func() -> bool: return player.position.x > 5.0, 200)
	input.release_all()
	await step(20)
	check("stays crouched under a low ceiling", motor.crouch.crouched, state())
	input.move = EAST
	await step_until(func() -> bool: return player.position.x > 8.0, 200)
	check("stands up once clear", not motor.crouch.crouched, state())
	ceiling.queue_free()
	await step(2)


func _test_slide_on_ramps() -> void:
	var ramps: Dictionary[float, float] = {15.0: -36.0, 25.0: -29.0, 35.0: -22.0, 45.0: -15.0}
	var previous_speed: float = 0.0
	for angle: float in ramps:
		var z: float = -12.0 - 3.0 / tan(deg_to_rad(angle))
		await place(Vector3(ramps[angle], 3.1, z))
		await step(10)
		check("%d° is standable" % angle, motor.on_floor and speed() < 0.1, speed())
		check("%d° angle is read" % angle, absf(motor.floor_angle() - angle) < 1.0, motor.floor_angle())
		input.crouch = true
		await step(20)
		check("%d° slides" % angle, state() == MovementState.SLIDE, state())
		check("%d° slides downhill" % angle, player.velocity.z > 0.5, player.velocity.z)
		check("%d° is faster than the previous" % angle, speed() > previous_speed, speed())
		previous_speed = speed()
		var peak: float = 0.0
		for i: int in 60:
			await step(1)
			peak = maxf(peak, speed())
			if player.position.z > -11.0:
				break
		check("%d° keeps the floor and its speed at the foot" % angle, motor.on_floor and speed() > peak * 0.9, [speed(), peak])


func _test_no_slide_when_flat() -> void:
	await place(OPEN_GROUND)
	input.move = EAST
	await step(30)
	input.crouch = true
	await step(5)
	check("no slide on flat ground", state() == MovementState.CROUCH, state())


func _test_slide_exit() -> void:
	await place(Vector3(-29.0, 3.1, -12.0 - 3.0 / tan(deg_to_rad(25.0))))
	await step(10)
	input.crouch = true
	await step(20)
	input.crouch = false
	await step(2)
	check("releasing crouch ends the slide", state() == MovementState.WALK, state())


func _test_slide_jump() -> void:
	await place(Vector3(42.0, 8.1, -10.0 - 8.0 / tan(deg_to_rad(20.0))))
	await step(10)
	input.crouch = true
	await step(60)
	var before: float = speed()
	input.jump = true
	await step(3)
	check("jump ends the slide", state() == MovementState.AIRBORNE, state())
	var expected: float = motor.walk_speed() + (before - motor.walk_speed()) * config.slide_jump_keep
	check("a slide jump keeps part of the speed", absf(speed() - expected) < 0.3 and before > motor.walk_speed() + 0.5, [before, speed(), expected])
	var after: float = speed()
	input.crouch = false
	await step(15)
	check("momentum survives in the air", speed() > after * 0.97, [after, speed()])


func _test_run_out() -> void:
	await place(Vector3(42.0, 9.6, -10.0 - 9.5 / tan(deg_to_rad(20.0))))
	await step(10)
	input.crouch = true
	await step_until(func() -> bool: return player.position.z > -8.0, 400)
	var start: float = speed()
	check("long ramp builds speed", start > 12.0, start)
	check("still sliding on the flat", state() == MovementState.SLIDE, state())
	await step(30)
	check("run-out decays gradually", speed() < start - 1.0 and speed() > start * 0.6, [start, speed()])
	var ended: bool = await step_until(func() -> bool: return state() == MovementState.CROUCH, 400)
	check("slide ends on its own", ended, state())
	print("    long slide: %.1f m/s at the foot, stopped %.1f m later" % [start, player.position.z + 8.0])


func _test_slide_steering() -> void:
	await place(Vector3(42.0, 9.6, -10.0 - 9.5 / tan(deg_to_rad(20.0))))
	await step(10)
	input.crouch = true
	await step_until(func() -> bool: return player.position.z > -8.0, 400)
	var before: float = speed()
	input.move = WEST
	await step(15)
	var angle: float = rad_to_deg(absf(SOUTH.angle_to(motor.horizontal_velocity())))
	check("slide steers, but only a little", angle > 4.0 and angle < 30.0, angle)
	check("steering does not add speed", speed() <= before, [before, speed()])


func _test_steep_slope() -> void:
	await place(Vector3(-42.0, 0.05, 17.0))
	input.move = NORTH
	var highest: float = 0.0
	for i: int in 240:
		input.jump = i % 20 < 10
		await step(1)
		highest = maxf(highest, player.position.y)
	check("60° cannot be climbed, even by jumping", highest < config.jump_height + 0.6, highest)


func _test_wall_slide() -> void:
	# The right face of the single wall is at x = 28.5.
	await place(Vector3(28.95, 4.5, -23.0), false)
	var slid: bool = await step_until(func() -> bool: return state() == MovementState.WALL_SLIDE, 20)
	check("touching a wall is enough to slide down it", slid, state())
	await step(20)
	check("wall slide limits fall speed", not motor.on_floor and player.velocity.y >= -config.wall_slide_speed - 0.1 and player.velocity.y < -0.5, player.velocity.y)
	check("the hands are on the wall", _is_on_wall("HandRight") and _is_on_wall("HandLeft"), player.get_node("HandRight").global_position)
	var effects: SlideEffects = player.get_node("SlideEffects") as SlideEffects
	check("dust flies from the hands", effects._hands[0].emitting and effects._hands[1].emitting and not effects._feet.emitting, "")
	input.move = WEST
	await step(3)
	check("pushing into the wall changes nothing", state() == MovementState.WALL_SLIDE, state())
	input.move = EAST
	await step(3)
	check("pushing away lets go", state() == MovementState.AIRBORNE, state())
	await step(2)
	check("then there is no dust", not effects._hands[0].emitting, "")
	await place(Vector3(28.95, 5.5, -23.0), false)
	await step(int(config.wall_slide_max_time * 60.0) + 25)
	check("wall slide does not last", state() != MovementState.WALL_SLIDE, state())
	# Flying past a wall without falling along it.
	await place(Vector3(28.92, 4.5, -21.0), false)
	await step(3)
	player.velocity = Vector3(3.0, -6.0, 0.0)
	await step(1)
	check("flying away from a wall does not stick", state() == MovementState.AIRBORNE, state())


func _is_on_wall(hand_name: String) -> bool:
	return absf((player.get_node(hand_name) as Node3D).global_position.x - 28.56) < 0.15


func _test_slide_dust() -> void:
	await place(Vector3(42.0, 8.1, -10.0 - 8.0 / tan(deg_to_rad(20.0))))
	await step(10)
	input.crouch = true
	await step(60)
	var effects: SlideEffects = player.get_node("SlideEffects") as SlideEffects
	check("dust flies while sliding down a ramp", effects._feet.emitting and not effects._hands[0].emitting, speed())
	input.crouch = false
	await step(5)
	check("and stops with the slide", not effects._feet.emitting, state())


func _test_wall_jump_cost() -> void:
	await place(Vector3(28.95, 4.0, -23.0), false)
	await step_until(func() -> bool: return state() == MovementState.WALL_SLIDE, 20)
	var gloop: float = player.stats.gloop
	input.jump = true
	await step(2)
	check("a wall jump costs gloop", player.velocity.x > 4.0 and absf(gloop - config.wall_jump_cost - player.stats.gloop) < 0.3, player.stats.gloop)
	await place(Vector3(28.95, 4.0, -23.0), false)
	await step_until(func() -> bool: return state() == MovementState.WALL_SLIDE, 20)
	player.stats.spend_gloop(player.stats.gloop - 1.0)
	var failures: Array[int] = [0]
	var count: Callable = func() -> void: failures[0] += 1
	motor.wall_jump_failed.connect(count)
	input.jump = true
	await step(6)
	motor.wall_jump_failed.disconnect(count)
	check("no wall jump without gloop", player.velocity.x < 1.0 and player.velocity.y < 0.0 and player.stats.gloop < 2.0, [player.velocity, player.stats.gloop])
	check("which is reported once", failures[0] == 1, failures[0])
	await place(OPEN_GROUND)
	player.stats.spend_gloop(player.stats.gloop)
	input.jump = true
	await step(2)
	check("normal jumps stay free", player.velocity.y > 5.0, player.velocity.y)


func _test_wall_jump() -> void:
	await place(Vector3(28.95, 4.0, -23.0), false)
	input.move = WEST
	await step_until(func() -> bool: return state() == MovementState.WALL_SLIDE, 20)
	input.jump = true
	await step(2)
	check("wall jump goes up", player.velocity.y > 5.0, player.velocity.y)
	check("wall jump goes away from the wall", player.velocity.x > config.wall_jump_push * 0.8, player.velocity.x)
	var lock_ticks: int = int(config.wall_jump_lock_time * 60.0) - 2
	await step(lock_ticks)
	check("air control is reduced after a wall jump", player.velocity.x > config.wall_jump_push * 0.7, player.velocity.x)
	check("does not stick back at once", state() == MovementState.AIRBORNE, state())


func _test_chimney() -> void:
	await place(Vector3(16.0, 0.05, -23.0))
	var direction: Vector2 = WEST
	var held_ticks: int = 0
	var wall_jumps: Array[int] = [0]
	var count: Callable = func(_normal: Vector3) -> void: wall_jumps[0] += 1
	motor.wall_jumped.connect(count)
	var reached: bool = false
	input.jump = true
	for i: int in 900:
		input.move = NORTH if player.position.y > 8.6 else direction
		if motor.wall.is_touching() and not input.jump and player.position.y < 8.6:
			input.jump = true
			held_ticks = 0
			direction = -direction
		elif input.jump:
			held_ticks += 1
			if held_ticks > 14:
				input.jump = false
		await step(1)
		if motor.on_floor and player.position.y > 8.4:
			reached = true
			break
	motor.wall_jumped.disconnect(count)
	check("chimney ledge is reachable", reached, player.position)
	check("walls can be chained", wall_jumps[0] >= 3, wall_jumps[0])
	print("    chimney: %d wall jumps" % wall_jumps[0])


func _test_single_wall() -> void:
	await place(Vector3(29.2, 0.05, -23.0))
	input.move = WEST
	input.jump = true
	await step(14)
	input.jump = false
	await step(2)
	input.jump = true
	await step(2)
	input.move = EAST
	var landed: bool = await step_until(func() -> bool: return motor.on_floor and player.position.y > 3.3, 90)
	check("single wall leads onto the platform", landed, player.position)


func _test_single_wall_not_climbable() -> void:
	await place(Vector3(29.2, 0.05, -23.0))
	var highest: float = 0.0
	input.move = WEST
	for i: int in 400:
		input.jump = i % 24 < 14
		await step(1)
		highest = maxf(highest, player.position.y)
	check("one wall alone cannot be climbed", highest < 5.9, highest)


func _test_platform_gaps() -> void:
	await place(Vector3(14.0, 1.05, 12.0))
	# Right edge of the platform jumped from -> height of the next one.
	var gaps: Dictionary[float, float] = {17.0: 2.0, 23.0: 3.5}
	for edge: float in gaps:
		input.move = EAST
		await step_until(func() -> bool: return player.position.x > edge - 0.3, 90)
		input.jump = true
		var landed: bool = await step_until(func() -> bool: return motor.on_floor and player.position.y > gaps[edge] - 0.05, 90)
		check("platform at %.1f m is reachable" % gaps[edge], landed, player.position)
		input.release_all()
		await step(20)
	await place(Vector3(27.0, 3.55, 11.0))
	input.move = NORTH
	input.jump = true
	var top: bool = await step_until(func() -> bool: return motor.on_floor and player.position.y > 4.95, 90)
	check("platform at 5.0 m is reachable", top, player.position)


# --- Momentum ---

func _test_air_momentum() -> void:
	await place(OPEN_GROUND)
	input.move = EAST
	await step(30)
	input.jump = true
	await step(3)
	input.move = Vector2.ZERO
	await step(25)
	check("momentum persists in the air without input", not motor.on_floor and speed() > config.walk_speed * 0.99, speed())


func _test_air_turn() -> void:
	await launch(Vector3(16.0, 8.0, 0.0))
	input.move = SOUTH
	await step(20)
	var turned: float = rad_to_deg(EAST.angle_to(motor.horizontal_velocity()))
	check("steering turns the air velocity", turned > 20.0 and turned <= 91.0, turned)
	check("a turn in the air keeps the speed", absf(speed() - 16.0) < 0.1, speed())


func _test_air_brake() -> void:
	await launch(Vector3(16.0, 8.0, 0.0))
	input.move = WEST
	await step(20)
	check("pushing against the motion brakes", speed() < 10.0, speed())


func _test_flat_slide_at_speed() -> void:
	await place(OPEN_GROUND)
	player.velocity = Vector3(14.0, 0.0, 0.0)
	input.crouch = true
	input.move = EAST
	await step(3)
	check("fast crouch slides on flat ground", state() == MovementState.SLIDE, state())
	check("flat slide never adds speed", speed() < 14.0, speed())


## Holding crouch on the flat against jumping out of the slide again and again.
func _test_slide_hopping() -> void:
	const TICKS: int = 120
	const START: Vector3 = Vector3(-25.0, 0.05, 30.0)
	await place(START)
	player.velocity = Vector3(16.0, 0.0, 0.0)
	input.crouch = true
	await step(TICKS)
	var held: float = speed()
	await place(START)
	player.velocity = Vector3(16.0, 0.0, 0.0)
	input.crouch = true
	var fastest: float = 0.0
	for i: int in TICKS:
		# A human-like hop: jump a moment after each landing.
		input.jump = not motor.on_floor or i % 4 == 3
		await step(1)
		fastest = maxf(fastest, speed())
	check("slide hops keep more speed than holding crouch", speed() > held + 2.0, [speed(), held])
	check("but not much more than walking", speed() < 10.0, speed())
	check("slide hops never gain speed on the flat", fastest <= 16.01, fastest)
	print("    from 16 m/s after 2 s: held slide %.1f m/s, slide hops %.1f m/s" % [held, speed()])


# --- Casting ---

func _test_casting_blocks_movement() -> void:
	await place(OPEN_GROUND)
	input.move = EAST
	input.keys = [InputActions.MOVE_RIGHT]
	await step(30)
	input.cast = true
	await step(4)
	check("casting coasts instead of stopping dead", speed() > 4.0, speed())
	await step(50)
	check("casting blocks walking", speed() < 0.1, speed())
	check("keys held on entry are not tokens", player.casting.tokens.is_empty(), player.casting.tokens.size())
	input.cast = false
	await step(20)
	check("walking resumes after casting", speed() > 5.0, speed())


func _test_casting_blocks_jump() -> void:
	await place(OPEN_GROUND)
	input.cast = true
	await step(2)
	input.jump = true
	await step(3)
	check("jump is a token while casting", motor.on_floor and player.casting.tokens.size() == 1, player.casting.tokens.size())
	input.cast = false
	await step(4)
	check("no jump after releasing cast", motor.on_floor and player.velocity.y <= 0.0, player.velocity.y)
	input.jump = false
	await step(2)
	input.jump = true
	await step(2)
	check("jumping works again", player.velocity.y > 5.0, player.velocity.y)


func _test_casting_tokens() -> void:
	await place(OPEN_GROUND)
	input.cast = true
	await step(2)
	for action: StringName in [InputActions.MOVE_UP, InputActions.MOVE_LEFT, InputActions.MOVE_DOWN]:
		await tap(action)
	var actions: Array[StringName] = []
	for token: InputRecord in player.casting.tokens:
		actions.append(token.action)
	check("tokens keep their order", actions == [InputActions.MOVE_UP, InputActions.MOVE_LEFT, InputActions.MOVE_DOWN], actions)
	check("nothing happens before release", state() == MovementState.IDLE and player.stats.gloop == 100.0, state())
	input.cast = false
	await step(2)
	check("releasing cast clears the tokens", player.casting.tokens.is_empty(), player.casting.tokens.size())


func _test_casting_keeps_slide() -> void:
	await place(OPEN_GROUND)
	player.velocity = Vector3(18.0, 0.0, 0.0)
	input.crouch = true
	await step(5)
	input.cast = true
	await step(15)
	check("casting does not end a slide", state() == MovementState.SLIDE, state())
	input.crouch = false
	await step(3)
	check("releasing crouch while casting does", state() != MovementState.SLIDE, state())


func _test_dash_directions() -> void:
	var expected: Dictionary[StringName, Vector2] = {
		InputActions.MOVE_UP: NORTH, InputActions.MOVE_DOWN: SOUTH,
		InputActions.MOVE_LEFT: WEST, InputActions.MOVE_RIGHT: EAST,
	}
	for action: StringName in expected:
		await place(OPEN_GROUND)
		await double_tap(action)
		var direction: Vector2 = motor.horizontal_velocity().normalized()
		check("%s twice dashes that way" % action, state() == MovementState.DASH and direction.dot(expected[action]) > 0.99, direction)
	await place(OPEN_GROUND)
	input.aim = EAST
	await double_tap(InputActions.MOVE_UP)
	var forward: Vector2 = motor.horizontal_velocity().normalized()
	check("dash is relative to the view", forward.dot(EAST) > 0.99, forward)
	await place(OPEN_GROUND)
	input.aim = EAST
	await double_tap(InputActions.MOVE_RIGHT)
	var right: Vector2 = motor.horizontal_velocity().normalized()
	check("sideways dash is relative to the view", right.dot(SOUTH) > 0.99, right)
	var start: Vector3 = player.position
	await step(20)
	print("    dash covers about %.1f m" % player.position.distance_to(start))


func _test_dash_cost() -> void:
	await place(OPEN_GROUND)
	await double_tap(InputActions.MOVE_UP)
	check("dash costs gloop", absf(player.stats.gloop - 80.0) < 1.0, player.stats.gloop)
	await place(OPEN_GROUND)
	player.stats.spend_gloop(90.0)
	var failures: Array[int] = [0]
	var count: Callable = func() -> void: failures[0] += 1
	player.action.failed.connect(count)
	await double_tap(InputActions.MOVE_UP)
	player.action.failed.disconnect(count)
	check("no dash without enough gloop", state() == MovementState.IDLE and player.stats.gloop > 9.0, state())
	check("failed dash is reported", failures[0] == 1, failures[0])


func _test_dash_timing() -> void:
	await place(OPEN_GROUND)
	await tap(InputActions.MOVE_UP)
	await step(18)
	await tap(InputActions.MOVE_UP)
	check("too slow a double tap does not dash", state() == MovementState.IDLE, state())
	await tap(InputActions.MOVE_UP)
	check("the next quick tap does", state() == MovementState.DASH, state())
	await place(OPEN_GROUND)
	await tap(InputActions.MOVE_UP)
	await tap(InputActions.MOVE_LEFT)
	await tap(InputActions.MOVE_UP)
	check("different keys do not dash", state() == MovementState.IDLE, state())


func _test_dash_not_while_casting() -> void:
	await place(OPEN_GROUND)
	input.cast = true
	await step(2)
	await tap(InputActions.MOVE_UP)
	await tap(InputActions.MOVE_UP)
	check("no dash while casting", state() == MovementState.IDLE and player.stats.gloop == 100.0, state())
	input.cast = false
	await step(2)
	check("no dash after casting either", state() == MovementState.IDLE, state())
	await place(OPEN_GROUND)
	await tap(InputActions.MOVE_UP)
	input.cast = true
	await step(1)
	input.cast = false
	await step(1)
	await tap(InputActions.MOVE_UP)
	check("casting breaks a double tap", state() == MovementState.IDLE, state())


func _test_dash_in_air() -> void:
	await launch(Vector3(0.0, 8.0, 0.0))
	await double_tap(InputActions.MOVE_RIGHT)
	var height: float = player.position.y
	await step(5)
	check("dash works in the air and stays level", state() == MovementState.DASH and absf(player.position.y - height) < 0.01, player.position.y - height)
	await step(12)
	check("falls after an air dash", state() == MovementState.AIRBORNE and player.velocity.y < 0.0, state())


func _test_dash_wall() -> void:
	await place(Vector3(30.0, 0.05, -23.0))
	await double_tap(InputActions.MOVE_LEFT)
	await step(8)
	check("a wall stops the dash", state() != MovementState.DASH and speed() < 1.0, [state(), speed()])
	check("the dash does not pass through walls", player.position.x > 28.5, player.position.x)


func _test_dash_momentum() -> void:
	await place(OPEN_GROUND)
	await double_tap(InputActions.MOVE_RIGHT)
	await step(2)
	await tap(InputActions.MOVE_RIGHT)
	await tap(InputActions.MOVE_RIGHT)
	await step_until(func() -> bool: return state() != MovementState.DASH, 30)
	check("chained dashes do not stack speed", speed() < 11.5, speed())
	await launch(Vector3(18.0, 8.0, 0.0))
	await double_tap(InputActions.MOVE_RIGHT)
	await step(16)
	check("a dash never costs momentum", state() == MovementState.AIRBORNE and speed() > 17.9, speed())


func _test_dash_into_slide() -> void:
	await place(OPEN_GROUND)
	input.crouch = true
	await step(3)
	await double_tap(InputActions.MOVE_RIGHT)
	await step(14)
	check("a dash with crouch held becomes a slide", state() == MovementState.SLIDE, state())


# --- Stats and zones ---

func _test_stats() -> void:
	await place(OPEN_GROUND)
	var stats: Stats = player.stats
	stats.take_damage(10.0)
	check("damage", is_equal_approx(stats.health, 90.0), stats.health)
	await step(60)
	check("health regenerates slowly", absf(stats.health - 90.0 - stats.health_regen) < 0.1, stats.health)
	stats.heal(50.0)
	check("heal is clamped", is_equal_approx(stats.health, 100.0), stats.health)
	check("spending gloop works", stats.spend_gloop(60.0) and is_equal_approx(stats.gloop, 40.0), stats.gloop)
	check("overspending fails and changes nothing", not stats.spend_gloop(50.0) and is_equal_approx(stats.gloop, 40.0), stats.gloop)
	await step(60)
	check("gloop regenerates", absf(stats.gloop - 40.0 - stats.gloop_regen) < 0.2, stats.gloop)


func _test_zones() -> void:
	await place(Vector3(-12.0, 0.05, 16.0))
	await step(60)
	check("damage pad hurts over time", player.stats.health < 92.0 and player.stats.health > 75.0, player.stats.health)
	await place(Vector3(-20.0, 0.05, 16.0))
	player.stats.spend_gloop(100.0)
	await step(60)
	check("gloop pool refills", player.stats.gloop > 25.0, player.stats.gloop)


func _test_death() -> void:
	await place(OPEN_GROUND)
	player.set_spawn(Transform3D(Basis.IDENTITY, OPEN_GROUND))
	input.move = EAST
	await step(40)
	player.stats.take_damage(1000.0)
	await step(2)
	check("health running out puts the player down", player.stats.is_dead() and player.is_downed(), player.stats.health)
	var where: Vector3 = player.position
	await step(30)
	check("down, nothing moves it", player.position.distance_to(where) < 0.5 and player.velocity.length() < 0.5, player.position.distance_to(where))
	check("for 30 s", absf(player.down_left - (30.0 - 32.0 / 60.0)) < 0.05, player.down_left)
	player.down_left = 0.2
	await step(14)
	check("then the character is gone, dead where it lies", player.is_gone and player.stats.is_dead() and player.position.distance_to(where) < 0.5, player.position)
	input.release_all()
	player.queue_respawn()
	await step(3)
	check("until it respawns as a new one at the spawn", not player.is_gone and not player.is_downed() and player.position.distance_to(OPEN_GROUND) < 0.3, player.position)
	check("with full stats", player.stats.health == 100.0 and player.stats.gloop == 100.0, player.stats.health)


func _test_kill_plane() -> void:
	await place(Vector3(0.0, 0.05, 48.5))
	player.progression.queue_level(3)
	await step(2)
	player.stats.take_damage(30.0)
	var spawn: Vector3 = player.position
	input.move = SOUTH
	var fell: bool = await step_until(func() -> bool: return player.position.y < -10.0, 200)
	check("can fall off the map", fell, player.position)
	input.release_all()
	var gone: bool = await step_until(func() -> bool: return player.is_gone, 200)
	await step(150)
	var stopped: float = player.position.y
	await step(10)
	check("falling off the map ends the character, without being down, and it soon stops falling", gone and player.down_left <= 0.0 and player.position.y == stopped, player.position)
	player.queue_respawn()
	await step(3)
	check("a respawn brings a new one to the spawn", player.position.distance_to(spawn) < 0.5 and not player.is_gone, player.position)
	check("a new one starts with full stats", player.stats.health == 100.0, player.stats.health)
	check("and at level 1", player.progression.level == 1, player.progression.level)


# --- Input ---

func _test_input_frame() -> void:
	var frame: InputFrame = InputFrame.new()
	frame.tick = 7
	frame.move = Vector2(0.6, -0.8)
	frame.set_button(InputActions.JUMP, true, true)
	var copy: InputFrame = InputFrame.from_dict(frame.to_dict())
	check("frame survives serialisation", copy.tick == 7 and copy.move.is_equal_approx(frame.move)
		and copy.is_held(InputActions.JUMP) and not copy.is_held(InputActions.CROUCH), copy.to_dict())
	var hostile: InputFrame = InputFrame.from_dict({"move": Vector2(99.0, NAN), "held": "x"})
	check("malformed frame becomes neutral", hostile.move == Vector2.ZERO and hostile.held == 0, hostile.to_dict())
	var cheater: InputFrame = InputFrame.from_dict({"move": Vector2(50.0, 0.0)})
	check("oversized move is clamped", cheater.move.length() <= 1.001, cheater.move)
	for bad_aim: Variant in [Vector2(NAN, 1.0), Vector2.ZERO, Vector2(INF, 0.0), "north", null]:
		var frame_with_bad_aim: InputFrame = InputFrame.from_dict({"aim": bad_aim})
		check("bad aim %s falls back" % [bad_aim], frame_with_bad_aim.aim == InputFrame.DEFAULT_AIM, frame_with_bad_aim.aim)
	var long_aim: InputFrame = InputFrame.from_dict({"aim": Vector2(30.0, 40.0)})
	check("aim is normalised", is_equal_approx(long_aim.aim.length(), 1.0), long_aim.aim)


func _test_input_buffer() -> void:
	var facing: Vector2 = NORTH
	check("relative: forward", InputRecord.relative_direction(NORTH, facing) == InputRecord.Direction.FORWARD, "")
	check("relative: right", InputRecord.relative_direction(EAST, facing) == InputRecord.Direction.RIGHT, "")
	check("relative: back", InputRecord.relative_direction(SOUTH, facing) == InputRecord.Direction.BACK, "")
	check("relative: left", InputRecord.relative_direction(WEST, facing) == InputRecord.Direction.LEFT, "")
	await place(OPEN_GROUND)
	input.move = EAST
	await step(3)
	input.jump = true
	await step(3)
	var actions: Array[StringName] = []
	for record: InputRecord in player.input_buffer.get_history(1.0):
		actions.append(record.action)
	check("history keeps directions and consumed presses",
		InputActions.DIRECTION in actions and InputActions.JUMP in actions, actions)


# --- Helpers ---

## Teleports the player. With [param settle], waits until it stands on the floor.
func place(where: Vector3, settle: bool = true) -> void:
	input.release_all()
	player.set_spawn(Transform3D(Basis.IDENTITY, where))
	player.queue_respawn()
	await step(2)
	if settle:
		await step_until(func() -> bool: return motor.on_floor, 60)
		await step(3)


## Puts the player in the air above open ground with the given velocity.
func launch(velocity: Vector3) -> void:
	await place(OPEN_GROUND + Vector3.UP * 4.0, false)
	player.velocity = velocity


## Presses and releases a movement key.
func tap(action: StringName) -> void:
	input.keys = [action]
	await step(3)
	input.keys = []
	await step(3)


## Presses a movement key twice. Returns right after the second press was simulated.
func double_tap(action: StringName) -> void:
	await tap(action)
	input.keys = [action]
	await step(2)
	input.keys = []


func step(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame


func step_until(condition: Callable, max_ticks: int) -> bool:
	for i: int in max_ticks:
		if condition.call():
			return true
		await step(1)
	return condition.call()


func _jump_apex(hold_ticks: int) -> float:
	var start: float = player.position.y
	var highest: float = start
	input.jump = true
	for i: int in 70:
		if i == hold_ticks:
			input.jump = false
		await step(1)
		highest = maxf(highest, player.position.y)
	return highest - start


func state() -> StringName:
	return player.movement.current


func speed() -> float:
	return motor.horizontal_velocity().length()


func check(title: String, passed: bool, actual: Variant) -> void:
	_checks += 1
	if passed:
		print("  ok    ", title)
	else:
		_failures += 1
		print("  FAIL  ", title, "   got: ", actual)
