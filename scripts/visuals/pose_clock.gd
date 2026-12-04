class_name PoseClock
extends RefCounted
## Stop-motion: everything animated shows a new pose [member rate] times a second, all on the same
## frames: bodies and hands, enemies, NPCs, pets, the dummy, idles, doors, lids, statues, ghosts and the
## crystal. Where things are, effects (particles, trails, flashes, flickering lights, numbers) and the
## interface stay smooth. Only looks. An animator asks [method advance] every frame, keeps the time
## that passed, and poses anew with it only when the answer is yes; springs and smoothing underneath
## may run every frame and only be shown on those frames.

## Poses a second, the game's animation rate. 0 poses every frame.
static var rate: float = 12.0

static var _frame: int = -1
static var _left: float = 0.0
static var _is_pose: bool = true


## Returns true if this frame shows a new pose. Every caller in a frame gets the same answer; the first
## one moves the clock on by [param delta].
static func advance(delta: float) -> bool:
	var frame: int = Engine.get_process_frames()
	if frame != _frame:
		_frame = frame
		_left -= delta
		_is_pose = rate <= 0.0 or _left <= 0.0
		if _is_pose and rate > 0.0:
			_left = maxf(_left + 1.0 / rate, 0.0)
	return _is_pose
