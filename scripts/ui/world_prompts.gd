class_name WorldPrompts
extends Node3D
## Panels for one player: what can be picked up or done nearby (items, other players, doors,
## merchants and pedestals), drawn on the screen so nothing hides them; nameplates of other players and
## bars of enemies, standing in the world. Only reads.

@export var player: Player
## Heights of the panels above the things they belong to.
@export var item_height: float = 0.75
@export var player_height: float = 0.2
## Above doors and merchants.
@export var talk_height: float = 1.9
@export var nameplate_height: float = 0.75
## Above the top of an enemy's collider.
@export var enemy_bar_height: float = 0.4

var item_panel: WorldPanel
var player_panel: WorldPanel
var talk_panel: WorldPanel

var _nameplates: Dictionary[Player, WorldPanel] = {}
var _enemy_bars: Dictionary[Node3D, WorldPanel] = {}
## Top of each enemy's collider above its origin, worked out once.
var _enemy_tops: Dictionary[Node3D, float] = {}


func _ready() -> void:
	item_panel = WorldPanel.create(ItemPrompt.new(), true)
	player_panel = WorldPanel.create(PlayerPrompt.new(), true)
	talk_panel = WorldPanel.create(TalkPrompt.new(), true)
	add_child(item_panel)
	add_child(player_panel)
	add_child(talk_panel)
	if player != null:
		player.interactor.candidate_changed.connect(_on_candidate_changed)
		player.attributes.changed.connect(_on_attributes_changed)
		(player_panel.content as PlayerPrompt).player = player


func _process(_delta: float) -> void:
	if player == null:
		return
	_update_prompts()
	_update_nameplates()
	_update_enemy_bars()


## Returns the nameplate of a player, or null.
func nameplate_of(other: Player) -> WorldPanel:
	return _nameplates.get(other)


## Returns the bar above an enemy, or null.
func enemy_bar_of(enemy: Node3D) -> WorldPanel:
	return _enemy_bars.get(enemy)


## Nothing is offered while menus are open, a trade is going on or the player is down.
func _update_prompts() -> void:
	var source: LocalInputSource = player.input_source as LocalInputSource
	var is_free: bool = (source == null or (source.actions_enabled and source.input_enabled)) and player.trading.session == null and not player.is_downed()
	var candidate: Node3D = player.interactor.candidate if is_instance_valid(player.interactor.candidate) else null
	item_panel.active = is_free and candidate is WorldItem
	player_panel.active = is_free and candidate is Player
	talk_panel.active = is_free and candidate is Interactable
	if candidate is Interactable:
		talk_panel.anchor = candidate.global_position + Vector3.UP * talk_height
	if candidate is WorldItem:
		item_panel.anchor = candidate.global_position + Vector3.UP * item_height
		# Away from the own body, so that it is not hidden.
		item_panel.prefers_left = (candidate.global_position - player.global_position).dot(_side()) < -0.1
	elif candidate is Player:
		var other: Player = candidate as Player
		player_panel.prefers_left = (other.global_position - player.global_position).dot(_side()) < -0.1
		var side: Vector3 = -_side() if player_panel.content.is_flipped else _side()
		player_panel.anchor = other.get_global_transform_interpolated().origin + side * 0.55 * other.stats.total_size() + Vector3.UP * player_height


func _update_nameplates() -> void:
	for node: Node in get_tree().get_nodes_in_group(Player.GROUP):
		var other: Player = node as Player
		if other != player and not _nameplates.has(other):
			_add_nameplate(other)
	for other: Player in _nameplates:
		var top: float = other.character_class.hat_height * other.stats.total_size() + nameplate_height
		_nameplates[other].anchor = other.get_global_transform_interpolated().origin + Vector3.UP * top
		_nameplates[other].active = not other.statuses.is_invisible()


func _update_enemy_bars() -> void:
	for node: Node in get_tree().get_nodes_in_group(MapView.TARGET_GROUP) + get_tree().get_nodes_in_group(Familiar.GROUP):
		var enemy: Node3D = node as Node3D
		if enemy != null and not _enemy_bars.has(enemy):
			_add_enemy_bar(enemy)
	for enemy: Node3D in _enemy_bars:
		# A dungeon's sleepers do not process until they rise, and show no bar.
		if not enemy.can_process():
			_enemy_bars[enemy].active = false
			continue
		var bar: EnemyBar = _enemy_bars[enemy].content as EnemyBar
		_enemy_bars[enemy].active = bar.is_shown()
		if _enemy_bars[enemy].active:
			_enemy_bars[enemy].anchor = enemy.get_global_transform_interpolated().origin + Vector3.UP * (_enemy_tops[enemy] + enemy_bar_height)


func _add_enemy_bar(enemy: Node3D) -> void:
	var content: EnemyBar = EnemyBar.of(enemy)
	if content == null:
		return
	var panel: WorldPanel = WorldPanel.create(content)
	panel.sway = 0.0
	panel.keeps_on_screen = false
	_enemy_bars[enemy] = panel
	_enemy_tops[enemy] = _top_of(enemy)
	add_child(panel)
	# Once: a map taken out of the tree and put back brings its enemies back, who get a new bar.
	enemy.tree_exiting.connect(_on_enemy_left.bind(enemy), CONNECT_ONE_SHOT)


## Height of the top of the first collider above the origin.
static func _top_of(body: Node3D) -> float:
	for child: Node in body.get_children():
		var collider: CollisionShape3D = child as CollisionShape3D
		if collider != null and collider.shape != null:
			return (collider.transform * collider.shape.get_debug_mesh().get_aabb()).end.y
	return 1.0


func _on_enemy_left(enemy: Node3D) -> void:
	if _enemy_bars.has(enemy):
		_enemy_bars[enemy].queue_free()
		_enemy_bars.erase(enemy)
		_enemy_tops.erase(enemy)


func _add_nameplate(other: Player) -> void:
	var content: Nameplate = Nameplate.new()
	content.other = other
	content.viewer = player
	var panel: WorldPanel = WorldPanel.create(content)
	panel.sway = 0.0
	panel.keeps_on_screen = false
	_nameplates[other] = panel
	add_child(panel)
	other.tree_exiting.connect(_on_player_left.bind(other), CONNECT_ONE_SHOT)


## Its nameplate goes with it, and so does the menu.
func _on_player_left(other: Player) -> void:
	_nameplates[other].queue_free()
	_nameplates.erase(other)
	var prompt: PlayerPrompt = player_panel.content as PlayerPrompt
	if prompt.other == other:
		prompt.other = null
		player_panel.active = false


## To the right on the screen.
func _side() -> Vector3:
	var camera: Camera3D = get_viewport().get_camera_3d()
	return camera.global_basis.x if camera != null else Vector3.RIGHT


## With another class or other gear the same item says something else.
func _on_attributes_changed() -> void:
	if item_panel.active and is_instance_valid(player.interactor.candidate):
		_on_candidate_changed(player.interactor.candidate)


func _on_candidate_changed(candidate: Node3D) -> void:
	if candidate is WorldItem:
		(item_panel.content as ItemPrompt).show_item((candidate as WorldItem).item, player)
		item_panel.refresh()
	elif candidate is Player:
		(player_panel.content as PlayerPrompt).other = candidate as Player
		player_panel.refresh()
	elif candidate is Interactable:
		(talk_panel.content as TalkPrompt).target = candidate as Interactable
		talk_panel.refresh()
