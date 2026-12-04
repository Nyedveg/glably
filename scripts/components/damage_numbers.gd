class_name DamageNumbers
extends Node
## Shows a number whenever its sibling [Stats] takes damage, and a word when it dodges or gets a
## status. While hits keep coming without a pause of [member quiet_time], their sum stands above the
## body and the single numbers fly off from on top of it. Put it next to the Stats of anything that can
## be hit.

const DODGE_COLOR: Color = Color(0.72, 0.95, 1.0)
const BUFF_COLOR: Color = Color(0.70, 0.95, 0.55)
const DEBUFF_COLOR: Color = Color(1.0, 0.62, 0.55)
const TOTAL_COLOR: Color = Color(1.0, 0.92, 0.62)
## Pixel font size, see [constant DamageNumber.NORMAL_SIZE].
const TOTAL_SIZE: int = 16
## Seconds the sum takes to fade once the hits have stopped.
const TOTAL_FADE: float = 0.3
## How much larger the sum is right after a hit.
const TOTAL_POP: float = 0.35
## The single numbers start this far above the sum.
const ABOVE_TOTAL: float = 0.35

@export var height: float = 1.7
## Small amounts, like damage over time, are collected for this long.
@export var collect_time: float = 0.4
## Hits with no longer pause than this between them add up.
@export var quiet_time: float = 1.0

## The sum of the hits since the last pause, and how many there were.
var total: float = 0.0
var hits: int = 0

var _collected: Dictionary[DamageType.Kind, float] = {}
var _wait: float = 0.0
## Seconds left until the sum fades; below 0 it is fading.
var _quiet: float = 0.0
var _pop: float = 0.0
var _total_label: DamageNumber


func _ready() -> void:
	var stats: Stats = Stats.find_in(get_parent())
	stats.damaged.connect(_on_damaged)
	stats.dodged.connect(_on_dodged)
	stats.swallowed.connect(_on_swallowed)
	var statuses: Statuses = Statuses.find_in(get_parent())
	if statuses != null:
		statuses.started.connect(_on_status_started)
	# Woken by what it shows; most bodies are never hit.
	set_process(false)


func _process(delta: float) -> void:
	if not _collected.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			for type: DamageType.Kind in _collected:
				_show(_collected[type], type, false)
			_collected.clear()
	if hits == 0:
		set_process(not _collected.is_empty())
		return
	_quiet -= delta
	if _quiet <= -TOTAL_FADE:
		total = 0.0
		hits = 0
		if _total_label != null:
			_total_label.visible = false
		return
	if _total_label != null and _total_label.visible:
		_pop = maxf(_pop - delta * 6.0, 0.0)
		_total_label.screen_scale = 1.0 + TOTAL_POP * _pop
		_total_label.modulate.a = clampf(1.0 + _quiet / TOTAL_FADE, 0.0, 1.0)
		_total_label.outline_modulate.a = _total_label.modulate.a


## Returns the sum shown above the body, or null while there is none.
func total_label() -> DamageNumber:
	return _total_label if _total_label != null and _total_label.visible else null


func _on_damaged(amount: float, type: DamageType.Kind, is_critical: bool) -> void:
	set_process(true)
	_add_to_total(amount)
	if amount >= 1.0 or is_critical:
		_show(amount, type, is_critical)
		return
	if _collected.is_empty():
		_wait = collect_time
	_collected[type] = _collected.get(type, 0.0) + amount


func _add_to_total(amount: float) -> void:
	total += amount
	hits += 1
	_quiet = quiet_time
	if hits < 2:
		return
	if _total_label == null:
		_total_label = _make_label()
		get_parent().add_child(_total_label)
		_total_label.position = Vector3.UP * height
	_total_label.text = str(roundi(total))
	_total_label.visible = true
	_total_label.modulate.a = 1.0
	_total_label.outline_modulate.a = 1.0
	_pop = 1.0


func _make_label() -> DamageNumber:
	var label: DamageNumber = DamageNumber.new()
	label.floats = false
	label.modulate = TOTAL_COLOR
	label.font_size = TOTAL_SIZE
	return label


func _on_dodged() -> void:
	set_process(true)
	_show_word("Dodge", DODGE_COLOR)


func _on_swallowed() -> void:
	set_process(true)
	_show_word("Warded", BUFF_COLOR)


func _on_status_started(status: StatusData) -> void:
	if status.is_quiet:
		return
	set_process(true)
	_show_word(status.display_name, BUFF_COLOR if status.is_good else DEBUFF_COLOR)


func _show_word(text: String, color: Color) -> void:
	DamageNumber.spawn_text(get_parent().get_parent(), _place(), text, color)


func _show(amount: float, type: DamageType.Kind, is_critical: bool) -> void:
	DamageNumber.spawn(get_parent().get_parent(), _place(), amount, type, is_critical)


## Where single numbers start: above the sum while it shows.
func _place() -> Vector3:
	var above: float = ABOVE_TOTAL if total_label() != null else 0.0
	return (get_parent() as Node3D).global_position + Vector3.UP * (height + above)
