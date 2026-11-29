class_name InputSource
extends Node
## Base class for anything that can drive a player: local devices, tests, the network.


## Returns the input for the given tick. The base class is neutral input.
func sample(tick: int) -> InputFrame:
	var frame: InputFrame = InputFrame.new()
	frame.tick = tick
	return frame
