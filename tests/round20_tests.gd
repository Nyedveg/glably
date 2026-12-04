class_name Round20Tests
extends RefCounted
## Round 20: prompts on the screen, the zoom keys, the full look of saved characters, renown on cards,
## the charge hum and launch, the slam heard when it strikes, impacts, stepping up, wall jumps that cost
## more, rising air jumps, streaks that face the camera, giving up, the game over screen and the
## graveyard.

const SPOT: Vector3 = Vector3(-30.0, 0.05, 46.0)
## Free ground for steps, away from the rest.
const STEPS: Vector3 = Vector3(16.0, 0.0, 34.0)

var t: TestRunner
var items: ItemTests
var player: Player
var sounds: PlayerSounds


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player
	sounds = player.get_node("Sounds") as PlayerSounds


func run() -> void:
	_test_zoom_keys()
	_test_full_look()
	_test_standing()
	await _test_charge_sounds()
	await _test_slam_sound()
	await _test_impact()
	await _test_steps()
	await _test_wall_jump_price()
	await _test_air_pitch()
	_test_facing_streak()
	await _test_give_up()
	_test_graveyard()
	items.clear()
	player.queue_class(&"assassin")
	await t.place(SPOT)


func _test_zoom_keys() -> void:
	var zoom_in: Array[int] = []
	var zoom_out: Array[int] = []
	for event: InputEvent in InputMap.action_get_events(&"map_zoom_in"):
		zoom_in.append((event as InputEventKey).keycode)
	for event: InputEvent in InputMap.action_get_events(&"map_zoom_out"):
		zoom_out.append((event as InputEventKey).keycode)
	t.check("the map zooms with + and - wherever they are, and on the number pad", KEY_PLUS in zoom_in and KEY_KP_ADD in zoom_in and KEY_MINUS in zoom_out and KEY_KP_SUBTRACT in zoom_out, [zoom_in, zoom_out])


# --- Saved characters ---

func _test_full_look() -> void:
	var knight: CharacterClass = ClassRegistry.find(&"tank")
	ItemTests.use_test_set(true)
	var worn: Dictionary[Equipment.Slot, ItemInstance] = {
		Equipment.Slot.HAT: ItemInstance.create(ItemTests.load_item("test_hood")),
		Equipment.Slot.ARMOR: ItemInstance.create(ItemTests.load_item("test_coat")),
		Equipment.Slot.HANDS: ItemInstance.create(ItemTests.load_item("test_glove")),
		Equipment.Slot.ACCESSORY_2: ItemInstance.create(ItemTests.load_item("test_drop")),
		Equipment.Slot.WEAPON_RIGHT: ItemInstance.create(ItemTests.load_item("short_sword")),
	}
	var model: Node3D = ClassPreview.build_model(knight, worn, 1.5)
	var body_mesh: MeshInstance3D = model.get_child(0).get_node("Body") as MeshInstance3D
	var hat: Node3D = null
	var accessory: Node3D = null
	var hands: Array[Node3D] = []
	for child: Node in model.get_children():
		var part: Node3D = child as Node3D
		if part.position.is_equal_approx(Vector3.UP * knight.hat_height):
			hat = part
		elif part.position.is_equal_approx(knight.accessory_points[1]):
			accessory = part
		elif absf(absf(part.position.x) - 0.75) < 0.01:
			hands.append(part)
	t.check("a saved character stands in its full look: hat on top, accessory in the body", hat != null and accessory != null and is_equal_approx(accessory.basis.get_scale().x, knight.accessory_scale), [hat, accessory])
	var gloved: bool = hands.size() == 2 and hands.all(func(hand: Node3D) -> bool: return not hand.get_child(0) is MeshInstance3D or (hand.get_child(0) as MeshInstance3D).mesh != body_mesh.mesh)
	t.check("its gloves on both hands, the sword in the right", gloved and hands.any(func(hand: Node3D) -> bool: return hand.position.x < 0.0 and hand.get_child_count() == 2), hands.size())
	var gold: ShaderMaterial = body_mesh.material_override as ShaderMaterial
	t.check("a complete set changes the body, as in the game", gold != null and gold.shader == (ItemSetRegistry.find_for(&"test_hood").appearance.body_material as ShaderMaterial).shader and model.scale.is_equal_approx(Vector3.ONE * 1.5), body_mesh.material_override)
	model.free()
	ItemTests.use_test_set(false)
	var bare: Node3D = ClassPreview.build_model(knight, {})
	var balls: int = 0
	for child: Node in bare.get_children().slice(1):
		if child.get_child_count() > 0 and child.get_child(0) is MeshInstance3D and (child.get_child(0) as MeshInstance3D).mesh == (bare.get_child(0).get_node("Body") as MeshInstance3D).mesh:
			balls += 1
	t.check("without gloves its hands are slime, even when empty", balls == 2, balls)
	bare.free()


func _test_standing() -> void:
	var save: CharacterSave = CharacterSave.new()
	save.level = 20
	save.renown = 3
	t.check("past the highest level a card tells the renown alone", save.standing() == "Renown 3", save.standing())
	save.renown = 0
	save.level = 7
	t.check("before, the level", save.standing() == "Level 7", save.standing())


# --- Sounds ---

func _test_charge_sounds() -> void:
	var real: AttributeConfig = load("res://resources/attribute_config.tres") as AttributeConfig
	t.use_config(real)
	player.queue_class(&"tank")
	await t.place(SPOT)
	player.progression.queue_level(20)
	await t.step(2)
	player.attributes.oozes.might = 20.0
	player.refresh_stats()
	var save: CharacterSave = CharacterSave.from_dict(CharacterSave.dict_of(player))
	t.check("a statue is as large as the character in the game", absf(ClassPreview.size_of(save) - player.stats.total_size()) < 0.001 and player.stats.total_size() > 1.3, [ClassPreview.size_of(save), player.stats.total_size()])
	t.use_config(TestRunner.neutral_config())
	player.queue_class(&"tank")
	await t.place(SPOT)
	t.input.crouch = true
	await t.step(20)
	var low: float = sounds._charge_player.pitch_scale if sounds.is_charge_heard() else 0.0
	await t.step(50)
	var high: float = sounds._charge_player.pitch_scale if sounds.is_charge_heard() else 0.0
	t.check("charging a jump hums, rising with the charge", low > sounds.charge_low_pitch and high > low and is_equal_approx(high, sounds.charge_high_pitch), [low, high])
	t.input.jump = true
	await t.step(2)
	t.input.release_all()
	t.check("the charged jump launches with its own sound, not the jump", _playing(player, sounds.charged_jump) != null and _playing(player, sounds.jump) == null, "")
	await t.step(2)
	t.check("and the hum stops", not sounds.is_charge_heard(), "")
	await t.place(SPOT)
	t.input.crouch = true
	await t.step(20)
	t.input.crouch = false
	await t.step(2)
	t.check("standing up stops it too", not sounds.is_charge_heard(), "")


func _test_slam_sound() -> void:
	items.clear()
	player.queue_class(&"tank")
	await t.place(SPOT)
	items.clear()
	items.wear("maul")
	var slam: AttackData = load("res://resources/attacks/maul_slam.tres") as AttackData
	var struck: Array[AttackData] = []
	var listen: Callable = func(_hand: CombatController.Hand, attack: AttackData) -> void: struck.append(attack)
	player.combat.attack_struck.connect(listen)
	t.input.attack_alt = true
	await t.step(3)
	t.input.attack_alt = false
	var early: bool = player.combat.current == slam and _playing(player, slam.sound) == null
	await t.step_until(func() -> bool: return not struck.is_empty(), 90)
	await t.step(1)
	player.combat.attack_struck.disconnect(listen)
	t.check("the slam is heard when it strikes, not as it winds up", slam.sound_on_strike and early and struck == [slam] and _playing(player, slam.sound) != null, struck)
	await t.step(60)


func _test_impact() -> void:
	await t.place(SPOT)
	var shell: Node = player.get_parent()
	var before: int = _impacts(shell).size()
	var source: Vector3 = player.global_position + Vector3(2.0, 0.6, 0.0)
	player.stats.take_hit(Hit.make(5.0, DamageType.Kind.FIRE, source, null, true))
	var made: Array[Impact] = _impacts(shell)
	var impact: Impact = null
	if made.size() > before:
		impact = made.back()
	t.check("a hit bursts where it lands, in the colour of its damage", impact != null and impact.emitting and (impact.mesh.surface_get_material(0) as ShaderMaterial).get_shader_parameter(&"dust_color") == DamageType.COLORS[DamageType.Kind.FIRE], made.size() - before)
	t.check("towards where it came from, more for a critical hit", impact != null and impact.direction.dot((source - impact.global_position).normalized()) > 0.99 and impact.amount == Impact.CRITICAL_MOTES and impact.global_position.distance_to(HitQuery.center_of(player)) <= Impact.DEPTH + 0.01, made.size())
	t.check("with a knock", _playing(shell, Impact.sound()) != null, "")
	player.stats.take_damage(5.0)
	t.check("damage from nowhere bursts nowhere", _impacts(shell).size() == made.size(), _impacts(shell).size())
	player.stats.reset()


# --- Movement ---

func _test_steps() -> void:
	player.queue_class(&"assassin")
	var low: BlockoutBox = _box(STEPS + Vector3(0.0, 0.0, -2.5), Vector3(4.0, 0.3, 3.0))
	var high: BlockoutBox = _box(STEPS + Vector3(6.0, 0.0, -2.5), Vector3(4.0, 0.6, 3.0))
	await t.place(STEPS + Vector3(0.0, 0.05, 0.0))
	var speed: float = INF
	t.input.move = Vector2(0.0, -1.0)
	await t.step(15)
	for i: int in 30:
		await t.step(1)
		speed = minf(speed, t.speed())
		if player.global_position.z < STEPS.z - 2.5:
			break
	t.input.move = Vector2.ZERO
	var on_top: float = player.global_position.y - STEPS.y
	t.check("a low step is walked up without a jump", absf(on_top - 0.3) < 0.05 and player.global_position.z < STEPS.z - 2.5 and player.movement.motor.on_floor and t.state() != MovementState.AIRBORNE, [on_top, player.global_position.z, t.state()])
	t.check("without losing speed", speed > player.movement.motor.walk_speed() * 0.9, speed)
	await t.place(STEPS + Vector3(6.0, 0.05, 0.0))
	t.input.move = Vector2(0.0, -1.0)
	await t.step(45)
	t.input.move = Vector2.ZERO
	t.check("one too high to step up stops the body, to be vaulted", player.global_position.y - STEPS.y < 0.1 and player.global_position.z > STEPS.z - 1.2, player.global_position)
	low.queue_free()
	high.queue_free()
	await t.step(2)


func _test_wall_jump_price() -> void:
	var motor: MovementMotor = player.movement.motor
	await t.place(Vector3(28.95, 4.0, -23.0), false)
	await t.step_until(func() -> bool: return t.state() == MovementState.WALL_SLIDE, 20)
	var once: float = motor.wall_jump_cost()
	motor.wall_jumps = 1
	var gloop: float = player.stats.gloop
	t.input.jump = true
	await t.step(2)
	t.input.jump = false
	var cost: float = motor.config.wall_jump_cost * motor.wall_jump_price
	t.check("the second wall jump in the air costs twice, the third three times", is_equal_approx(once, cost) and absf(gloop - player.stats.gloop - cost * 2.0) < 0.3 and motor.wall_jumps == 2 and is_equal_approx(motor.wall_jump_cost(), cost * 3.0), [gloop - player.stats.gloop, motor.wall_jumps])
	await t.step_until(func() -> bool: return motor.on_floor, 120)
	t.check("the floor makes them cheap again", motor.wall_jumps == 0 and is_equal_approx(motor.wall_jump_cost(), cost), motor.wall_jumps)
	player.stats.reset()


func _test_air_pitch() -> void:
	player.queue_class(&"caster")
	await t.place(TestRunner.OPEN_GROUND)
	t.check("on the ground the next jump in the air sounds as before", is_equal_approx(sounds.air_pitch(), sounds.air_jump_pitch), sounds.air_pitch())
	t.input.jump = true
	await t.step(12)
	t.input.jump = false
	await t.step(3)
	t.input.jump = true
	await t.step(2)
	t.input.jump = false
	t.check("each jump in the air sounds higher than the last", is_equal_approx(sounds.air_pitch(), sounds.air_jump_pitch * sounds.air_jump_step), sounds.air_pitch())
	sounds._air_jumps = 20
	t.check("without end", sounds.air_pitch() > sounds.air_jump_pitch * 9.0, sounds.air_pitch())
	await t.step_until(func() -> bool: return player.movement.motor.on_floor, 120)
	await t.step(2)
	t.check("landing starts it anew", is_equal_approx(sounds.air_pitch(), sounds.air_jump_pitch), sounds.air_pitch())


func _test_facing_streak() -> void:
	var camera: Camera3D = t.get_viewport().get_camera_3d()
	var streak: Streak = Streak.new()
	player.get_parent().add_child(streak)
	var start: Vector3 = camera.global_position - camera.global_basis.z * 6.0
	streak.add_facing(start, 0.5)
	streak.add_facing(start + camera.global_basis.x * 1.0, 0.5)
	var edges: PackedVector3Array = streak.edges_of(0)
	var across: Vector3 = edges[1] - edges[0]
	t.check("a streak that faces the camera is as wide as asked, across the line of sight", is_equal_approx(across.length(), 1.0) and absf(across.normalized().dot((camera.global_position - start).normalized())) < 0.01, across)
	var away: Streak = Streak.new()
	player.get_parent().add_child(away)
	away.add_facing(start, 0.5)
	away.add_facing(start - camera.global_basis.z * 2.0, 0.5)
	var along: PackedVector3Array = away.edges_of(0)
	t.check("going straight away from the camera it is not seen edge-on", absf((along[1] - along[0]).normalized().dot(camera.global_basis.x)) > 0.99, along[1] - along[0])
	streak.free()
	away.free()


# --- Down and gone ---

func _test_give_up() -> void:
	items.clear()
	player.queue_class(&"tank")
	await t.place(SPOT)
	player.progression.queue_level(6)
	await t.step(2)
	var slots: CharacterSlots = player.get_parent().get_node("CharacterSlots") as CharacterSlots
	var over: GameOverScreen = player.get_parent().get_node("GameOver") as GameOverScreen
	TestRunner.clear_saves()
	slots.active = 0
	slots.save_current()
	var prompts: WorldPrompts = player.get_parent().get_node("WorldPrompts") as WorldPrompts
	var near: WorldItem = WorldItem.spawn(player.get_parent(), ItemInstance.create(ItemTests.load_item("leaf_pin")), player.global_position + Vector3(0.6, 0.0, 0.0))
	await t.step(3)
	var offered: bool = prompts.item_panel.active
	player.stats.take_damage(100000.0)
	t.input.interact = true
	await t.step(2)
	t.check("no prompts while down", offered and not prompts.item_panel.active, offered)
	near.remove_from_group(WorldItem.GROUP)
	near.queue_free()
	var left: float = player.down_left
	await t.step(30)
	t.check("holding interact from before going down does not give up", player.is_downed() and not player.is_giving_up and absf(left - player.down_left - 0.5) < 0.05, left - player.down_left)
	t.input.interact = false
	await t.step(2)
	t.input.interact = true
	await t.step(2)
	left = player.down_left
	await t.step(30)
	t.check("held again it gives up: the time runs out five times as fast", player.is_giving_up and absf(left - player.down_left - 0.5 * player.give_up_speed) < 0.1, left - player.down_left)
	await t.step_until(func() -> bool: return not player.is_downed(), 400)
	t.input.release_all()
	await t.step(2)
	t.check("then the game is over", over.visible and over.remains != null and over.remains.level == 6 and slots.active == -1, over.lines())
	var dead: Array = SaveSlots.graveyard(TestRunner.SAVE_FILE)
	t.check("and the character lies in the graveyard", dead.size() == 1 and (dead[0] as Dictionary).get("class") == "tank" and SaveSlots.read(TestRunner.SAVE_FILE)[0] == null, dead.size())
	var escape: EscapeMenu = player.get_parent().get_node("EscapeMenu") as EscapeMenu
	escape.open()
	t.check("no escape menu over it", not escape.visible, "")
	over.visible = false
	ClassSelect.set_controls(player, null, true)
	TestRunner.clear_saves()


func _test_graveyard() -> void:
	TestRunner.clear_saves()
	var path: String = TestRunner.SAVE_FILE
	SaveSlots.write(path, 1, {"class": "assassin", "level": 3})
	for i: int in SaveSlots.GRAVES + 2:
		SaveSlots.bury(path, {"class": "tank", "level": i + 1})
	var dead: Array = SaveSlots.graveyard(path)
	t.check("the graveyard keeps the last ten, newest first", dead.size() == SaveSlots.GRAVES and (dead[0] as Dictionary).get("level") == SaveSlots.GRAVES + 2 and (dead.back() as Dictionary).get("level") == 3, dead.size())
	SaveSlots.write(path, 2, {"class": "caster"})
	t.check("slots and graveyard keep each other", SaveSlots.graveyard(path).size() == SaveSlots.GRAVES and SaveSlots.read(path)[1] != null and SaveSlots.read(path)[2] != null, "")
	SaveSlots.bury(path, {"class": "tank", "level": 20, "renown": 4})
	var start: StartMenu = player.get_parent().get_node("StartMenu") as StartMenu
	start.open()
	start.open_graveyard()
	var lines: Array[String] = []
	for entry: MenuView.Entry in start._view.entries:
		lines.append(entry.label)
	t.check("the main menu shows it, with level or renown", lines[0] == "Tank, Renown 4" and lines[1] == "Tank, Level 12" and lines.back() == "Back" and lines.size() == SaveSlots.GRAVES + 1, lines)
	start._unhandled_input(_cancel())
	t.check("Escape goes back to the title", not start._in_graveyard and start._view.entries[2].label == "Graveyard", "")
	start.visible = false
	ClassSelect.set_controls(player, null, true)
	TestRunner.clear_saves()


# --- Helpers ---

func _box(where: Vector3, size: Vector3) -> BlockoutBox:
	var box: BlockoutBox = BlockoutBox.new()
	box.size = size
	player.get_parent().add_child(box)
	box.global_position = where
	return box


func _impacts(parent: Node) -> Array[Impact]:
	var found: Array[Impact] = []
	for child: Node in parent.get_children():
		if child is Impact and not child.is_queued_for_deletion():
			found.append(child as Impact)
	return found


## The first sound player under [param parent] playing [param sound], or null.
func _playing(parent: Node, sound: ChipSound) -> AudioStreamPlayer3D:
	for child: Node in parent.get_children():
		var shown: AudioStreamPlayer3D = child as AudioStreamPlayer3D
		if shown != null and shown.stream == sound.stream() and not shown.is_queued_for_deletion():
			return shown
	return null


func _cancel() -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = &"ui_cancel"
	event.pressed = true
	return event
