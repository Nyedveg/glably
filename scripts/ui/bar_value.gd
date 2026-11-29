class_name BarValue
extends RefCounted
## Animated share of a bar: a smooth fill, a delayed "ghost" showing recent loss, and a flash.

const FILL_SMOOTHING: float = 14.0
## Seconds before the ghost starts to shrink.
const GHOST_DELAY: float = 0.45
## Share of the bar the ghost shrinks per second.
const GHOST_SPEED: float = 0.6
const FLASH_SPEED: float = 2.5

var current: float = 0.0
var maximum: float = 1.0
## Shares of the bar, 0 to 1.
var fill: float = 0.0
var ghost: float = 0.0
## Fades from 1 to 0.
var flash: float = 0.0

var _ghost_wait: float = 0.0
var _has_value: bool = false


## Sets a new value. The first one is applied without animation.
func set_value(new_current: float, new_maximum: float) -> void:
	if new_current < current:
		_ghost_wait = GHOST_DELAY
	current = new_current
	maximum = maxf(new_maximum, 0.001)
	if not _has_value:
		_has_value = true
		fill = ratio()
		ghost = fill


## Share of the maximum.
func ratio() -> float:
	return clampf(current / maximum, 0.0, 1.0)


## Advances the animation. Returns true if something changed.
func process(delta: float) -> bool:
	var old_fill: float = fill
	var old_ghost: float = ghost
	var old_flash: float = flash
	flash = maxf(flash - delta * FLASH_SPEED, 0.0)
	fill = lerpf(fill, ratio(), 1.0 - exp(-FILL_SMOOTHING * delta))
	if _ghost_wait > 0.0:
		_ghost_wait -= delta
	else:
		ghost = move_toward(ghost, fill, GHOST_SPEED * delta)
	ghost = maxf(ghost, fill)
	return not is_equal_approx(old_fill, fill) or not is_equal_approx(old_ghost, ghost) or old_flash != flash


## Returns a value as a whole number for showing: rounded up, so that little health is never 0, but
## never above its shown maximum.
static func whole(value: float, of_maximum: float) -> int:
	return mini(ceili(value), maxi(roundi(of_maximum), 1))
