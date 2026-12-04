class_name MerchantDialogue
extends CanvasLayer
## Talking to a merchant: a box with its portrait, the top half of it filmed live, its greeting and a choice
## for each of its trades: Barter opens its fixed swaps beside the inventory, if it has any, Combine its box
## for six pieces of gear, Melt and Temper the Blacksmith's boxes (see [MerchantPanel]). While it is open
## the mouse is free and the game takes no controls. Escape or the cross closes it.

const SIZE: Vector2 = Vector2(300.0, 88.0)
const PORTRAIT: int = 72
const PADDING: float = 8.0
const BUTTON_SIZE: Vector2 = Vector2(64.0, 18.0)
const CROSS_SIZE: float = 9.0
## Above the bottom of the screen, clear of the HUD.
const BOTTOM: float = 52.0
const CHOICES: Dictionary[MerchantPanel.Mode, String] = {
	MerchantPanel.Mode.BARTER: "Barter", MerchantPanel.Mode.COMBINE: "Combine", MerchantPanel.Mode.MELT: "Melt", MerchantPanel.Mode.TEMPER: "Temper",
}
## How far in front of its face the portrait is filmed from, and how far above the face the camera
## stands and looks, level.
const FILM_DISTANCE: float = 1.25
const FILM_LIFT: float = 0.1

@export var player: Player
@export var camera: FollowCamera
@export var inventory_screen: InventoryScreen
@export var back_color: Color = Color(0.12, 0.10, 0.21, 0.97)
@export var line_color: Color = Color(0.36, 0.33, 0.54)
@export var button_color: Color = Color(0.22, 0.20, 0.36)
@export var lit_color: Color = Color(0.36, 0.40, 0.66)
@export var text_color: Color = Color(0.95, 0.96, 1.0)
@export var faint_color: Color = Color(0.62, 0.62, 0.80)

## Who is talked to, or null.
var merchant: Merchant
## The choice under the mouse or picked with the keys.
var selected: int = 0

var _box: Control = Control.new()
var _view: SubViewport = SubViewport.new()
var _eye: Camera3D = Camera3D.new()


func _ready() -> void:
	visible = false
	_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_box.draw.connect(_draw_box)
	_box.gui_input.connect(_on_gui_input)
	add_child(_box)
	_view.size = Vector2i.ONE * PORTRAIT
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_eye.fov = 40.0
	# Not the own character, who stands right in front of it, nor names and items floating around.
	_eye.cull_mask = VisualLayers.WORLD | VisualLayers.OTHER
	_view.add_child(_eye)
	add_child(_view)
	if player != null:
		player.interactor.interacted.connect(_on_interacted)


## Starts talking to a merchant. Not in the middle of a trade between players.
func open(new_merchant: Merchant) -> void:
	if player.trading.session != null or (inventory_screen != null and inventory_screen.is_open):
		return
	merchant = new_merchant
	selected = 0
	visible = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_film()
	ClassSelect.set_controls(player, camera, false)


func close() -> void:
	if not visible:
		return
	visible = false
	merchant = null
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	ClassSelect.set_controls(player, camera, true)


## The trades of whoever is talked to, in the order of their buttons.
func modes() -> Array[MerchantPanel.Mode]:
	var found: Array[MerchantPanel.Mode] = []
	if merchant != null and not merchant.offers.is_empty():
		found.append(MerchantPanel.Mode.BARTER)
	if merchant != null and merchant.trade_up_pool != null:
		found.append(MerchantPanel.Mode.COMBINE)
	if merchant != null and merchant.smiths:
		found.append(MerchantPanel.Mode.MELT)
		found.append(MerchantPanel.Mode.TEMPER)
	return found


## Takes a choice of [method modes]: the talk ends and that trade opens beside the inventory.
func choose(index: int) -> void:
	var talked: Merchant = merchant
	var offered: Array[MerchantPanel.Mode] = modes()
	close()
	if inventory_screen != null and talked != null and index < offered.size():
		inventory_screen.open_merchant(talked, offered[index])


## Area of the box on the screen.
func box_rect() -> Rect2:
	var screen: Vector2 = _box.size
	return Rect2(Vector2((screen.x - SIZE.x) * 0.5, screen.y - SIZE.y - BOTTOM).floor(), SIZE)


## Area of the portrait.
func portrait_rect() -> Rect2:
	return Rect2(box_rect().position + Vector2.ONE * PADDING, Vector2.ONE * PORTRAIT)


## The button of a choice.
func choice_rect(index: int) -> Rect2:
	var box: Rect2 = box_rect()
	var right: float = box.end.x - PADDING - (modes().size() - index) * (BUTTON_SIZE.x + 6.0) + 6.0
	return Rect2(Vector2(right, box.end.y - PADDING - BUTTON_SIZE.y), BUTTON_SIZE)


## The cross that closes it.
func cross_rect() -> Rect2:
	var box: Rect2 = box_rect()
	return Rect2(Vector2(box.end.x - CROSS_SIZE - 4.0, box.position.y + 4.0), Vector2.ONE * CROSS_SIZE)


func _process(_delta: float) -> void:
	if not visible:
		return
	if not is_instance_valid(merchant) or not merchant.is_near(player):
		close()
		return
	_film()
	_box.queue_redraw()


## Puts the portrait's camera in front of the merchant's face.
func _film() -> void:
	var face: Node3D = merchant.face if merchant.face != null else merchant
	var front: Vector3 = face.global_basis.z
	front.y = 0.0
	front = front.normalized() if not front.is_zero_approx() else Vector3.BACK
	_eye.global_position = face.global_position + front * FILM_DISTANCE + Vector3.UP * FILM_LIFT
	_eye.look_at(face.global_position + Vector3.UP * FILM_LIFT)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var key: InputEventKey = event as InputEventKey
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"menu"):
		close()
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_right"):
		selected = posmod(selected + (1 if event.is_action_pressed(&"ui_right") else -1), maxi(modes().size(), 1))
	# Space also counts as accept, but a stray jump must not choose.
	elif event.is_action_pressed(&"ui_accept") and (key == null or key.keycode != KEY_SPACE):
		choose(selected)
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()


func _on_gui_input(event: InputEvent) -> void:
	var mouse: InputEventMouse = event as InputEventMouse
	if mouse == null:
		return
	for i: int in modes().size():
		if choice_rect(i).has_point(mouse.position):
			selected = i
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		if cross_rect().has_point(click.position):
			close()
		for i: int in modes().size():
			if choice_rect(i).has_point(click.position):
				choose(i)
				break
	_box.accept_event()


func _on_interacted(target: Interactable) -> void:
	if target is Merchant:
		open(target as Merchant)


func _draw_box() -> void:
	if merchant == null:
		return
	var box: Rect2 = box_rect()
	_box.draw_rect(box, back_color)
	_box.draw_rect(box, line_color, false, 1.0)
	var portrait: Rect2 = portrait_rect()
	_box.draw_texture_rect(_view.get_texture(), portrait, false)
	_box.draw_rect(portrait, line_color, false, 1.0)
	var left: float = portrait.end.x + PADDING
	var y: float = box.position.y + PADDING + 8.0
	PixelFont.draw(_box, Vector2(left, y), merchant.display_name, ItemCardView.HEADING)
	y += 12.0
	for line: String in PixelFont.wrap(merchant.greeting, box.end.x - PADDING - left):
		PixelFont.draw(_box, Vector2(left, y), line, faint_color)
		y += PixelFont.LINE
	for i: int in modes().size():
		var area: Rect2 = choice_rect(i)
		_box.draw_rect(area, lit_color if i == selected else button_color)
		_box.draw_rect(area, line_color, false, 1.0)
		PixelFont.draw_centered(_box, area.position + Vector2(area.size.x * 0.5, 12.0), CHOICES[modes()[i]], text_color)
	var cross: Rect2 = cross_rect()
	_box.draw_line(cross.position, cross.end, faint_color, 1.0)
	_box.draw_line(Vector2(cross.end.x, cross.position.y), Vector2(cross.position.x, cross.end.y), faint_color, 1.0)
