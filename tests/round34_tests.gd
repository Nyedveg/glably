class_name Round34Tests
extends RefCounted
## Round 34: scenes that keep what they set when the export packs them again, the Necromancer with friends, the
## belfry's core.

const NECROMANCER: PackedScene = preload("res://scenes/enemies/necromancer.tscn")
const CHURCH: PackedScene = preload("res://scenes/props/graveyard/church.tscn")
const FIELD: Vector3 = Vector3(700.0, 0.0, -400.0)
const TOWER_FIELD: Vector3 = Vector3(-700.0, 0.0, 400.0)

var t: TestRunner
var player: Player
var other: Player


func _init(runner: TestRunner) -> void:
	t = runner
	player = t.player


func run() -> void:
	other = t.map.get_node("TestPlayer") as Player
	_test_scenes_survive_export()
	await _test_boss_with_friends()
	await _test_belfry()


## The exported game packs every scene again (2026-12-03). Whatever a scene added to or changed inside an
## instance that was not marked editable was gone there: the enemies' weapons, the belfry's hidden turret, the
## chatty slimes' colours, the creative menu's player.
func _test_scenes_survive_export() -> void:
	var lost: PackedStringArray = []
	var scenes: int = _repack_all("res://scenes", lost)
	t.check("every scene keeps each node and value it sets when packed again, as the export does (%d scenes)" % scenes,
		scenes > 100 and lost.is_empty(), lost.slice(0, 8))


func _repack_all(folder: String, lost: PackedStringArray) -> int:
	var count: int = 0
	for file: String in ResourceLoader.list_directory(folder):
		var path: String = folder.path_join(file)
		if file.ends_with("/"):
			count += _repack_all(path.trim_suffix("/"), lost)
		elif file.ends_with(".tscn"):
			count += 1
			_repack(load(path) as PackedScene, path, lost)
	return count


func _repack(scene: PackedScene, path: String, lost: PackedStringArray) -> void:
	var first: Node = scene.instantiate()
	var again: PackedScene = PackedScene.new()
	again.pack(first)
	var second: Node = again.instantiate()
	var state: SceneState = scene.get_state()
	for index: int in state.get_node_count():
		var at: NodePath = state.get_node_path(index)
		var before: Node = first.get_node_or_null(at)
		var after: Node = second.get_node_or_null(at)
		if before == null or after == null:
			lost.append("%s %s" % [path, at])
			continue
		for property: int in state.get_node_property_count(index):
			var name: StringName = state.get_node_property_name(index, property)
			if _plain(before.get(name), first) != _plain(after.get(name), second):
				lost.append("%s %s .%s" % [path, at, name])
	first.free()
	second.free()


## A value to compare: nodes by their path in their scene, resources by kind and file.
static func _plain(value: Variant, root_node: Node) -> Variant:
	if value is Node:
		return root_node.get_path_to(value as Node)
	if value is Resource:
		return "%s %s" % [(value as Resource).get_class(), (value as Resource).resource_path]
	if value is Object:
		return (value as Object).get_class()
	if value is Array:
		return (value as Array).map(func(each: Variant) -> Variant: return _plain(each, root_node))
	return value


func _ground(at: Vector3) -> BlockoutBox:
	var ground: BlockoutBox = BlockoutBox.new()
	ground.size = Vector3(110.0, 2.0, 110.0)
	ground.position = at + Vector3(0.0, -2.0, 0.0)
	player.get_parent().add_child(ground)
	return ground


# --- The Necromancer with friends ---

func _test_boss_with_friends() -> void:
	var scaling: DungeonScaling = load("res://resources/dungeons/graveyard_scaling.tres") as DungeonScaling
	t.check("a boss grows a whole share of health for every further player, other enemies half of one",
		scaling.boss_health_factor(1) == 1.0 and scaling.boss_health_factor(2) == 2.0 and scaling.boss_health_factor(4) == 4.0 and scaling.health_factor(2) == 1.5,
		[scaling.boss_health_factor(2), scaling.health_factor(2)])
	var ground: BlockoutBox = _ground(FIELD)
	await t.place(FIELD + Vector3(0.0, 0.05, 6.0))
	player.stats.undying = true
	var necro: Necromancer = NECROMANCER.instantiate() as Necromancer
	necro.respawns = false
	necro.position = FIELD + Vector3(0.0, 0.05, -4.0)
	player.get_parent().add_child(necro)
	necro.reset_physics_interpolation()
	await t.step(2)
	var alone_health: float = Stats.find_in(necro).max_health
	var layout: DungeonLayout = DungeonLayout.new()
	layout.scaling = scaling
	layout.player_count = 2
	layout._on_boss_risen(necro)
	layout.free()
	t.check("a run set out by two gives the risen boss twice its health", is_equal_approx(Stats.find_in(necro).max_health, alone_health * 2.0)
		and is_equal_approx(Stats.find_in(necro).health, alone_health * 2.0), [alone_health, Stats.find_in(necro).max_health])
	var marks: Array[SkyFireball] = []
	var count_mark: Callable = func(node: Node) -> void:
		if node is SkyFireball:
			marks.append(node as SkyFireball)
	player.get_parent().child_entered_tree.connect(count_mark)
	necro._perform(Necromancer.Action.FIREBALL, player)
	necro._perform(Necromancer.Action.SUMMON, player)
	var alone: Array[int] = [marks.size(), necro.minions().size()]
	_clear(necro, marks)
	var home: Transform3D = other.global_transform
	other.global_position = FIELD + Vector3(4.0, 0.05, 6.0)
	other.reset_physics_interpolation()
	await t.step(2)
	necro._perform(Necromancer.Action.FIREBALL, player)
	necro._perform(Necromancer.Action.SUMMON, player)
	var spots: Array[Vector3] = []
	for mark: SkyFireball in marks:
		spots.append(mark.global_position)
	t.check("alone it marks one spot and raises three; with a friend near it marks both and raises four", alone == [1, 3] and marks.size() == 2
		and necro.minions().size() == 4 and spots[0].distance_to(player.global_position) < 0.5 and spots[1].distance_to(other.global_position) < 0.5,
		[alone, marks.size(), necro.minions().size()])
	_clear(necro, marks)
	other.global_position = FIELD + Vector3(40.0, 0.05, 6.0)
	other.reset_physics_interpolation()
	await t.step(2)
	necro._perform(Necromancer.Action.SUMMON, player)
	t.check("a friend beyond 30 m does not count", necro.minions().size() == 3, necro.minions().size())
	_clear(necro, marks)
	player.get_parent().child_entered_tree.disconnect(count_mark)
	other.global_transform = home
	other.reset_physics_interpolation()
	necro.free()
	ground.queue_free()
	player.stats.undying = false
	player.stats.reset()
	await t.step(2)


## Frees its raised skeletons and the marks counted.
func _clear(necro: Necromancer, marks: Array[SkyFireball]) -> void:
	for raised: Enemy in necro.minions():
		raised.free()
	for mark: SkyFireball in marks:
		if is_instance_valid(mark):
			mark.free()
	marks.clear()


# --- The belfry ---

func _test_belfry() -> void:
	var ground: BlockoutBox = _ground(TOWER_FIELD)
	var church: Node3D = CHURCH.instantiate() as Node3D
	church.position = TOWER_FIELD
	player.get_parent().add_child(church)
	var core: Breakable = church.get_node("Belfry/Core") as Breakable
	var skulls: PracticeTurret = church.get_node("Belfry/Skulls") as PracticeTurret
	var tower: Vector3 = church.get_node("Tower").global_position
	player.stats.undying = true
	# In the open nave, where the belfry's corner sees down.
	await t.place(church.to_global(Vector3(3.0, 0.05, 0.5)))
	await t.step(2)
	t.check("the belfry's caster is off the map and draws on the core", not skulls.is_in_group(MapView.TARGET_GROUP) and skulls.power == core
		and not core.is_broken(), [skulls.is_in_group(MapView.TARGET_GROUP), skulls.power])
	var cast: Array[int] = [0]
	var count_skull: Callable = func(node: Node) -> void:
		if node is Projectile and (node as Projectile).data == skulls.projectile:
			cast[0] += 1
			(node as Projectile).queue_free()
	skulls.get_parent().child_entered_tree.connect(count_skull)
	await t.step(360)
	var before: int = cast[0]
	# 17 m from the tower on the ground, over its top.
	var core_stats: Stats = Stats.find_in(core)
	var from: Vector3 = Vector3(core.global_position.x, TOWER_FIELD.y + 1.2, core.global_position.z + 17.0)
	var bolt: ProjectileData = load("res://resources/projectiles/crossbow_bolt.tres") as ProjectileData
	Projectile.launch(player.get_parent(), bolt, from, from, (core.global_position - from).normalized(), player, Hit.make(20.0, DamageType.Kind.PHYSICAL, from, player))
	var shot: bool = await t.step_until(func() -> bool: return core_stats.health < core_stats.max_health, 120)
	t.check("a shot from the ground 17 m away reaches the core over the tower's top", shot and is_equal_approx(core_stats.max_health, 150.0),
		[core_stats.health, core_stats.max_health])
	core_stats.take_hit(Hit.make(100000.0, DamageType.Kind.PHYSICAL, player.global_position, player))
	await t.step(90)
	cast[0] = 0
	await t.step(360)
	var items: Array[Node] = church.find_children("*", "WorldItem", true, false)
	var on_ground: bool = not items.is_empty() and items.all(func(item: Node) -> bool:
		var at: Vector3 = (item as Node3D).global_position
		return at.y < TOWER_FIELD.y + 0.5 and at.z > tower.z + 2.5)
	t.check("the skulls kept coming until it broke, and stopped then", before > 0 and cast[0] == 0 and core.is_broken()
		and not (core.get_node("Model") as Node3D).visible, [before, cast[0]])
	t.check("it burst into loot that fell to the ground south of the tower", on_ground,
		items.map(func(item: Node) -> Vector3: return (item as Node3D).global_position - tower))
	skulls.get_parent().child_entered_tree.disconnect(count_skull)
	church.queue_free()
	ground.queue_free()
	player.stats.undying = false
	player.stats.reset()
	await t.step(2)
