class_name VitalsShape
extends RefCounted
## A round blob of jelly that a bar is cut from. Positions in it are [code]across[/code] (-1 left edge,
## 1 right edge of the blob at that height) and [code]up[/code] (0 bottom, 1 top).

## Heights at which the outline has a corner.
const CORNERS: Array[float] = [0.015, 0.04, 0.08, 0.13, 0.2, 0.28, 0.37, 0.46, 0.54, 0.63, 0.72, 0.8, 0.87, 0.92, 0.96, 0.985]

var center: Vector2 = Vector2.ZERO
var radius: float = 20.0
## Bends the blob to the side, in pixels at the top. Changes all the time.
var bend: float = 0.0


func _init(new_radius: float = 20.0) -> void:
	radius = new_radius


## Height of the blob in pixels.
func height() -> float:
	return radius * 2.0


## Returns a point of the blob. [param grow] makes it larger all around.
func point(across: float, up: float, grow: float = 0.0) -> Vector2:
	var high: float = clampf(up, 0.0, 1.0)
	var middle: float = center.x + bend * high * high
	return Vector2(middle + across * half_width(high, grow), center.y + (radius + grow) * (1.0 - 2.0 * high))


func half_width(up: float, grow: float = 0.0) -> float:
	var from_middle: float = clampf(up, 0.0, 1.0) * 2.0 - 1.0
	return (radius + grow) * sqrt(maxf(1.0 - from_middle * from_middle, 0.0))


## Returns the outline of a part with a flat bottom. [param surface] holds the heights of its upper edge,
## from left to right. One height makes it flat.
func part(left: float, right: float, floor_up: float, surface: PackedFloat32Array, grow: float = 0.0) -> PackedVector2Array:
	var points: PackedVector2Array = [point(left, floor_up, grow)]
	var last: int = surface.size() - 1
	for corner: float in CORNERS:
		if corner > floor_up and corner < surface[0]:
			points.append(point(left, corner, grow))
	for i: int in surface.size():
		points.append(point(lerpf(left, right, float(i) / last) if last > 0 else left, surface[i], grow))
	if last == 0:
		points.append(point(right, surface[0], grow))
	for i: int in range(CORNERS.size() - 1, -1, -1):
		if CORNERS[i] > floor_up and CORNERS[i] < surface[last]:
			points.append(point(right, CORNERS[i], grow))
	points.append(point(right, floor_up, grow))
	return points
