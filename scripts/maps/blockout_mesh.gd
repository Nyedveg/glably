@tool
class_name BlockoutMesh
extends RefCounted
## Builds subdivided, vertex-coloured meshes for blockout pieces.
##
## Subdivision keeps affine warping and vertex snapping in check on big surfaces. Vertex
## colours darken toward the base and vary a little, like hand-painted vertices.

## Longest edge of a grid cell, in metres.
const CELL: float = 2.0
## Colour at the base, and the height over which it fades to white.
const BASE_TINT: Color = Color(0.62, 0.60, 0.78)
const BASE_HEIGHT: float = 2.5
## Random brightness variation per vertex.
const VARIATION: float = 0.07

var _tool: SurfaceTool = SurfaceTool.new()
var _darken_base: bool


## With [param darken_base], vertices near the local ground are tinted.
func _init(darken_base: bool = true) -> void:
	_darken_base = darken_base
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


## Adds a flat quad with corners in order around its edge, facing [param normal].
func add_quad(normal: Vector3, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var columns: int = maxi(ceili(maxf(a.distance_to(b), d.distance_to(c)) / CELL), 1)
	var rows: int = maxi(ceili(maxf(a.distance_to(d), b.distance_to(c)) / CELL), 1)
	for column: int in columns:
		for row: int in rows:
			var left: float = float(column) / columns
			var right: float = float(column + 1) / columns
			var near: float = float(row) / rows
			var far: float = float(row + 1) / rows
			var p00: Vector3 = _bilinear(a, b, c, d, left, near)
			var p10: Vector3 = _bilinear(a, b, c, d, right, near)
			var p11: Vector3 = _bilinear(a, b, c, d, right, far)
			var p01: Vector3 = _bilinear(a, b, c, d, left, far)
			_add_triangle(normal, p00, p10, p11)
			_add_triangle(normal, p00, p11, p01)


## Adds one triangle facing [param normal], in any order; keep it small (see [constant CELL]).
func add_triangle(normal: Vector3, a: Vector3, b: Vector3, c: Vector3) -> void:
	_add_triangle(normal, a, b, c)


## Finishes the mesh.
func commit(material: Material) -> ArrayMesh:
	var mesh: ArrayMesh = _tool.commit()
	mesh.surface_set_material(0, material)
	return mesh


## Adds a triangle that faces [param normal], whatever order the points are in. Skips
## triangles without area, which appear where a quad ends in a point.
func _add_triangle(normal: Vector3, a: Vector3, b: Vector3, c: Vector3) -> void:
	var area: Vector3 = (b - a).cross(c - a)
	if area.length() < 0.000001:
		return
	# Godot front faces are clockwise.
	var points: Array[Vector3] = [a, b, c]
	if area.dot(normal) > 0.0:
		points = [a, c, b]
	for point: Vector3 in points:
		_tool.set_normal(normal)
		_tool.set_color(_color_at(point))
		_tool.add_vertex(point)


func _color_at(point: Vector3) -> Color:
	var tint: Color = Color.WHITE
	if _darken_base:
		tint = BASE_TINT.lerp(Color.WHITE, clampf(point.y / BASE_HEIGHT, 0.0, 1.0))
	# Seeded by position, so shared corners match and every build looks the same.
	var random: float = float(hash(point.snapped(Vector3.ONE * 0.01)) % 1000) / 1000.0
	var brightness: float = 1.0 - VARIATION * random
	return Color(tint.r * brightness, tint.g * brightness, tint.b * brightness)


static func _bilinear(a: Vector3, b: Vector3, c: Vector3, d: Vector3, x: float, y: float) -> Vector3:
	return a.lerp(b, x).lerp(d.lerp(c, x), y)
