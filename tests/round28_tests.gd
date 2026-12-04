class_name Round28Tests
extends RefCounted
## Round 28: Glably's Estate as a moored floating rock at night. Its rooms, the only portal, the
## Blacksmith in the catacombs, the fountain (no ring, rising water, heal motes), the testing grounds'
## angles hidden in the architecture and no turret or labels, the chimney and the rune stones within
## reach of each other, the chatty slimes, floor where players stand, healing, and the catch that drops
## a faller back into the fountain. Stage 2: the airships (ghost ships until round 30), Gobshas aboard, the vault's chests behind
## bars, the turning crystal.

const ESTATE: String = "res://scenes/maps/estate.tscn"
const ROOMS: String = "res://scenes/maps/estate/"

var t: TestRunner


func _init(runner: TestRunner) -> void:
	t = runner


func run() -> void:
	_test_layout()
	_test_movement()
	await _test_in_the_estate()


func _test_layout() -> void:
	var estate: Node = (load(ESTATE) as PackedScene).instantiate()
	var rooms: Node = estate.get_node("Castle/Rooms")
	var filled: Array[String] = []
	for slot: Node in rooms.get_children():
		if slot.scene_file_path.begins_with(ROOMS):
			filled.append(slot.name)
	t.check("the castle's rooms are scenes in their slots", filled.size() == 7 and estate.get_node("Castle/GreatHall").scene_file_path.begins_with(ROOMS), filled)
	var doors: Array[String] = []
	for node: Node in estate.find_children("*", "TeleportDoor", true, false):
		doors.append((node as TeleportDoor).destination)
	t.check("the open portals lead to the graveyard and (round 34) the beach, from the Gate Hall", doors.filter(func(path: String) -> bool: return not path.is_empty())
		== ["res://scenes/maps/graveyard.tscn", "res://scenes/maps/beach.tscn"] and rooms.get_node_or_null("GateHall/GraveyardDoor") is TeleportDoor
		and rooms.get_node_or_null("GateHall/BeachDoor") is TeleportDoor, doors)
	var wilderness: TeleportDoor = estate.get_node_or_null("Harbour/BigBalloon/WildernessDoor") as TeleportDoor
	t.check("the big airship carries the way to the Wilderness, not open yet, on a wooden deck under an envelope that bobs", wilderness != null and wilderness.destination.is_empty()
		and wilderness.sign_text.begins_with("The Wilderness") and (estate.get_node("Harbour/BigBalloon/Deck") as BlockoutBox).material.resource_path.ends_with("wood.tres")
		and estate.get_node("Harbour/BigBalloon/Envelope") is Hover, "")
	t.check("no sea plane under the rock: the sky paints the sea", estate.get_node_or_null("Rock/Sea") == null, "")
	var gobshas: Node3D = estate.get_node("Harbour/Gobshas") as Node3D
	var deck: BlockoutBox = estate.get_node("Harbour/SmallBalloon/Deck") as BlockoutBox
	var aboard: bool = absf(gobshas.position.x - deck.position.x) < deck.size.x * 0.5 and absf(gobshas.position.z - deck.position.z) < deck.size.z * 0.5
	var wares: int = estate.get_node("Harbour/SmallBalloon").get_children().filter(func(node: Node) -> bool: return node.name.begins_with("Ware")).size()
	t.check("Gobshas sells from the small airship, its deck piled with gear, his rag gone", gobshas is Merchant and aboard and wares >= 10
		and not (gobshas.get_node("Wares") as Node3D).visible, [aboard, wares])
	var chests: int = rooms.get_node("Forge/Chests").get_child_count()
	var bars: int = rooms.get_node("Forge/VaultGate").get_children().filter(func(node: Node) -> bool: return node is BlockoutBox).size()
	t.check("the vault's chests stand behind a gate of bars (open since round 34)", chests >= 6 and bars >= 8 and rooms.get_node("Forge/Chests/Chest1").scene_file_path.ends_with("vault_chest.tscn"), [chests, bars])
	t.check("the crystal at the Spire's top turns and bobs", rooms.get_node("Crystal/Crystal") is Hover, "")
	var smith: Node3D = rooms.get_node_or_null("Forge/Blacksmith") as Node3D
	var forge: Node3D = rooms.get_node("Forge") as Node3D
	t.check("the Blacksmith works in the catacombs under the keep, and has no eyes", smith != null and forge.position.y < 10.0 and smith.get_node_or_null("Model/EyeLeft") == null
		and smith.get_node_or_null("Model/PupilRight") == null, "")
	t.check("no practice turret any more", estate.find_children("*", "PracticeTurret", true, false).is_empty(), "")
	var labels: Array[String] = []
	for node: Node in estate.get_node("Courtyard").find_children("*", "Label3D", true, false):
		if node.name != "Name":
			labels.append(String(node.get_path()))
	t.check("no floating labels in the courtyard, only the slimes' names", labels.is_empty(), labels)
	var portal: Node = estate.get_node("Plaza/Fountain/Portal")
	var fountain: Node3D = estate.get_node("Plaza/Fountain") as Node3D
	t.check("the fountain's portal has no ring; water rises into it and motes show the healing", portal.get_node_or_null("Ring") == null
		and fountain.get_node_or_null("RisingWater") is CPUParticles3D and fountain.get_node_or_null("HealMotes") is CPUParticles3D
		and (fountain.get_node("Healing") as StatZone).health_per_second > 0.0 and (estate.get_node("Arrival") as Node3D).position.distance_to(fountain.position) < 10.0, "")
	var bounds: Rect2 = estate.get_node("Shell").get("map_bounds")
	t.check("the map takes in the castle's back and the piers' ends, half as much as before", bounds.has_point(Vector2(0.0, -44.0)) and bounds.has_point(Vector2(-18.0, 63.0)) and bounds.size.y < 150.0, bounds)
	estate.free()


func _test_movement() -> void:
	var estate: Node = (load(ESTATE) as PackedScene).instantiate()
	var angles: Array[float] = []
	for node: Node in estate.find_children("*", "BlockoutRamp", true, false):
		angles.append(snappedf((node as BlockoutRamp).angle, 0.1))
	t.check("the testing grounds' slopes hide in the estate (15° causeway, 25° toppled tower, 35° grand stair), none steeper than 45°",
		15.0 in angles and 25.0 in angles and 35.0 in angles and angles.all(func(angle: float) -> bool: return angle <= 45.0), angles)
	var chute: Node3D = estate.get_node("Castle/Gutter/Chute") as Node3D
	t.check("the gutter is the 20° long slide", absf(rad_to_deg(chute.basis.get_euler().x) - 20.0) < 0.5, rad_to_deg(chute.basis.get_euler().x))
	var shaft: BlockoutBox = estate.get_node("Castle/Spire/Shaft") as BlockoutBox
	var wall: BlockoutBox = estate.get_node("Castle/Keep/WestA") as BlockoutBox
	var ledge: BlockoutBox = estate.get_node("Castle/Spire/Ledge") as BlockoutBox
	var gap: float = (wall.position.x - wall.size.x * 0.5) - (shaft.position.x + shaft.size.x * 0.5)
	t.check("the chimney between the keep and the Spire is 3.2 m wide, its ledge 8.5 m up", is_equal_approx(gap, 3.2) and is_equal_approx(ledge.size.y, 8.5), gap)
	for route: Array in [["Courtyard/RuneStones", 3.0, "the Stylist's balcony"], ["Castle/Spire", 27.5, "the crystal at the Spire's top"]]:
		var stones: Array[BlockoutBox] = []
		for node: Node in estate.get_node(route[0]).get_children():
			if node is BlockoutBox and node.name.begins_with("Stone"):
				stones.append(node as BlockoutBox)
		var last_top: float = route[1]
		var last: Vector3 = Vector3.INF
		var far: Array[String] = []
		for stone: BlockoutBox in stones:
			var top: float = stone.position.y + stone.size.y
			var rise: float = top - last_top
			var step: float = Vector2(stone.position.x - last.x, stone.position.z - last.z).length() if last != Vector3.INF else 0.0
			if rise > 1.6 or step > 4.5:
				far.append("%s: up %.1f, across %.1f" % [stone.name, rise, step])
			last_top = top
			last = stone.position
		t.check("each rune stone to %s is within a jump of the one before" % route[2], stones.size() >= 10 and far.is_empty(), far)
		if route[0] == "Castle/Spire":
			var crystal: Node3D = estate.get_node("Castle/Rooms/Crystal") as Node3D
			t.check("the last stone ends just below the crystal's floor at the Spire's top", absf(crystal.position.y - last_top) < 0.6, [last_top, crystal.position.y])
	estate.free()


## Puts [param who] at [param where] and lets it settle.
func _stand(who: Player, where: Vector3) -> bool:
	who.set_spawn(Transform3D(Basis.IDENTITY, where))
	who.queue_respawn()
	await t.step(30)
	return who.movement.motor.on_floor and who.global_position.distance_to(where) < 1.0


func _test_in_the_estate() -> void:
	var runner: Node = t.map.get_parent()
	runner.remove_child(t.map)
	var estate: Node = (load(ESTATE) as PackedScene).instantiate()
	(estate.get_node("Shell/StartMenu") as StartMenu).loads_settings = false
	(estate.get_node("Shell/CharacterSlots") as CharacterSlots).save_path = TestRunner.SAVE_FILE
	runner.add_child(estate)
	LootDropper.world_seed = 1
	await t.step(5)
	var shell: GameShell = estate.get_node("Shell") as GameShell
	var guest: Player = shell.get_node("Player") as Player
	t.check("the Great Hall's three pedestals are the shell's", shell.pedestals.size() == 3 and shell.pedestals[0].is_inside_tree() and shell.selection_view != null, shell.pedestals.size())
	var places: Dictionary[String, Vector3] = {
		"the spawn": (estate.get_node("Spawn") as Node3D).global_position,
		"the arrival": (estate.get_node("Arrival") as Node3D).global_position,
		"the catacombs": Vector3(6.5, 4.1, -33.0),
		"the dock": Vector3(0.0, 0.1, 40.0),
		"the courtyard bowl": Vector3(30.0, 3.1, 16.0),
		"the west terrace": Vector3(-24.0, 19.1, -16.0),
		"the graveyard shelf": Vector3(-26.0, 2.1, 0.0),
		"the big ship's deck": Vector3(-24.0, 0.1, 67.0),
		"the small ship's deck": Vector3(23.5, 0.1, 54.0),
	}
	var falling: Array[String] = []
	for place: String in places:
		if not await _stand(guest, places[place]):
			falling.append(place)
	t.check("there is floor at the spawn, the arrival, the catacombs, the dock, the bowl, the terrace, the graves and both ships", falling.is_empty(), falling)
	var fountain: Vector3 = (estate.get_node("Plaza/Fountain") as Node3D).global_position
	await _stand(guest, fountain + Vector3(2.0, 0.4, 2.5))
	guest.stats.health_regen = 0.0
	guest.stats.take_damage(guest.stats.total_max_health() * 0.5)
	var hurt: float = guest.stats.health
	await t.step(60)
	t.check("standing in the fountain heals", guest.stats.health > hurt + 10.0, [hurt, guest.stats.health])
	guest.set_spawn(Transform3D(Basis.IDENTITY, Vector3(70.0, -30.0, 70.0)))
	guest.queue_respawn()
	var caught: bool = await t.step_until(func() -> bool: return guest.global_position.distance_to(fountain) < 6.0 and guest.movement.motor.on_floor, 600)
	t.check("falling off the rock drops you out of the portal into the fountain, alive", caught and not guest.stats.is_dead(), guest.global_position)
	var box: RemarkBox = shell.get_node("RemarkBox") as RemarkBox
	var plop: Remark = estate.get_node("Plaza/Plop") as Remark
	await _stand(guest, plop.global_position + Vector3(1.5, 0.2, 0.0))
	guest.interactor.interacted.emit(plop)
	var first: String = box.line
	var name: String = box.speaker()
	guest.interactor.interacted.emit(plop)
	t.check("Plop talks in the box with his own name and face, his lines in turn", name == "Plop" and first == plop.lines[0] and box.line == plop.lines[1] and plop.prompt == "Talk", [name, first])
	box.close()
	var slimes: Array[String] = []
	for path: String in ["Plaza/Plop", "Courtyard/Thwap", "GraveShelf/Sizzle"]:
		var talker: Remark = estate.get_node_or_null(path) as Remark
		if talker != null and talker.face != null and talker.lines.size() >= 3 and not talker.speaker_name.is_empty():
			slimes.append(talker.speaker_name)
	t.check("three chatty slimes: in the pool, by the dummies, at the campfire", slimes == ["Plop", "Thwap", "Sizzle"], slimes)
	estate.queue_free()
	await t.step(3)
	runner.add_child(t.map)
	await t.step(5)
