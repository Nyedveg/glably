class_name Round22ArsenalTests
extends RefCounted
## Round 22, second part: the new weapons. Each is made from its own primitive with its grip and pace,
## every weapon's normal attack deals about as much per second at F as the others, and the traits of
## their attacks work in play.

const DUMMY: PackedScene = preload("res://scenes/maps/training_dummy.tscn")
const ARENA: Vector3 = Vector3(5.0, 0.05, 38.0)
## In front of the player at the arena.
const IN_FRONT: Vector3 = ARENA + Vector3(0.0, 0.0, -1.3)

## id: primitive, grip, pace.
const NEW: Dictionary[String, Array] = {
	"greatsword": ["greatsword", WeaponData.Grip.TWO_HANDED, WeaponData.Pace.SLOW],
	"battle_axe": ["battleaxe", WeaponData.Grip.TWO_HANDED, WeaponData.Pace.SLOW],
	"morning_star": ["morningstar", WeaponData.Grip.TWO_HANDED, WeaponData.Pace.SLOW],
	"spear": ["spear", WeaponData.Grip.TWO_HANDED, WeaponData.Pace.SLOW],
	"club": ["club", WeaponData.Grip.TWO_HANDED, WeaponData.Pace.SLOW],
	"rapier": ["rapier", WeaponData.Grip.ONE_HANDED, WeaponData.Pace.FAST],
	"handaxe": ["handaxe", WeaponData.Grip.ONE_HANDED, WeaponData.Pace.NORMAL],
	"mace": ["mace", WeaponData.Grip.ONE_HANDED, WeaponData.Pace.NORMAL],
	"claws": ["claws", WeaponData.Grip.ONE_HANDED, WeaponData.Pace.VERY_FAST],
	"throwing_knives": ["throwing_knives", WeaponData.Grip.ONE_HANDED, WeaponData.Pace.FAST],
	"musket": ["musket", WeaponData.Grip.TWO_HANDED, WeaponData.Pace.SLUGGISH],
	"frost_staff": ["staff", WeaponData.Grip.TWO_HANDED, WeaponData.Pace.SLOW],
	"storm_staff": ["staff", WeaponData.Grip.TWO_HANDED, WeaponData.Pace.SLOW],
	"arcane_staff": ["staff", WeaponData.Grip.TWO_HANDED, WeaponData.Pace.SLOW],
	"fire_wand": ["wand", WeaponData.Grip.ONE_HANDED, WeaponData.Pace.FAST],
	"frost_wand": ["wand", WeaponData.Grip.ONE_HANDED, WeaponData.Pace.FAST],
	"storm_wand": ["wand", WeaponData.Grip.ONE_HANDED, WeaponData.Pace.FAST],
	"arcane_wand": ["wand", WeaponData.Grip.ONE_HANDED, WeaponData.Pace.FAST],
	"fire_tome": ["tome", WeaponData.Grip.TWO_HANDED, WeaponData.Pace.NORMAL],
	"frost_tome": ["tome", WeaponData.Grip.TWO_HANDED, WeaponData.Pace.NORMAL],
	"storm_tome": ["tome", WeaponData.Grip.TWO_HANDED, WeaponData.Pace.NORMAL],
	"arcane_tome": ["tome", WeaponData.Grip.TWO_HANDED, WeaponData.Pace.NORMAL],
}
## The magic weapons by element, with the Fire Staff (id staff): Fire burns, Frost slows, Storm chains,
## Arcane hits harder.
const ELEMENTS: Dictionary[String, Array] = {
	"fire": ["staff", "fire_wand", "fire_tome"],
	"frost": ["frost_staff", "frost_wand", "frost_tome"],
	"storm": ["storm_staff", "storm_wand", "storm_tome"],
	"arcane": ["arcane_staff", "arcane_wand", "arcane_tome"],
}
## Damage per second of a normal attack at F, before attributes. Every weapon stays inside.
const PER_SECOND: Vector2 = Vector2(10.0, 18.0)

var t: TestRunner
var items: ItemTests
var player: Player
var combat: CombatController
var _dummy: Node3D


func _init(runner: TestRunner) -> void:
	t = runner
	items = ItemTests.new(runner)
	player = t.player
	combat = player.combat


func run() -> void:
	t.use_config(TestRunner.neutral_config())
	player.queue_class(&"assassin")
	await t.place(ARENA)
	items.clear()
	_test_made_from_primitives()
	_test_damage_per_second()
	_dummy = DUMMY.instantiate() as Node3D
	_dummy.position = IN_FRONT
	player.get_parent().add_child(_dummy)
	await _test_heavy()
	await _test_medium()
	_test_elements()
	await _test_magic()
	_dummy.queue_free()
	items.clear()
	player.stats.reset()
	await t.place(ARENA)


func _test_made_from_primitives() -> void:
	for id: String in NEW:
		var row: Array = NEW[id]
		var weapon: WeaponData = ItemTests.load_item(id) as WeaponData
		var made: bool = (weapon.primitive != null and weapon.primitive.resource_path.get_file().get_basename() == row[0]
			and weapon.grip == row[1] and weapon.pace == row[2] and weapon.primary != null and weapon.model != null
			and weapon.has_valid_size() and (weapon.style != WeaponData.Style.MELEE or weapon.special != null)
			and not weapon.display_name.is_empty() and not weapon.description.is_empty())
		t.check("%s is made from the %s primitive with its grip, pace, attacks and model" % [id, row[0]], made, [weapon.primitive, weapon.grip, weapon.pace])


func _test_damage_per_second() -> void:
	var outside: Dictionary[String, float] = {}
	for file: String in DirAccess.get_files_at(ItemTests.ITEM_FOLDER):
		var weapon: WeaponData = load(ItemTests.ITEM_FOLDER + file) as WeaponData if file.ends_with(".tres") else null
		if weapon == null or weapon.primary == null:
			continue
		var rate: float = per_second(weapon)
		if rate < PER_SECOND.x or rate > PER_SECOND.y:
			outside[String(weapon.id)] = rate
	t.check("every weapon's normal attack deals %d to %d a second at F" % [PER_SECOND.x, PER_SECOND.y], outside.is_empty(), outside)


## Damage per second of a weapon's normal attack at F, before attributes and statuses.
static func per_second(weapon: WeaponData) -> float:
	var attack: AttackData = weapon.primary
	return attack.total_damage() * weapon.damage_factor * attack.hits * attack.projectile_count * weapon.hit_rate()


# --- Heavy ---

func _test_heavy() -> void:
	await _wear("battle_axe")
	await _click_alt()
	t.check("the Battle-axe's Rend always bleeds", Statuses.find_in(_dummy).has(&"bleeding") and _lost() > 0.0, _lost())
	_reset()
	var greatsword: ItemInstance = await _wear("greatsword")
	var special: AttackData = (greatsword.data as WeaponData).special
	await _click_alt()
	t.check("the Greatsword's Whirlwind hits three times", absf(_lost() - combat.total_damage(special, greatsword) * 3.0) < 0.01, _lost() / combat.total_damage(special, greatsword))
	_reset()
	_dummy.global_position = ARENA + Vector3(0.0, 0.0, -2.7)
	await _wear("short_sword")
	await _click()
	var sword_missed: bool = _lost() == 0.0
	await _wear("spear")
	await _click()
	t.check("the Spear's Thrust reaches what a Short Sword cannot", sword_missed and _lost() > 0.0, _lost())
	_dummy.global_position = ARENA + Vector3(0.0, 0.0, -6.0)
	_reset()
	var start: Vector3 = player.global_position
	await _click_alt()
	t.check("its Charge carries the wielder forward", start.z - player.global_position.z > 1.5, start.z - player.global_position.z)
	await t.place(ARENA)
	_dummy.global_position = IN_FRONT
	_reset()
	var star: WeaponData = ItemTests.load_item("morning_star") as WeaponData
	var club: WeaponData = ItemTests.load_item("club") as WeaponData
	t.check("the Morning Star may stun, the Club's Home run throws hardest", star.primary.status.is_stun and star.primary.status_chance < 1.0 and star.special.status.is_stun and club.special.knockback >= 18.0, "")


# --- Medium, light and the Musket ---

func _test_medium() -> void:
	var rapier: ItemInstance = await _wear("rapier")
	var flurry: AttackData = (rapier.data as WeaponData).special
	await _click_alt()
	t.check("the Rapier's Flurry hits four times", absf(_lost() - combat.total_damage(flurry, rapier) * 4.0) < 0.01, _lost() / combat.total_damage(flurry, rapier))
	_reset()
	await _wear("mace")
	await _click_alt(30)
	var weak: Hit = Hit.make(10.0, DamageType.Kind.PHYSICAL, Vector3.ZERO, _dummy)
	t.check("the Mace's Crush weakens instead of stunning: its target deals a quarter less", Statuses.find_in(_dummy).has(&"weakened") and not Statuses.find_in(_dummy).has(&"stunned") and is_equal_approx(weak.amount, 7.5), weak.amount)
	await t.step(60)
	_reset()
	var claws: WeaponData = ItemTests.load_item("claws") as WeaponData
	t.check("Claws count as unarmed", claws.is_unarmed() and not (ItemTests.load_item("rapier") as WeaponData).is_unarmed(), "")
	var shots: Array[Projectile] = []
	var on_shot: Callable = func(projectile: Projectile) -> void: shots.append(projectile)
	combat.projectile_launched.connect(on_shot)
	_aim_at_dummy()
	var axe: ItemInstance = await _wear("handaxe")
	var throw: AttackData = (axe.data as WeaponData).special
	await _click_alt()
	t.check("the Handaxe's special throws it, with a cooldown", shots.size() == 1 and _lost() > 0.0 and combat.cooldown_left(throw) > 0.0, [shots.size(), _lost()])
	_reset()
	await _wear("throwing_knives")
	await _click()
	t.check("Throwing Knives are thrown", shots.size() == 2 and _lost() > 0.0, [shots.size(), _lost()])
	_reset()
	var musket: ItemInstance = await _wear("musket")
	await _click()
	var shot: AttackData = (musket.data as WeaponData).primary
	t.check("the Musket shoots hitscan, far", shots.size() == 3 and shot.projectile.hitscan and shot.projectile.reach >= 80.0 and absf(_lost() - combat.total_damage(shot, musket)) < 0.01, [shots.size(), _lost()])
	combat.projectile_launched.disconnect(on_shot)
	t.input.look = InputFrame.DEFAULT_LOOK
	t.input.view = InputFrame.DEFAULT_LOOK
	_reset()


# --- Magic ---

func _test_elements() -> void:
	var wrong: Array[String] = []
	for element: String in ELEMENTS:
		for id: String in ELEMENTS[element]:
			var weapon: WeaponData = ItemTests.load_item(id) as WeaponData
			var attack: AttackData = weapon.primary
			var type: DamageType.Kind = attack.total_type()
			var status: StringName = attack.status.id if attack.status != null else &""
			var fits: bool = weapon.fallback != null and weapon.scaling.viscosity > 0.0
			match element:
				"fire":
					fits = fits and type == DamageType.Kind.FIRE and (status == &"burning" or id == "staff")
				"frost":
					fits = fits and type == DamageType.Kind.FROST and status == &"slowed"
				"storm":
					fits = fits and type == DamageType.Kind.LIGHTNING and attack.chain_count > 0
				"arcane":
					fits = fits and type == DamageType.Kind.ARCANE and status == &"" and attack.chain_count == 0
			if not fits:
				wrong.append(id)
	t.check("Fire burns, Frost slows, Storm chains, Arcane does neither; all scale with Viscosity and bonk without gloop", wrong.is_empty(), wrong)
	var harder: bool = true
	for kind: int in 3:
		harder = harder and per_second(ItemTests.load_item(ELEMENTS["arcane"][kind]) as WeaponData) > per_second(ItemTests.load_item(ELEMENTS["frost"][kind]) as WeaponData)
	t.check("Arcane hits harder than the others of its kind", harder, "")
	var wand: AttackData = (ItemTests.load_item("arcane_wand") as WeaponData).primary
	var tome: AttackData = (ItemTests.load_item("arcane_tome") as WeaponData).primary
	t.check("wand bolts pierce, tomes are held cones that drain gloop", wand.projectile.pierce > 0 and tome.channel_interval > 0.0 and tome.gloop_per_second > 0.0 and tome.cone_angle > 0.0, "")
	var card: ItemCard = ItemCard.of(ItemInstance.create(ItemTests.load_item("arcane_tome")), player)
	t.check("a tome's card counts its hits per second, one every interval", card.row("Attacks per second").value == "4.0", card.row("Attacks per second").value)


func _test_magic() -> void:
	var shots: Array[Projectile] = []
	var on_shot: Callable = func(projectile: Projectile) -> void: shots.append(projectile)
	combat.projectile_launched.connect(on_shot)
	_aim_at_dummy()
	await _wear("frost_staff")
	await _click()
	t.check("the Frost Staff's shot slows", shots.size() == 1 and _lost() > 0.0 and Statuses.find_in(_dummy).has(&"slowed"), [shots.size(), _lost()])
	_reset()
	var beside: Node3D = DUMMY.instantiate() as Node3D
	beside.position = IN_FRONT + Vector3(2.5, 0.0, 0.0)
	player.get_parent().add_child(beside)
	# The staff's blast threw the shooter back too.
	await _wear("storm_wand")
	await t.place(ARENA)
	_aim_at_dummy()
	await _click()
	var stats: Stats = Stats.find_in(beside)
	t.check("a Storm Wand's bolt jumps to the enemy beside its target", shots.size() == 2 and _lost() > 0.0 and stats.health < stats.total_max_health(), [_lost(), stats.health])
	beside.queue_free()
	combat.projectile_launched.disconnect(on_shot)
	_reset()
	# A cone is measured from the body along the view, not from the hand.
	t.input.look = InputFrame.DEFAULT_LOOK
	t.input.view = InputFrame.DEFAULT_LOOK
	await _wear("arcane_tome")
	player.stats.gloop_regen = 0.0
	var gloop: float = player.stats.gloop
	t.input.attack = true
	await t.step(60)
	t.input.attack = false
	await t.step(30)
	t.check("an Arcane Tome held for a second hits what is in front again and again, and drains gloop", _lost() > 3.0 * combat.total_damage((ItemTests.load_item("arcane_tome") as WeaponData).primary, null) and absf(gloop - player.stats.gloop - 9.0) < 1.0, [_lost(), gloop - player.stats.gloop])
	player.refresh_stats()
	t.input.look = InputFrame.DEFAULT_LOOK
	t.input.view = InputFrame.DEFAULT_LOOK
	_reset()


## Points the look and the view at the dummy from where shots leave.
func _aim_at_dummy() -> void:
	t.input.look = (HitQuery.center_of(_dummy) - CombatController.muzzle_position(player.position, t.input.aim)).normalized()
	t.input.view = t.input.look


## Wears a weapon alone, once the last attack is over, with full health and gloop.
func _wear(id: String) -> ItemInstance:
	await t.step_until(func() -> bool: return combat.current == null, 240)
	items.clear()
	player.stats.reset()
	return items.wear(id)


func _click() -> void:
	t.input.attack = true
	await t.step(2)
	t.input.attack = false
	await t.step(90)


func _click_alt(after: int = 90) -> void:
	t.input.attack_alt = true
	await t.step(2)
	t.input.attack_alt = false
	await t.step(after)


func _lost() -> float:
	var stats: Stats = Stats.find_in(_dummy)
	return stats.total_max_health() - stats.health


## Full health and no statuses, so a bleed does not run into the next check.
func _reset() -> void:
	Statuses.find_in(_dummy).clear()
	Stats.find_in(_dummy).reset()
