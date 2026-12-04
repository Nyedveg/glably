class_name NetClock
extends RefCounted
## What time it is on another machine, guessed from what it tells: each thing told carries that machine's
## time, and the fastest one so far says how far behind it is here. What it tells is shown [constant DELAY]
## seconds late, so that there is always a later moment to glide to.

## Seconds shown behind: room for what comes late or not at all.
const DELAY: float = 0.1
## Share by which the guess gives way, so that a slower clock is followed.
const DRIFT: float = 0.01
## Without anything for this long after the last moment told, the clock is set anew by the next.
const LOST: float = 0.25

## Seconds here.
var time: float = 0.0
## The latest moment told.
var last: float = -INF
## How far the other's clock is behind the one here, at the fastest way between them.
var _lag: float = INF


func advance(delta: float) -> void:
	time += delta
	_lag += delta * DRIFT


## Something told at [param at] on the other's clock has arrived.
func hear(at: float) -> void:
	var lag: float = time - at
	if moment() > last + LOST:
		_lag = lag
	_lag = minf(_lag, lag)
	last = maxf(last, at)


## The moment of the other's time that is shown now. Before anything was heard it is long ago.
func moment() -> float:
	return time - _lag - DELAY if is_finite(_lag) else -INF
