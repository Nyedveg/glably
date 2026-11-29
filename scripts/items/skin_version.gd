class_name SkinVersion
extends Resource
## One look of an [ArtifactSkin].

enum Style {
	## Islands, like a map.
	ISLANDS,
	## Stripes that run into each other.
	STRIPES,
	## Cells with dark gaps.
	CELLS,
}

## Shown in the tooltip, except for the normal version.
@export var title: String = ""
## How often it is rolled, relative to the others.
@export var weight: float = 1.0

@export_group("Looks")
@export var style: Style = Style.ISLANDS
@export var color_a: Color = Color(0.3, 0.3, 0.4)
@export var color_b: Color = Color(0.6, 0.6, 0.7)
@export var color_c: Color = Color(0.9, 0.9, 1.0)
## Details per metre.
@export var density: float = 6.0
## Light of the brightest colour.
@export_range(0.0, 1.0, 0.05) var glow: float = 0.0
## How fast the pattern moves. 0 for still.
@export var flow: float = 0.0
