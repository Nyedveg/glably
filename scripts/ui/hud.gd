class_name Hud
extends CanvasLayer
## Health, armor, gloop, level, allies, buffs, consumables, specials, casting, crosshair, broken shield and
## notices. Only listens. What can be done nearby is shown in the world, see [WorldPrompts].

@export var player: Player

@onready var _vitals: VitalsBar = $Vitals
@onready var _level_bar: LevelBar = $LevelBar
@onready var _buffs: BuffList = $Buffs
@onready var _allies: AllyList = $Allies
@onready var _cast_display: CastDisplay = $CastDisplay
@onready var _slot_bar: SlotBar = $SlotBar
@onready var _crosshair: Crosshair = $Crosshair
@onready var _block_indicator: BlockIndicator = $BlockIndicator
@onready var _notice: NoticeLabel = $Notice
@onready var _downed: DownedDisplay = $Downed
@onready var _emotes: EmoteWheel = $EmoteWheel


func _ready() -> void:
	if player != null:
		_bind_player()


func _bind_player() -> void:
	_vitals.bind(player)
	_level_bar.bind(player.progression)
	_buffs.bind(player)
	_allies.bind(player)
	_cast_display.bind(player)
	_slot_bar.bind(player)
	_crosshair.bind(player.combat)
	_block_indicator.bind(player.block)
	_downed.bind(player)
	_emotes.player = player
	player.revived.connect(_notice.notify.bind("Back up"))
	player.casting.cast_failed.connect(_on_cast_failed)
	player.action.failed.connect(_vitals.flash_gloop)
	player.combat.starved.connect(_vitals.flash_gloop)
	player.movement.motor.wall_jump_failed.connect(_vitals.flash_gloop)
	player.inventory.message.connect(_notice.notify)
	player.progression.level_changed.connect(_on_level_changed)
	player.stats.dodged.connect(_notice.notify.bind("Dodged"))
	player.stats.swallowed.connect(_notice.notify.bind("Warded"))


func _on_cast_failed(_spell: Spell) -> void:
	_vitals.flash_gloop()


func _on_level_changed(level: int) -> void:
	if level > 1:
		_notice.notify("Level %d" % level)
