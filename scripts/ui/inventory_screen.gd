class_name InventoryScreen
extends CanvasLayer
## Opens and closes the inventory: its panel, with the equipment around a view of the character,
## slides in from the right. The camera stays where it is. While open the mouse is free, and looking,
## attacking, casting and picking up are off. Moving and jumping still work, and the equip button (Q)
## drops the item under the mouse. Opens by itself for a trade, and with a merchant's offers when one
## is talked to; closing it ends the trade.

@export var player: Player
@export var camera: FollowCamera
## Moves aside for the menu.
@export var slot_bar: SlotBar
## Seconds to slide in or out.
@export var slide_time: float = 0.18
## Heard on opening, and lower on closing.
@export var sound: ChipSound = preload("res://resources/sounds/bag.tres")
@export var close_pitch: float = 0.8

var is_open: bool = false

var _progress: float = 0.0

@onready var _panel: InventoryPanel = $Panel
@onready var _trade: TradePanel = $Trade
@onready var _merchant: MerchantPanel = $Merchant


func _ready() -> void:
	visible = false
	_trade.visible = false
	_merchant.visible = false
	if player != null:
		_panel.bind(player)
		_trade.bind(player)
		_merchant.bind(player)
		player.trading.session_changed.connect(_on_session_changed)
		player.interactor.interacted.connect(_on_interacted)


func _process(delta: float) -> void:
	if not visible:
		return
	_progress = move_toward(_progress, 1.0 if is_open else 0.0, delta / slide_time)
	_panel.openness = 1.0 - pow(1.0 - _progress, 3.0)
	if slot_bar != null:
		slot_bar.covered = InventoryPanel.PANEL_SIZE.x * _panel.openness
	if not is_open and is_zero_approx(_progress):
		visible = false
		_panel.view.set_shown(false)
	# Walking away ends the talk.
	if _merchant.is_shown() and not _merchant.merchant.is_near(player):
		_merchant.show_merchant(null)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"inventory"):
		set_open(not is_open)
		get_viewport().set_input_as_handled()
	elif is_open and event is InputEventKey and event.is_pressed() and (event as InputEventKey).keycode == KEY_ESCAPE:
		set_open(false)
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(InputActions.EQUIP) and _panel.drop_hovered():
		get_viewport().set_input_as_handled()


## Opens or closes the inventory. Cannot be opened in the middle of casting, because that
## would let go of the cast button.
func set_open(open: bool) -> void:
	if open == is_open or (open and player.casting.is_casting):
		return
	is_open = open
	sound.play_flat(self, 1.0 if open else close_pitch)
	if not open and player.trading.session != null:
		player.queue_trade(TradeCommand.cancel())
	if not open:
		_merchant.show_merchant(null)
	_panel.cancel_drag()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP if open else Control.MOUSE_FILTER_IGNORE
	if open:
		visible = true
		_panel.view.set_shown(true)
	var source: LocalInputSource = player.input_source as LocalInputSource
	if source != null:
		source.actions_enabled = not open
	if camera != null:
		camera.look_enabled = not open
		camera.grab_mouse(not open)


## Opens the inventory with a merchant's offers beside it.
func open_merchant(merchant: Merchant) -> void:
	if player.trading.session != null:
		return
	set_open(true)
	if is_open:
		_merchant.show_merchant(merchant)


func _on_interacted(target: Interactable) -> void:
	if target is Merchant:
		open_merchant(target as Merchant)


## A trade needs the inventory. It stays open afterwards, to look at what one got.
func _on_session_changed(session: TradeSession) -> void:
	if session == null:
		return
	_merchant.show_merchant(null)
	set_open(true)
