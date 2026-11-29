class_name Round12Tests
extends RefCounted
## Oozes, the Big Ooze, records, going down and reviving, the new pages, the preview, settings and
## the start and escape menus.

const SPOT: Vector3 = Vector3(-22.0, 0.05, 40.0)
const DUMMY: PackedScene = preload("res://scenes/maps/training_dummy.tscn")
const BOSS: PackedScene = preload("res://scenes/enemies/big_ooze.tscn")
const TEST_FILE: String = "user://test_settings.cfg"

var t: TestRunner
var items: ItemTests
var player: Player
var real: AttributeConfig


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player
	real = load("res://resources/attribute_config.tres") as AttributeConfig


func run() -> void:
	t.use_config(real)
	await _test_oozes()
	_test_ooze_drops()
	await _test_boss()
	await _test_records()
	await _test_down_and_revive()
	await _test_gone_for_good()
	await _test_pages()
	await _test_tooltips_name_attributes()
	await _test_preview()
	await _test_settings()
	await _test_menu_view()
	await _test_menus()
	t.use_config(TestRunner.neutral_config())
	GameSettings.use_defaults(t.get_tree())
	items.clear()
	player.queue_class(&"rogue")
	await t.place(SPOT)


# --- Oozes ---

func _test_oozes() -> void:
	player.queue_class(&"marksman")
	await t.place(SPOT)
	player.progression.queue_level(20)
	await t.step(3)
	items.clear()
	var before: float = player.attributes.total.dexterity
	var ooze: ItemInstance = items.give("ooze_of_dexterity", 0)
	ooze.count = 2
	player.inventory.apply(InventoryCommand.to_slot(ooze, Equipment.Slot.CONSUMABLE_1))
	await _use_hotbar(0)
	t.check("an ooze adds a point for good", is_equal_approx(player.attributes.total.dexterity, before + 1.0) and player.attributes.oozes.dexterity == 1.0, player.attributes.total.dexterity)
	t.check("on top of what levels give", is_equal_approx(player.attributes.own.dexterity, 50.0), player.attributes.own.dexterity)
	t.check("one of the stack is used up", ooze.count == 1 and player.inventory.equipment.get_item(Equipment.Slot.CONSUMABLE_1) == ooze, ooze.count)
	t.check("the stats follow", is_equal_approx(player.stats.total_attack_speed(), 1.0 + (before + 1.0) * real.attack_speed_per_point), player.stats.total_attack_speed())
	player.attributes.oozes.dexterity = 50.0
	player.refresh_stats()
	items.give("ooze_of_dexterity", 0)
	var left: int = ooze.count
	await _use_hotbar(0)
	t.check("at most what the class reaches at level 20", player.attributes.oozes.dexterity == 50.0 and left == 1 and ooze.count == 1, [player.attributes.oozes.dexterity, left, ooze.count])
	t.check("no more fits", not player.attributes.eat_ooze(AttributeValues.Kind.DEXTERITY) and player.attributes.oozes.dexterity == 50.0, player.attributes.oozes.dexterity)
	t.check("a maxed marksman has twice the dexterity", is_equal_approx(player.attributes.total.dexterity, 100.0), player.attributes.total.dexterity)
	var card: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("ooze_of_luck"), ItemQuality.all()[5]), player)
	t.check("its card says what it does and how many fit", card.row("Luck").value == "+3 for good" and card.row("Eaten").value == "0 / 24", card.rows.size())
	player.attributes.clear_oozes()
	player.refresh_stats()
	items.clear()


func _test_ooze_drops() -> void:
	var table: LootTable = load("res://resources/loot/ooze_drops.tres") as LootTable
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 4
	var counts: Array[int] = []
	var all_oozes: bool = true
	var kinds: Dictionary[StringName, bool] = {}
	for i: int in 60:
		var drops: Array[ItemInstance] = table.roll(random, 0.0, 0.0)
		counts.append(drops.size())
		for drop: ItemInstance in drops:
			all_oozes = all_oozes and (drop.data as ConsumableData).is_ooze and drop.quality.rank % 2 == 0
			kinds[drop.data.id] = true
	t.check("bosses drop one or two oozes, of a size like jellies", counts.min() == 1 and counts.max() == 2 and all_oozes, [counts.min(), counts.max()])
	t.check("of every attribute", kinds.size() == 6, kinds.size())


# --- Boss ---

func _test_boss() -> void:
	player.queue_class(&"knight")
	await t.place(SPOT)
	items.clear()
	var boss: Strawman = BOSS.instantiate() as Strawman
	boss.position = SPOT + Vector3(0.0, 0.1, -3.0)
	player.get_parent().add_child(boss)
	t.check("the Big Ooze is a boss with a lot of health", boss.is_in_group(Records.BOSS_GROUP) and Stats.find_in(boss).total_max_health() == 600.0, "")
	var thrown: float = 0.0
	for i: int in 180:
		await t.step(1)
		thrown = maxf(thrown, player.velocity.length())
	t.check("its hits hurt and throw", player.stats.health < player.stats.total_max_health() and thrown > 8.0, [player.stats.health, thrown])
	player.stats.reset()
	var bosses: int = player.records.bosses_killed
	var drops: int = player.get_parent().get_children().filter(func(node: Node) -> bool: return node is WorldItem).size()
	Stats.find_in(boss).take_hit(Hit.make(1000.0, DamageType.Kind.PHYSICAL, SPOT, player))
	await t.step(3)
	var dropped: int = player.get_parent().get_children().filter(func(node: Node) -> bool: return node is WorldItem).size() - drops
	t.check("killing it counts as a boss and drops oozes", player.records.bosses_killed == bosses + 1 and dropped >= 1 and dropped <= 2, [player.records.bosses_killed, dropped])
	t.check("the test map has one", t.map.get_node_or_null("BigOoze") != null, "")
	boss.queue_free()
	items.clear()
	await t.place(SPOT)


# --- Records ---

func _test_records() -> void:
	player.queue_class(&"rogue")
	await t.place(SPOT)
	items.clear()
	player.records.reset()
	var dummy: Node3D = _add(DUMMY, Vector3(0.0, 0.0, -1.2))
	await t.step(2)
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(40)
	var dealt: float = 100.0 - Stats.find_in(dummy).health
	t.check("damage dealt is counted", dealt > 0.0 and is_equal_approx(player.records.damage_dealt, dealt), [player.records.damage_dealt, dealt])
	Stats.find_in(dummy).take_hit(Hit.make(1000.0, DamageType.Kind.PHYSICAL, SPOT, player))
	t.check("a kill is a monster", player.records.monsters_killed == 1 and player.records.bosses_killed == 0, player.records.monsters_killed)
	Stats.find_in(dummy).reset()
	Stats.find_in(dummy).take_damage(1000.0)
	t.check("not when someone else kills", player.records.monsters_killed == 1, "")
	dummy.queue_free()
	await t.place(TestRunner.OPEN_GROUND)
	var walked: float = player.records.distance_walked
	t.input.move = TestRunner.EAST
	await t.step(120)
	t.input.release_all()
	t.check("metres walked", absf(player.records.distance_walked - walked - player.movement.motor.walk_speed() * 2.0) < 1.5, player.records.distance_walked - walked)
	walked = player.records.distance_walked
	await t.place(TestRunner.OPEN_GROUND + Vector3(20.0, 0.0, 0.0))
	t.check("a respawn is no walk", absf(player.records.distance_walked - walked) < 0.1, player.records.distance_walked - walked)
	await t.step(10)
	walked = player.records.distance_walked
	player.global_position -= Vector3(6.0, 0.0, 0.0)
	await t.step(3)
	t.check("nor a teleport on the ground", player.movement.motor.on_floor and absf(player.records.distance_walked - walked) < 0.1, player.records.distance_walked - walked)
	t.input.move = TestRunner.EAST
	t.input.jump = true
	await t.step_until(func() -> bool: return not player.movement.motor.on_floor, 30)
	t.input.jump = false
	walked = player.records.distance_walked
	var took_off: Vector3 = player.global_position
	await t.step_until(func() -> bool: return player.movement.motor.on_floor, 120)
	t.input.release_all()
	var flown: float = Vector2(player.global_position.x - took_off.x, player.global_position.z - took_off.z).length()
	t.check("the air does not count", flown > 1.0 and player.records.distance_walked - walked < 0.3, [flown, player.records.distance_walked - walked])


# --- Down, revive, gone ---

func _test_down_and_revive() -> void:
	player.queue_class(&"rogue")
	await t.place(SPOT)
	var ally: Player = ThirdSpecialTests.new(t)._add_ally(SPOT + Vector3(1.5, 0.0, 0.0))
	var vest: ItemInstance = ItemInstance.create(ItemTests.load_item("bark_vest"), ItemQuality.all()[0])
	ally.inventory.pick_up(vest)
	ally.inventory.apply(InventoryCommand.to_slot(vest, InventoryCommand.ANY_SLOT))
	ally.stats.reset()
	await t.step(10)
	t.check("the ally wears armor", ally.stats.armor > 0.0, ally.stats.armor)
	ally.stats.take_damage(10000.0)
	await t.step(2)
	t.check("the ally is down", ally.is_downed() and ally.stats.is_dead(), ally.down_left)
	var straw: Strawman = _add(preload("res://scenes/enemies/strawman.tscn"), Vector3(3.0, 0.1, 0.0)) as Strawman
	await t.step(2)
	t.check("enemies leave the downed alone", straw._find_target() == player, straw._find_target())
	ally.stats.take_damage(5.0)
	t.check("hits do nothing to them", ally.stats.health == 0.0 and ally.is_downed(), ally.stats.health)
	straw.queue_free()
	var team: StringName = player.stats.team
	player.stats.team = &"rivals"
	t.input.interact = true
	await t.step(190)
	t.input.interact = false
	player.stats.team = team
	await t.step(2)
	t.check("only allies get them up", ally.is_downed() and ally.revive_progress == 0.0, ally.revive_progress)
	t.input.interact = true
	await t.step(100)
	t.input.interact = false
	await t.step(3)
	t.check("letting go too early starts over", ally.is_downed() and ally.revive_progress == 0.0, ally.revive_progress)
	var at_revive: Array[float] = []
	ally.revived.connect(func() -> void: at_revive.assign([ally.stats.health, ally.stats.armor]))
	t.input.interact = true
	await t.step(190)
	t.input.interact = false
	t.check("holding 3 s gets them up", not ally.is_downed() and not ally.stats.is_dead(), ally.down_left)
	t.check("with 30% health and no armor", at_revive.size() == 2 and absf(at_revive[0] - ally.stats.total_max_health() * 0.3) < 0.5 and at_revive[1] == 0.0, at_revive)
	ally.stats.take_damage(10000.0)
	await t.step(2)
	ally.input_source = player.input_source
	var source: ScriptedInputSource = ScriptedInputSource.new()
	t.add_child(source)
	ally.input_source = source
	source.attack = true
	source.jump = true
	await t.step(10)
	t.check("the downed cannot act", ally.combat.current == null and ally.velocity.y <= 0.1, "")
	ally.queue_free()
	source.queue_free()
	await t.step(2)


func _test_gone_for_good() -> void:
	player.queue_class(&"knight")
	await t.place(SPOT)
	player.progression.queue_level(9)
	await t.step(3)
	items.give("ooze_of_might")
	player.attributes.eat_ooze(AttributeValues.Kind.MIGHT)
	player.refresh_stats()
	player.records.dealt(50.0)
	items.wear("banner")
	await _cast([InputActions.MOVE_UP, InputActions.MOVE_DOWN, InputActions.MOVE_DOWN])
	t.check("a banner stands", Build.all_of(player).size() == 1, "")
	var slots: CharacterSlots = player.get_parent().get_node("CharacterSlots") as CharacterSlots
	slots.visible = false
	player.stats.take_damage(10000.0)
	await t.step(2)
	player.down_left = 0.05
	await t.step(4)
	t.check("after the time the character is gone", player.progression.level == 1 and player.attributes.oozes.sum() == 0.0 and player.records.damage_dealt == 0.0, [player.progression.level, player.attributes.oozes.sum()])
	t.check("with all items, only the starting ones are back", player.inventory.bag.items().is_empty() and player.combat.weapon_in(CombatController.Hand.RIGHT).id == &"short_sword", "")
	t.check("builds go too", Build.all_of(player).is_empty(), "")
	var over: GameOverScreen = player.get_parent().get_node("GameOver") as GameOverScreen
	t.check("and the game is over, showing what the character was", over.visible and not slots.visible and over.remains != null and over.remains.level == 9 and over.remains.damage_dealt == 50.0 and over.lines()[0] == "Knight, Level 9", over.lines())
	over.to_main_menu()
	var start: StartMenu = player.get_parent().get_node("StartMenu") as StartMenu
	t.check("from where the main menu is one click away", not over.visible and start.visible, "")
	start.visible = false
	ClassSelect.set_controls(player, null, true)


# --- Pages ---

func _test_pages() -> void:
	var escape: EscapeMenu = player.get_parent().get_node("EscapeMenu") as EscapeMenu
	var panel: StatisticsPanel = escape._statistics
	escape.open()
	escape._open_statistics()
	await t.step(2)
	t.check("Statistics opens from the escape menu", panel.visible and not escape._view.visible, "")
	var labels: Array[String] = []
	for row: CharacterSheet.Row in RecordsPage.laid_out(player):
		labels.append(row.label.get_slice(" ", 0))
	t.check("it shows the records", labels == ["Level", "Renown", "Damage", "Monsters", "Bosses", "Distance", "Oozes"], labels)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = panel.corner() + Vector2(StatisticsPanel.STATS_X, 0.0) + StatsPage.SUBTABS[3].get_center()
	panel._gui_input(click)
	t.check("a subtab chooses the group", panel.group == 3, panel.group)
	var shown: Array[CharacterSheet.Row] = StatsPage.laid_out(player, 3)
	t.check("then only that group", shown.size() > 3 and shown.all(func(row: CharacterSheet.Row) -> bool: return row.kind < 0 and row.group == 3), shown.size())
	t.check("the longest group fits", StatsPage.height_of(player) < StatisticsPanel.PANEL_SIZE.y - 4.0, StatsPage.height_of(player))
	t.check("groups have names", CharacterSheet.GROUP_NAMES.values() == ["Vitals", "Defensive", "Movement", "Offensive"], "")
	panel.handle(_action(&"ui_cancel"))
	t.check("Escape goes back to the list", not panel.visible and escape._view.visible, "")
	escape.close()
	await t.step(2)


func _test_tooltips_name_attributes() -> void:
	player.queue_class(&"wizard")
	await t.place(SPOT)
	player.progression.queue_level(10)
	await t.step(3)
	var gloop: CharacterSheet.Tip = CharacterSheet.tip(player, _row("Gloop"))
	t.check("a stat names the attribute it comes from", gloop.part("From Viscosity") != null and gloop.part("From attributes") == null, gloop.parts.size())
	var crit: CharacterSheet.Tip = CharacterSheet.tip(player, _row("Critical chance"))
	t.check("critical chance names luck", crit.part("From Luck") != null, crit.parts.size())
	var oozes: CharacterSheet.Tip = CharacterSheet.tip(player, CharacterSheet.record_rows(player)[6])
	t.check("the oozes eaten, by attribute", oozes.part("Viscosity").value == "0 / 50", oozes.parts.size())


func _test_preview() -> void:
	var screen: InventoryScreen = player.get_parent().get_node("InventoryScreen") as InventoryScreen
	var camera: FollowCamera = player.get_parent().get_node("FollowCamera") as FollowCamera
	var source: LocalInputSource = LocalInputSource.new()
	player.get_parent().add_child(source)
	var aim: Vector2 = source._view_direction()
	var far: float = camera.global_position.distance_to(player.global_position)
	screen.set_open(true)
	await t.step(60)
	t.check("the inventory leaves the camera where it was", absf(camera.global_position.distance_to(player.global_position) - far) < 0.5, [far, camera.global_position.distance_to(player.global_position)])
	var view: CharacterView = (screen.get_node("Panel") as InventoryPanel).view
	var lens: Camera3D = view.camera()
	t.check("its view films the real character alone", view.is_shown() and lens.cull_mask == VisualLayers.CHARACTER and view.find_world_3d() == player.get_world_3d(), lens.cull_mask)
	var facing: Vector2 = player.movement.motor.facing
	t.check("from the front", (lens.global_position - player.global_position).dot(Vector3(facing.x, 0.0, facing.y)) > 0.5, lens.global_position)
	var still: Vector2 = source._view_direction()
	source.queue_free()
	t.check("the open inventory does not turn the character", still.is_equal_approx(aim), [aim, still])
	screen.set_open(false)
	await t.step(90)
	t.check("closed, the view stops rendering", not view.is_shown(), "")


# --- Settings and menus ---

func _test_settings() -> void:
	GameSettings.use_defaults(t.get_tree())
	GameSettings.music_volume = 0.25
	GameSettings.wobble = false
	GameSettings.mouse_factor = 2.0
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_G
	GameSettings.rebind(InputActions.JUMP, key)
	t.check("a key can be bound", (GameSettings.binding_of(InputActions.JUMP) as InputEventKey).physical_keycode == KEY_G, "")
	t.check("the gamepad keeps its button", InputMap.action_get_events(InputActions.JUMP).any(func(event: InputEvent) -> bool: return event is InputEventJoypadButton), "")
	GameSettings.apply(t.get_tree())
	var bus: int = AudioServer.get_bus_index("Music")
	t.check("volumes go to their bus", bus >= 0 and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(bus)), 0.25), bus)
	var style: Ps1Style = t.get_tree().get_first_node_in_group(Ps1Style.GROUP) as Ps1Style
	t.check("the picture follows", style != null and style.wobble == 0.0, "")
	GameSettings.save(TEST_FILE)
	GameSettings.use_defaults(t.get_tree())
	t.check("defaults again", (GameSettings.binding_of(InputActions.JUMP) as InputEventKey).physical_keycode == KEY_SPACE and GameSettings.music_volume == 0.8, "")
	GameSettings.load_and_apply(t.get_tree(), TEST_FILE)
	t.check("everything comes back from the file", GameSettings.music_volume == 0.25 and not GameSettings.wobble and GameSettings.mouse_factor == 2.0 and (GameSettings.binding_of(InputActions.JUMP) as InputEventKey).physical_keycode == KEY_G, "")
	GameSettings.reset_bindings()
	t.check("keys can be reset", (GameSettings.binding_of(InputActions.JUMP) as InputEventKey).physical_keycode == KEY_SPACE, "")
	GameSettings.use_defaults(t.get_tree())
	DirAccess.remove_absolute(TEST_FILE)
	await t.step(1)


func _test_menu_view() -> void:
	var panel: SettingsPanel = SettingsPanel.new()
	panel.path = TEST_FILE
	panel.size = Vector2(640.0, 360.0)
	t.add_child(panel)
	await t.step(1)
	var view: MenuView = panel.view()
	t.check("the controls list every key and fits by scrolling", view.entries.filter(func(entry: MenuView.Entry) -> bool: return entry.kind == MenuView.Kind.KEY).size() == GameSettings.REBINDABLE.size() and view.content_height() > view.size.y, "")
	view.handle(_action(&"ui_right"))
	t.check("a slider moves with the keys", GameSettings.mouse_factor > 1.0, GameSettings.mouse_factor)
	for i: int in 17:
		view.handle(_action(&"ui_down"))
	t.check("the list scrolls to the chosen line", view.scroll > 0.0 and view.selected == 17 and (view.selected + 1) * MenuView.ROW - view.scroll <= view.size.y, [view.scroll, view.selected])
	var chosen: StringName = view.entries[view.selected].input_action
	view.handle(_action(&"ui_accept"))
	t.check("a key line waits for a key", view.waiting != null, "")
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_K
	key.pressed = true
	view.handle(key)
	t.check("and takes it", view.waiting == null and (GameSettings.binding_of(chosen) as InputEventKey).physical_keycode == KEY_K, chosen)
	panel.show_tab(SettingsPanel.Tab.GRAPHICS)
	var wobble: bool = GameSettings.wobble
	panel.view().selected = 4
	panel.view().handle(_action(&"ui_accept"))
	t.check("switches switch", GameSettings.wobble != wobble, "")
	panel.show_tab(SettingsPanel.Tab.AUDIO)
	t.check("audio has three sliders", panel.view().entries.filter(func(entry: MenuView.Entry) -> bool: return entry.kind == MenuView.Kind.SLIDER).size() == 3, "")
	var closed: Array[bool] = [false]
	panel.closed.connect(func() -> void: closed[0] = true)
	panel.handle(_action(&"ui_cancel"))
	t.check("Escape leaves the settings", closed[0], "")
	panel.queue_free()
	GameSettings.use_defaults(t.get_tree())
	DirAccess.remove_absolute(TEST_FILE)
	await t.step(1)


func _test_menus() -> void:
	var start: StartMenu = player.get_parent().get_node("StartMenu") as StartMenu
	var escape: EscapeMenu = player.get_parent().get_node("EscapeMenu") as EscapeMenu
	var slots: CharacterSlots = player.get_parent().get_node("CharacterSlots") as CharacterSlots
	start.open()
	escape._unhandled_input(_action(&"menu"))
	t.check("no escape menu over the title screen", not escape.visible, "")
	start.play()
	t.check("play leads to the character slots", not start.visible and slots.visible, "")
	escape._unhandled_input(_action(&"menu"))
	t.check("no escape menu over the slots", not escape.visible, "")
	slots.visible = false
	ClassSelect.set_controls(player, null, true)
	escape._unhandled_input(_action(&"menu"))
	t.check("Escape opens the escape menu", escape.visible, "")
	escape._unhandled_input(_action(&"menu"))
	t.check("and closes it", not escape.visible, "")
	escape.open()
	escape._to_main_menu()
	t.check("main menu goes to the title screen", start.visible and not escape.visible, "")
	start.play()
	slots.visible = false
	ClassSelect.set_controls(player, null, true)
	var screen: InventoryScreen = player.get_parent().get_node("InventoryScreen") as InventoryScreen
	screen.set_open(true)
	escape._unhandled_input(_action(&"menu"))
	t.check("an open inventory takes Escape itself", not escape.visible, "")
	screen.set_open(false)
	await t.step(30)


# --- Helpers ---

## Presses a hotbar key, 0 for the first.
func _use_hotbar(slot: int) -> void:
	player.hotbar.reset()
	t.input.use = [slot]
	await t.step(2)
	t.input.use = []
	await t.step(3)


func _add(scene: PackedScene, offset: Vector3) -> Node3D:
	var made: Node3D = scene.instantiate() as Node3D
	made.position = SPOT + offset
	player.get_parent().add_child(made)
	made.reset_physics_interpolation()
	return made


func _row(label: String) -> CharacterSheet.Row:
	for row: CharacterSheet.Row in CharacterSheet.rows(player):
		if row.label == label:
			return row
	return null


func _action(action: StringName) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _cast(command: Array[StringName]) -> void:
	t.input.cast = true
	await t.step(2)
	for key: StringName in command:
		await t.tap(key)
	t.input.cast = false
	await t.step(2)
