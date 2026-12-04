class_name CreativeMenu
extends Control
## For testing (F9): every item there is, of any tier. A click puts one into the bag, a right click puts
## it on at once. Tabs choose a kind of item and a row of marks the tier; consumables take the size of
## that tier. Only debug code gives items like this, and still through [method Inventory.pick_up] and
## [method Inventory.wear_from_ground], in the physics tick. The last tab lists every enemy there is: a click
## puts it, or its whole bunch, [member enemy_distance] metres ahead.

const ITEM_FOLDER: String = "res://resources/items"
const ENEMY_FOLDER: String = "res://scenes/enemies"
const ENEMY_ROW: float = 18.0
const CELL: int = 24
const COLUMNS: int = 15
const ROWS: int = 9
const PANEL_SIZE: Vector2 = Vector2(384.0, 320.0)
const TAB_TOP: float = 24.0
const TAB_SIZE: Vector2 = Vector2(30.0, 18.0)
const TIER_TOP: float = 50.0
const TIER_STEP: float = 25.0
const GRID_TOP: float = 70.0
const HINTS_TOP: float = 300.0
## Kinds of the tabs, after the first, which shows everything.
const TAB_KINDS: Array[ItemData.Kind] = [
	ItemData.Kind.WEAPON, ItemData.Kind.HAT, ItemData.Kind.ARMOR, ItemData.Kind.HANDS, ItemData.Kind.ACCESSORY,
	ItemData.Kind.SPECIAL, ItemData.Kind.PET, ItemData.Kind.CONSUMABLE,
]
const TAB_NAMES: Array[String] = ["Everything", "Weapons", "Hats", "Armor", "Hands", "Accessories", "Specials", "Pets", "Consumables", "Enemies"]

@export var enemy_distance: float = 8.0
@export var player: Player
@export var camera: FollowCamera
@export var icons: ItemIcons
## Closed when this opens.
@export var inventory_screen: InventoryScreen
@export var panel_color: Color = Color(0.12, 0.10, 0.21, 0.97)
@export var line_color: Color = Color(0.36, 0.33, 0.54)
@export var lit_color: Color = Color(0.36, 0.40, 0.66)
@export var text_color: Color = Color(0.95, 0.96, 1.0)
@export var faint_color: Color = Color(0.62, 0.62, 0.80)
@export var arrow_color: Color = Color(0.75, 0.90, 1.0)

var is_open: bool = false
## 0 for everything, else the index of a kind in [constant TAB_KINDS] plus one.
var tab: int = 0
var rank: int = 0
## Rows scrolled down.
var scroll: int = 0

## Every enemy, by the name its kills are counted as.
var enemies: Dictionary[String, PackedScene] = {}

var _all: Array[ItemData] = []
## Enemies waiting for the next tick.
var _called: Array[PackedScene] = []
var _shown: Array[ItemData] = []
## One copy of every item at the chosen tier, for icons and cards.
var _copies: Dictionary[ItemData, ItemInstance] = {}
var _mouse: Vector2 = Vector2(-100.0, -100.0)
## Waiting for the next tick: items and whether to wear them.
var _gifts: Array[ItemInstance] = []
var _wear: Array[bool] = []
var _random: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for file: String in ResourceLoader.list_directory(ITEM_FOLDER):
		var data: ItemData = load(ITEM_FOLDER.path_join(file)) as ItemData
		if data != null:
			_all.append(data)
	_all.sort_custom(func(a: ItemData, b: ItemData) -> bool: return a.kind < b.kind or (a.kind == b.kind and a.display_name < b.display_name))
	_filter()
	for file: String in ResourceLoader.list_directory(ENEMY_FOLDER):
		var scene: PackedScene = load(ENEMY_FOLDER.path_join(file)) as PackedScene
		var state: SceneState = scene.get_state() if scene != null else null
		for i: int in state.get_node_property_count(0) if state != null else 0:
			if state.get_node_property_name(0, i) == &"record_name":
				enemies[state.get_node_property_value(0, i)] = scene


func _physics_process(_delta: float) -> void:
	for scene: PackedScene in _called:
		_place(scene)
	_called.clear()
	for i: int in _gifts.size():
		_give(_gifts[i], _wear[i])
	_gifts.clear()
	_wear.clear()


func _input(event: InputEvent) -> void:
	if not is_open or not event is InputEventKey or not event.is_pressed() or event.is_echo():
		return
	var key: InputEventKey = event as InputEventKey
	if key.keycode == KEY_ESCAPE or event.is_action(&"debug_creative") or event.is_action(&"inventory"):
		if not event.is_action(&"inventory"):
			set_open(false)
		get_viewport().set_input_as_handled()


## Opens or closes it. While open, the game takes no controls and the mouse is free.
func set_open(open: bool) -> void:
	if open == is_open:
		return
	if open and inventory_screen != null:
		inventory_screen.set_open(false)
	is_open = open
	visible = open
	mouse_filter = Control.MOUSE_FILTER_STOP if open else Control.MOUSE_FILTER_IGNORE
	ClassSelect.set_controls(player, camera, not open)
	queue_redraw()


## Chooses a tab: 0 for everything, else one of [constant TAB_KINDS] plus one.
func choose_tab(index: int) -> void:
	tab = clampi(index, 0, TAB_KINDS.size() + 1)
	scroll = 0
	_filter()


## Chooses the tier of what is given.
func choose_tier(new_rank: int) -> void:
	rank = clampi(new_rank, 0, ItemQuality.all().size() - 1)
	_copies.clear()
	queue_redraw()


## Items of the chosen tab, in order.
func shown_items() -> Array[ItemData]:
	return _shown


## Puts one of an item of the chosen tier into the bag, or on at once, in the next tick.
func give(data: ItemData, wear: bool) -> void:
	var tier: ItemQuality = ItemQuality.all()[rank]
	if data is ConsumableData and (data as ConsumableData).has_size():
		# Equal sizes always stack.
		tier = ConsumableData.tier_of_size(ConsumableData.size_of(tier))
	var item: ItemInstance = ItemInstance.create(data, tier)
	item.roll_skin(_random)
	_gifts.append(item)
	_wear.append(wear)


## Where an item of the grid is on the screen.
func cell_rect(index: int) -> Rect2:
	var row: int = floori(float(index) / COLUMNS) - scroll
	return Rect2(_origin() + Vector2(12.0 + (index % COLUMNS) * CELL, GRID_TOP + row * CELL), Vector2.ONE * CELL)


## Where a tab is on the screen.
func tab_rect(index: int) -> Rect2:
	return Rect2(_origin() + Vector2(12.0 + index * (TAB_SIZE.x + 2.0), TAB_TOP), TAB_SIZE)


## Where the mark of a tier is on the screen.
func tier_rect(index: int) -> Rect2:
	return Rect2(_origin() + Vector2(12.0 + index * TIER_STEP, TIER_TOP), Vector2(TIER_STEP - 2.0, 16.0))


## Returns true while the enemies are listed.
func shows_enemies() -> bool:
	return tab == TAB_KINDS.size() + 1


## Where an enemy of the list is on the screen, in two columns.
func enemy_rect(index: int) -> Rect2:
	var rows: int = ceili(enemies.size() * 0.5)
	return Rect2(_origin() + Vector2(12.0 + floori(float(index) / rows) * 182.0, GRID_TOP + (index % rows) * ENEMY_ROW), Vector2(176.0, ENEMY_ROW - 2.0))


## Puts an enemy ahead of the player in the next tick.
func call_enemy(scene: PackedScene) -> void:
	_called.append(scene)


func _place(scene: PackedScene) -> void:
	var ahead: Vector2 = player.movement.motor.facing
	var at: Vector3 = DropPoint.find(player, ahead, enemy_distance)
	if NetSession.is_guest():
		WorldLink.ask(null, &"enemy", [scene.resource_path, at])
	else:
		put_enemy(player.get_parent(), scene.resource_path, at)


## Puts an enemy, or its whole bunch, at a point. Nothing happens for what is no scene of one.
static func put_enemy(parent: Node, path: String, at: Vector3) -> void:
	var count: int = 1
	var i: int = 0
	while i < count:
		var enemy: Enemy = NetCheck.enemy_of(path) as Enemy
		if enemy == null:
			return
		enemy.respawns = false
		count = enemy.bunch
		parent.add_child(enemy)
		enemy.global_position = at + Vector3.UP * 0.1 + (Enemy.beside(i, count) if i > 0 else Vector3.ZERO)
		enemy.reset_physics_interpolation()
		i += 1


## Returns the item under a point, or null.
func item_at(point: Vector2) -> ItemData:
	for i: int in _shown.size():
		var row: int = floori(float(i) / COLUMNS) - scroll
		if row >= 0 and row < ROWS and cell_rect(i).has_point(point):
			return _shown[i]
	return null


func _gui_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		_mouse = motion.position
		queue_redraw()
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed:
		_mouse = button.position
		_click(button.position, button.button_index)
	accept_event()


func _click(point: Vector2, button: MouseButton) -> void:
	if button == MOUSE_BUTTON_WHEEL_UP or button == MOUSE_BUTTON_WHEEL_DOWN:
		var rows: int = ceili(float(_shown.size()) / COLUMNS)
		scroll = clampi(scroll + (1 if button == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, maxi(rows - ROWS, 0))
		queue_redraw()
		return
	for i: int in TAB_NAMES.size():
		if tab_rect(i).has_point(point):
			choose_tab(i)
			return
	if shows_enemies():
		for i: int in enemies.size():
			if enemy_rect(i).has_point(point):
				call_enemy(enemies.values()[i])
		return
	for i: int in ItemQuality.all().size():
		if tier_rect(i).has_point(point):
			choose_tier(i)
			return
	var data: ItemData = item_at(point)
	if data != null and (button == MOUSE_BUTTON_LEFT or button == MOUSE_BUTTON_RIGHT):
		give(data, button == MOUSE_BUTTON_RIGHT)


func _give(item: ItemInstance, wear: bool) -> void:
	if wear and player.inventory.wear_from_ground(item):
		return
	if not player.inventory.pick_up(item):
		var where: Vector3 = DropPoint.find(player, player.movement.motor.facing, player.interactor.drop_distance)
		WorldItem.spawn(player.get_parent(), item, where, player.interactor.drop_lifetime, player.global_position + Vector3.UP * DropPoint.HEIGHT)


func _filter() -> void:
	_shown = _all.filter(func(data: ItemData) -> bool: return tab == 0 or (not shows_enemies() and data.kind == TAB_KINDS[tab - 1]))
	queue_redraw()


func _origin() -> Vector2:
	return Vector2(16.0, floorf((size.y - PANEL_SIZE.y) * 0.5))


func _copy_of(data: ItemData) -> ItemInstance:
	if not _copies.has(data):
		var tier: ItemQuality = ItemQuality.all()[rank]
		var sized: bool = data is ConsumableData and (data as ConsumableData).has_size()
		_copies[data] = ItemInstance.create(data, ConsumableData.tier_of_size(ConsumableData.size_of(tier)) if sized else tier)
	return _copies[data]


func _draw() -> void:
	if not is_open or player == null:
		return
	var origin: Vector2 = _origin()
	draw_rect(Rect2(origin, PANEL_SIZE), panel_color)
	draw_rect(Rect2(origin, PANEL_SIZE), line_color, false, 1.0)
	PixelFont.draw(self, origin + Vector2(12.0, 15.0), "Creative", text_color)
	PixelFont.draw_right(self, origin + Vector2(PANEL_SIZE.x - 12.0, 15.0), TAB_NAMES[tab], faint_color)
	for i: int in TAB_NAMES.size():
		var rect: Rect2 = tab_rect(i)
		draw_rect(rect, lit_color if i == tab else line_color)
		if i == 0:
			PixelFont.draw(self, rect.position + Vector2(6.0, 13.0), "All", text_color)
		elif i > TAB_KINDS.size():
			StatIcon.draw_in(self, &"person", rect.get_center() - Vector2.ONE * StatIcon.PIXELS * 0.5, text_color)
		else:
			StatIcon.draw_in(self, StatIcon.OF_KIND[TAB_KINDS[i - 1]], rect.get_center() - Vector2.ONE * StatIcon.PIXELS * 0.5, text_color)
	if shows_enemies():
		for i: int in enemies.size():
			var rect: Rect2 = enemy_rect(i)
			draw_rect(rect, lit_color if rect.has_point(_mouse) else line_color)
			PixelFont.draw(self, rect.position + Vector2(6.0, 11.0), enemies.keys()[i], text_color)
		return
	var tiers: Array[ItemQuality] = ItemQuality.all()
	for i: int in tiers.size():
		var rect: Rect2 = tier_rect(i)
		if i == rank:
			draw_rect(rect, lit_color)
		TierMark.draw(self, tiers[i], rect.position + Vector2(4.0, 8.0), 8.0, tiers[i].color)
	for i: int in _shown.size():
		var row: int = floori(float(i) / COLUMNS) - scroll
		if row < 0 or row >= ROWS:
			continue
		var rect: Rect2 = cell_rect(i)
		ItemTile.draw_slot(self, rect, StatIcon.OF_KIND[_shown[i].kind])
		ItemTile.draw(self, _copy_of(_shown[i]), rect, player, icons, CELL, rect.has_point(_mouse))
	var hints: Array[Array] = [[InputActions.ATTACK, "into the bag"], [InputActions.ATTACK_ALT, "wear"]]
	var left: float = 12.0
	for hint: Array in hints:
		CommandArrows.draw_token(self, hint[0], origin + Vector2(left + 5.0, HINTS_TOP + 6.0), 10.0, arrow_color)
		PixelFont.draw(self, origin + Vector2(left + 14.0, HINTS_TOP + 10.0), hint[1], faint_color)
		left += 96.0
	var hovered: ItemData = item_at(_mouse)
	if hovered != null:
		var card: ItemCard = ItemCard.of(_copy_of(hovered), player)
		var cell: Rect2 = cell_rect(_shown.find(hovered))
		ItemCardView.draw(self, card, ItemCards.place(cell, ItemCardView.height_of(card), 0.0, size)[0], icons)
