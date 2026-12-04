class_name Round18Tests
extends RefCounted
## Round 18: sounds heard from the player, the slide loop and landings, swing trails, damage sums,
## the centred level, cards at the mouse, weapons at half base damage, consumables into the hotbar,
## oozes by size, pets, pots, and the creative menu instead of items on the ground.

const SPOT: Vector3 = Vector3(-30.0, 0.05, 46.0)
const WALL: Vector3 = Vector3(28.95, 4.5, -23.0)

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
	await _test_listener()
	await _test_slide_sound()
	await _test_landing_sound()
	_test_loops()
	await _test_swing_trail()
	await _test_damage_sum()
	await _test_interface()
	_test_weapons()
	await _test_hotbar_pickup()
	await _test_oozes()
	await _test_pets()
	await _test_pots()
	await _test_creative()
	items.clear()
	player.queue_class(&"assassin")
	await t.step(2)


# --- Sound ---

func _test_listener() -> void:
	await t.place(SPOT)
	var camera: FollowCamera = player.get_parent().get_node("FollowCamera") as FollowCamera
	var listener: SoundListener = camera.get_node("SoundListener") as SoundListener
	await t.step(3)
	t.check("the world is heard from the player", listener.is_current() and listener.global_position.distance_to(player.global_position + Vector3.UP * listener.height) < 0.3, listener.global_position)
	t.check("turned like the camera", listener.global_basis.z.dot(camera.global_basis.z) > 0.99, "")
	t.input.jump = true
	await t.step(2)
	t.input.jump = false
	var jump: AudioStreamPlayer3D = _playing(player, sounds.jump)
	t.check("a sound is never louder than its volume, however near the camera", jump != null and is_equal_approx(jump.max_db, jump.volume_db) and is_equal_approx(jump.unit_size, ChipSound.NEAR_DISTANCE), jump)
	await t.step_until(func() -> bool: return t.motor.on_floor, 90)


func _test_slide_sound() -> void:
	await t.place(TestRunner.OPEN_GROUND)
	player.velocity = Vector3(14.0, 0.0, 0.0)
	t.input.crouch = true
	t.input.move = TestRunner.EAST
	await t.step(4)
	var sliding: bool = t.state() == MovementState.SLIDE
	t.check("a slide is heard", sliding and sounds.is_sliding_heard(), t.state())
	var looping: AudioStreamPlayer3D = sounds._slide_player
	await t.step(30)
	t.check("for as long as it lasts, by the same sound", sounds._slide_player == looping and sounds.is_sliding_heard() == (t.state() == MovementState.SLIDE), t.state())
	t.input.crouch = false
	t.input.move = Vector2.ZERO
	await t.step_until(func() -> bool: return t.state() != MovementState.SLIDE, 120)
	await t.step(20)
	t.check("and fades when it ends", not is_instance_valid(sounds._slide_player), sounds._slide_player)
	await t.place(WALL, false)
	var on_wall: bool = await t.step_until(func() -> bool: return t.state() == MovementState.WALL_SLIDE, 20)
	await t.step(2)
	t.check("down a wall too, lower", on_wall and sounds.is_sliding_heard() and is_equal_approx(sounds._slide_player.pitch_scale, sounds.wall_slide_pitch), t.state())
	await t.place(SPOT)


func _test_landing_sound() -> void:
	var motor: MovementMotor = player.movement.motor
	# The last landing may still sound: it ends in real time, which headless ticks outrun.
	var until: int = Time.get_ticks_msec() + 3000
	while _playing(player, sounds.land) != null and Time.get_ticks_msec() < until:
		await t.step(1)
	motor.landed.emit(2.0)
	t.check("a soft step makes no sound", _playing(player, sounds.land) == null, "")
	await t.step(1)
	motor.landed.emit(4.0)
	var soft: AudioStreamPlayer3D = _playing(player, sounds.land)
	await t.step(1)
	motor.landed.emit(19.0)
	var hard: AudioStreamPlayer3D = _last_playing(player, sounds.land)
	t.check("a hard landing is louder and lower", soft != null and hard != null and hard != soft and hard.volume_db > soft.volume_db + 5.0 and hard.pitch_scale < soft.pitch_scale, [soft, hard])
	t.check("and thuds", _playing(player, sounds.land_heavy) != null, "")
	await t.step(30)


func _test_loops() -> void:
	var slide: AudioStreamWAV = sounds.slide.stream()
	var start: int = int(sounds.slide.attack * sounds.slide.sample_rate)
	t.check("the slide loops its hold", slide.loop_mode == AudioStreamWAV.LOOP_FORWARD and slide.loop_begin == start and slide.loop_end == slide.data.size(), [slide.loop_begin, slide.loop_end])
	var jump: int = absi(slide.data.decode_s8(slide.data.size() - 1) - slide.data.decode_s8(start - 1))
	t.check("without a jump at the seam", jump <= 16, jump)
	var ringing: ChipSound = ChipSound.new()
	ringing.wave = ChipSound.Wave.NOISE
	ringing.frequency = 2000.0
	ringing.low_pass = 9000.0
	ringing.resonance = 0.95
	var peak: int = 0
	for value: int in ringing.render():
		peak = maxi(peak, absi(value if value < 128 else value - 256))
	t.check("a ringing filter stays sound", peak >= 100 and peak <= 127, peak)


# --- Swing trail ---

func _test_swing_trail() -> void:
	items.clear()
	player.queue_class(&"tank")
	await t.place(SPOT)
	var trail: SwingTrail = player.get_node("SwingTrail") as SwingTrail
	var seen: bool = false
	t.input.attack = true
	for i: int in 30:
		await t.step(1)
		seen = seen or trail.is_shown()
	t.input.attack = false
	t.check("a sword leaves a streak", seen, "")
	await t.step(60)
	t.check("which fades", not trail.is_shown(), trail.streak.points.size())
	items.clear()
	await t.step(3)
	seen = false
	t.input.attack = true
	for i: int in 30:
		await t.step(1)
		seen = seen or trail.is_shown()
	t.input.attack = false
	t.check("a punch does not", not seen, "")
	await t.step(30)


# --- Damage numbers ---

func _test_damage_sum() -> void:
	var body: Node3D = Node3D.new()
	var stats: Stats = Stats.new()
	stats.max_health = 30.0
	body.add_child(stats)
	var numbers: DamageNumbers = DamageNumbers.new()
	body.add_child(numbers)
	player.get_parent().add_child(body)
	body.global_position = SPOT + Vector3(2.0, 0.0, 2.0)
	await t.step(2)
	var amounts: Array[float] = []
	stats.damaged.connect(func(amount: float, _type: DamageType.Kind, _critical: bool) -> void: amounts.append(amount))
	stats.take_damage(4.0)
	t.check("one hit has no sum", numbers.total_label() == null and numbers.hits == 1, numbers.hits)
	await t.step(10)
	stats.take_damage(6.0)
	t.check("a second one shows it", numbers.total_label() != null and numbers.total_label().text == "10", numbers.total)
	await t.step(50)
	stats.take_damage(5.0)
	t.check("hits less than a second apart keep adding", numbers.total_label().text == "15", numbers.total)
	await t.step(100)
	t.check("a second without one ends the sum", numbers.total_label() == null and numbers.hits == 0 and numbers.total == 0.0, numbers.total)
	stats.take_damage(100.0)
	t.check("a killing blow tells its whole damage", amounts.back() == 100.0 and stats.is_dead(), amounts)
	t.check("single numbers are small", DamageNumber.NORMAL_SIZE < DamageNumbers.TOTAL_SIZE, DamageNumber.NORMAL_SIZE)
	body.queue_free()
	await t.step(2)


# --- Interface ---

func _test_interface() -> void:
	var bar: LevelBar = player.get_parent().find_children("*", "LevelBar", true, false)[0] as LevelBar
	var span: Vector2 = bar.slot_bar.slots_span()
	t.check("the level stands in the middle of its line", absf(bar.level_middle().x - (span.x + span.y) * 0.5) < 1.0, bar.level_middle())
	t.check("the inventory says how much experience there is", InventoryPanel.xp_text(player.progression) == "XP %d / %d" % [floori(player.progression.xp), ceili(player.progression.needed())], InventoryPanel.xp_text(player.progression))
	items.clear()
	items.wear("mushroom_cap")
	var other: ItemInstance = items.give("dented_bucket")
	var screen: InventoryScreen = player.get_parent().get_node("InventoryScreen") as InventoryScreen
	var panel: InventoryPanel = screen.get_node("Panel") as InventoryPanel
	var cards: ItemCards = screen.get_node("Cards") as ItemCards
	screen.set_open(true)
	await t.step(30)
	panel._mouse = panel.slot_rect(Equipment.Slot.HAT).get_center()
	await t.step(2)
	var at_hat: Rect2 = cards.card_rect()
	var hat_slot: Rect2 = panel.slot_rect(Equipment.Slot.HAT)
	var is_left: bool = absf(at_hat.end.x - (panel.free_width() - ItemCards.GAP)) <= 1.0
	t.check("a card stands left of the inventory, level with the item's top", is_left and absf(at_hat.position.y - maxf(hat_slot.position.y, ItemCardView.TAB_HEIGHT + 2.0)) <= 1.0, [at_hat, hat_slot])
	panel._mouse = panel.origin() + InventoryPanel.BAG_POSITION + Vector2(player.inventory.bag.cell_of(other)) * InventoryPanel.CELL + Vector2.ONE * 6.0
	Input.action_press(InputActions.CAST)
	await t.step(2)
	var at_bag: Rect2 = cards.card_rect()
	var worn: Rect2 = cards.worn_rect()
	Input.action_release(InputActions.CAST)
	var screen_rect: Rect2 = Rect2(Vector2.ZERO, cards.size)
	t.check("in the same place for a bag item, the worn one beside it with Shift", is_equal_approx(at_bag.position.x, at_hat.position.x) and worn.end.x <= at_bag.position.x and worn.size.x > 0.0, [at_bag, worn])
	t.check("with their tops level", is_equal_approx(at_bag.position.y, worn.position.y), [at_bag.position.y, worn.position.y])
	t.check("both inside the screen", screen_rect.encloses(at_bag) and screen_rect.encloses(worn), "")
	t.check("the pet has a slot of its own around the character", InventoryPanel.RING_RECTS.has(Equipment.Slot.PET), "")
	screen.set_open(false)
	await t.step(30)
	items.clear()


# --- Weapons ---

func _test_weapons() -> void:
	var stab: AttackData = load("res://resources/attacks/dagger_stab.tres") as AttackData
	var arrow: ProjectileData = load("res://resources/projectiles/arrow.tres") as ProjectileData
	var sword: WeaponData = ItemTests.load_item("short_sword") as WeaponData
	t.check("weapons hit for half their base damage", absf(stab.damage - 3.8462) < 0.001 and absf(arrow.damage - 6.4655) < 0.001 and absf(sword.primary.damage - 7.9546) < 0.001, [stab.damage, arrow.damage])
	t.check("but attributes add as much as before", sword.scaling != null and absf(sword.scaling.get_value(AttributeValues.Kind.MIGHT) - 0.45) < 0.01, sword.scaling.get_value(AttributeValues.Kind.MIGHT))


# --- Items ---

func _test_hotbar_pickup() -> void:
	items.clear()
	await t.place(SPOT)
	var jelly: WorldItem = WorldItem.spawn(player.get_parent(), ItemInstance.create(ItemTests.load_item("red_jelly")), SPOT + Vector3(0.5, 0.0, 0.0))
	await t.step(2)
	t.input.interact = true
	await t.step(2)
	t.input.interact = false
	var slotted: ItemInstance = player.inventory.equipment.get_item(Equipment.Slot.CONSUMABLE_1)
	t.check("a consumable picked up goes into the hotbar", slotted != null and slotted.data.id == &"red_jelly" and player.inventory.bag.items().is_empty(), slotted)
	t.check("and is gone from the ground", not is_instance_valid(jelly) or not jelly.is_in_group(WorldItem.GROUP), "")
	for slot: Equipment.Slot in Hotbar.SLOTS:
		if player.inventory.equipment.get_item(slot) == null:
			items.wear("fizzy_jelly", slot, mini(Hotbar.SLOTS.find(slot) * 2, 13))
	var extra: WorldItem = WorldItem.spawn(player.get_parent(), ItemInstance.create(ItemTests.load_item("green_jelly")), SPOT + Vector3(0.5, 0.0, 0.0))
	var green: ItemInstance = extra.item
	await t.step(2)
	t.input.interact = true
	await t.step(2)
	t.input.interact = false
	t.check("into the bag when the hotbar is full", player.inventory.bag.find(green.uid) != null, player.inventory.find(green.uid))
	await t.step(2)
	items.clear()


func _test_oozes() -> void:
	var might: ConsumableData = ItemTests.load_item("ooze_of_might") as ConsumableData
	var tiers: Array[ItemQuality] = ItemQuality.all()
	t.check("oozes have sizes like jellies", might.name_of(tiers[0]) == "Small Ooze of Might" and might.name_of(tiers[13]) == "Pure Ooze of Might", might.name_of(tiers[0]))
	t.check("and more points when larger", ConsumableData.points_of(tiers[0]) == 1 and ConsumableData.points_of(tiers[6]) == 4 and ConsumableData.points_of(tiers[13]) == 7, ConsumableData.points_of(tiers[6]))
	var small: ItemInstance = ItemInstance.create(might, tiers[0])
	t.check("in the colour of their size", small.color() == tiers[0].color, small.color())
	player.attributes.clear_oozes()
	var most: float = player.character_class.max_attributes.get_value(AttributeValues.Kind.MIGHT)
	player.attributes.oozes.set_value(AttributeValues.Kind.MIGHT, most - 1.0)
	might.use(player, tiers[4])
	t.check("what does not fit is lost", player.attributes.oozes.get_value(AttributeValues.Kind.MIGHT) == most, player.attributes.oozes.get_value(AttributeValues.Kind.MIGHT))
	var luck: ConsumableData = ItemTests.load_item("ooze_of_luck") as ConsumableData
	var rolled: Array[ItemInstance] = [ItemInstance.create(might, tiers[0]), ItemInstance.create(luck, tiers[0]), ItemInstance.create(might, tiers[2]), ItemInstance.create(ItemTests.load_item("red_jelly"), tiers[0])]
	var merged: Array[ItemInstance] = LootTable.merge_oozes(rolled)
	t.check("oozes of one attribute drop as one", merged.size() == 3 and merged[0].data == might and ConsumableData.points_of(merged[0].quality) == 3 and merged[1].data == luck, merged.map(func(item: ItemInstance) -> String: return item.title()))
	var table: LootTable = load("res://resources/loot/ooze_drops.tres") as LootTable
	t.check("and their tier is rolled", table.entries.all(func(entry: LootEntry) -> bool: return entry.quality == null), "")
	player.attributes.clear_oozes()
	var debug: DebugControls = player.get_parent().get_node("DebugControls") as DebugControls
	debug._unhandled_input(_press(&"debug_max_oozes"))
	await t.step(2)
	var full: bool = true
	for kind: AttributeValues.Kind in AttributeValues.NAMES:
		full = full and player.attributes.oozes.get_value(kind) == player.character_class.max_attributes.get_value(kind)
	t.check("F8 eats every ooze there is room for", full and (InputMap.action_get_events(&"debug_max_oozes")[0] as InputEventKey).physical_keycode == KEY_F8, "")
	player.attributes.clear_oozes()
	player.refresh_stats()


# --- Pets ---

func _test_pets() -> void:
	var bug: ItemData = ItemTests.load_item("pill_bug")
	var moth: ItemData = ItemTests.load_item("lantern_moth")
	t.check("pets take 3 x 3 cells", bug.kind == ItemData.Kind.PET and bug.grid_size == Vector2i(3, 3) and bug.has_valid_size() and moth.has_valid_size(), bug.grid_size)
	items.clear()
	t.use_config(load("res://resources/attribute_config.tres") as AttributeConfig)
	player.queue_class(&"caster")
	await t.place(Vector3(0.0, 0.05, -7.4))
	var worn: ItemInstance = items.wear("pill_bug")
	await t.step(2)
	t.check("and wear in their own slot", player.inventory.equipment.get_item(Equipment.Slot.PET) == worn, player.inventory.equipment.slot_of(worn))
	var pet: PetEffect = _pet()
	t.check("as a buddy", pet != null and pet.count == 1, pet)
	await t.step(2)
	t.check("that attacks as often as its rate and the wearer's attack speed", is_equal_approx(pet.interval, 1.0 / (pet.attack_rate * player.stats.total_attack_speed())), [pet.interval, player.stats.total_attack_speed()])
	var visual: PetVisual = (player.get_node("EquipmentVisual") as EquipmentVisual).visual_of(pet) as PetVisual
	t.check("a third of its size at F", visual != null and is_equal_approx(visual.scale.x, 1.0 / 3.0), visual.scale if visual != null else Vector3.ZERO)
	var attributes: AttributeValues = AttributeValues.new()
	attributes.set_value(AttributeValues.Kind.VISCOSITY, 200.0)
	t.check("its special comes more often with more Viscosity", is_zero_approx(pet.special_chance(AttributeValues.new())) and absf(pet.special_chance(attributes) - 0.5) < 0.001, pet.special_chance(attributes))
	attributes.set_value(AttributeValues.Kind.MIGHT, 20.0)
	t.check("both grow with the tier and the attributes", absf(pet.damage_for(ItemQuality.all()[13], attributes) - (4.0 + 0.25 * 20.0) * 4.0) < 0.01 and pet.special_damage_for(ItemQuality.all()[0], attributes) > pet.special_damage, pet.damage_for(ItemQuality.all()[13], attributes))
	var dummy: Node3D = _dummy_near(player.global_position)
	var bitten: Array[Node3D] = []
	Stats.find_in(dummy).damaged.connect(func(_amount: float, _type: DamageType.Kind, _critical: bool) -> void: bitten.append(Stats.find_in(dummy).get_last_attacker()))
	player.stats.enter_combat()
	await t.step(150)
	t.check("it bites what is near, for its wearer", not bitten.is_empty() and bitten[0] == player, bitten.size())
	var before: int = bitten.size()
	player.stats.take_damage(10000.0)
	await t.step(5)
	var seen_while_down: bool = visual.visible
	await t.step(120)
	t.check("not while its wearer is down", player.is_downed() and bitten.size() == before and not seen_while_down, bitten.size() - before)
	player.queue_respawn()
	await t.step(5)
	items.clear()
	var void_moth: ItemInstance = items.wear("lantern_moth", InventoryCommand.ANY_SLOT, 13)
	await t.step(3)
	var moth_visual: PetVisual = (player.get_node("EquipmentVisual") as EquipmentVisual).visual_of(_pet()) as PetVisual
	t.check("as large as a new rogue at Void+", moth_visual != null and is_equal_approx(moth_visual.scale.x, 1.0) and player.inventory.equipment.get_item(Equipment.Slot.PET) == void_moth, moth_visual.scale if moth_visual != null else Vector3.ZERO)
	t.check("a pet card has a part for each attack", ItemCard.of(void_moth, player).sections.size() == 2, "")
	var saved: Dictionary = CharacterSave.dict_of(player)
	t.check("and is kept with the character", CharacterSave.from_dict(saved).worn.get(Equipment.Slot.PET) != null, "")
	items.clear()
	t.use_config(TestRunner.neutral_config())
	player.queue_class(&"assassin")
	await t.step(3)


func _pet() -> PetEffect:
	for effect: ItemEffect in player.effects.all():
		if effect is PetEffect:
			return effect as PetEffect
	return null


func _dummy_near(point: Vector3) -> Node3D:
	var best: Node3D = null
	for node: Node in player.get_tree().get_nodes_in_group(MapView.TARGET_GROUP):
		var body: Node3D = node as Node3D
		if body is TrainingDummy and (best == null or body.global_position.distance_to(point) < best.global_position.distance_to(point)):
			best = body
	return best


# --- Pots ---

func _test_pots() -> void:
	var pots: Array[Node] = t.map.get_node("Breakables").get_children()
	t.check("pots stand where the pickups were", pots.size() == 8 and pots[0] is Breakable, pots.size())
	t.check("a broken pot stays broken", (pots[0] as Breakable).respawn_time == 0.0, (pots[0] as Breakable).respawn_time)
	var dropped: int = 0
	for node: Node in pots:
		var pot: Breakable = node as Breakable
		pot.respawn_time = 0.5
		var before: int = player.get_tree().get_nodes_in_group(WorldItem.GROUP).size()
		Stats.find_in(pot).take_hit(Hit.make(20.0, DamageType.Kind.PHYSICAL, pot.global_position, player))
		if pot == pots[0]:
			t.check("a pot can be hurt", not pot.is_broken() and Stats.find_in(pot).health < Stats.find_in(pot).total_max_health(), Stats.find_in(pot).health)
		Stats.find_in(pot).take_hit(Hit.make(100.0, DamageType.Kind.PHYSICAL, pot.global_position, player))
		dropped += player.get_tree().get_nodes_in_group(WorldItem.GROUP).size() - before
	var first: Breakable = pots[0] as Breakable
	t.check("and breaks, and is no longer in the way", first.is_broken() and first.collision_layer == 0, first.collision_layer)
	t.check("what is in pots drops", dropped >= 3, dropped)
	await t.step(45)
	t.check("unless it is made to stand there again", not first.is_broken() and first.collision_layer != 0, first.collision_layer)
	for node: Node in pots:
		(node as Breakable).respawn_time = 0.0
	items.clear()


# --- Creative menu ---

func _test_creative() -> void:
	var map: Node = t.map
	var lying: int = 0
	for node: Node in player.get_tree().get_nodes_in_group(WorldItem.GROUP):
		lying += 1 if (node as WorldItem).time_left == 0.0 else 0
	t.check("nothing lies in the map from the start", not map.has_node("Pickups") and lying == 0, lying)
	var creative: CreativeMenu = map.get_node("Shell/CreativeLayer/CreativeMenu") as CreativeMenu
	var debug: DebugControls = map.get_node("Shell/DebugControls") as DebugControls
	debug._unhandled_input(_press(&"debug_creative"))
	await t.step(2)
	var camera: FollowCamera = map.get_node("Shell/FollowCamera") as FollowCamera
	t.check("F9 opens the creative menu and takes the controls", creative.is_open and creative.visible and not camera.look_enabled, "")
	t.check("with every item", creative.shown_items().size() == _item_count(), creative.shown_items().size())
	creative.choose_tab(CreativeMenu.TAB_KINDS.find(ItemData.Kind.HAT) + 1)
	var hats: Array[ItemData] = creative.shown_items()
	t.check("tabs show one kind", hats.size() >= 10 and hats.all(func(data: ItemData) -> bool: return data.kind == ItemData.Kind.HAT), hats.size())
	creative.choose_tab(CreativeMenu.TAB_KINDS.find(ItemData.Kind.PET) + 1)
	t.check("pets have one", creative.shown_items().size() == 4, creative.shown_items().size())
	creative.choose_tier(13)
	items.clear()
	creative.give(ItemTests.load_item("dagger"), false)
	creative.give(ItemTests.load_item("mushroom_cap"), true)
	await t.step(2)
	var dagger: Array[ItemInstance] = player.inventory.bag.items()
	var cap: ItemInstance = player.inventory.equipment.get_item(Equipment.Slot.HAT)
	t.check("a click gives one of that tier into the bag", dagger.size() == 1 and dagger[0].data.id == &"dagger" and dagger[0].quality.rank == 13, dagger)
	t.check("a right click puts it on", cap != null and cap.data.id == &"mushroom_cap" and cap.quality.rank == 13, cap)
	var rect: Rect2 = creative.cell_rect(0)
	t.check("its first item is under its first cell", creative.item_at(rect.get_center()) == creative.shown_items()[0], "")
	debug._unhandled_input(_press(&"debug_creative"))
	await t.step(2)
	t.check("F9 again closes it", not creative.is_open, "")
	t.check("and gives the controls back", not creative.is_open and camera.look_enabled and (InputMap.action_get_events(&"debug_creative")[0] as InputEventKey).physical_keycode == KEY_F9, "")
	items.clear()


func _item_count() -> int:
	var count: int = 0
	for file: String in ResourceLoader.list_directory("res://resources/items"):
		count += 1 if load("res://resources/items/" + file) is ItemData else 0
	return count


# --- Helpers ---

func _press(action: StringName) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


## The first sound player under [param parent] playing [param sound], or null.
func _playing(parent: Node, sound: ChipSound) -> AudioStreamPlayer3D:
	for child: Node in parent.get_children():
		var shown: AudioStreamPlayer3D = child as AudioStreamPlayer3D
		if shown != null and shown.stream == sound.stream() and not shown.is_queued_for_deletion():
			return shown
	return null


func _last_playing(parent: Node, sound: ChipSound) -> AudioStreamPlayer3D:
	var last: AudioStreamPlayer3D = null
	for child: Node in parent.get_children():
		var shown: AudioStreamPlayer3D = child as AudioStreamPlayer3D
		if shown != null and shown.stream == sound.stream():
			last = shown
	return last
