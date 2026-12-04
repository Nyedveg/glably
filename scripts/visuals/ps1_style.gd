class_name Ps1Style
extends CanvasLayer
## Controls the PS1 look: shader globals, the dither pass, the sun shadow quality and the pixel
## outlines (a quad covering the screen, see outline.gdshader).
##
## Sits below the HUD, so text and bars are not dithered. All values can be changed while the
## game runs.

## Vertex snapping. 0 is off, 1 snaps to pixels, higher is coarser.
@export_range(0.0, 4.0, 0.1) var wobble: float = 1.0:
	set(value):
		wobble = value
		_apply()
## How much procedural texels warp with perspective.
@export_range(0.0, 1.0, 0.05) var affine: float = 0.6:
	set(value):
		affine = value
		_apply()
## Strength of procedural texels.
@export_range(0.0, 1.0, 0.05) var texel: float = 1.0:
	set(value):
		texel = value
		_apply()
## Strength of the ordered dither.
@export_range(0.0, 1.0, 0.05) var dither: float = 1.0:
	set(value):
		dither = value
		_apply()
## Bits per colour channel.
@export_range(2, 8) var color_bits: int = 5:
	set(value):
		color_bits = value
		_apply()
## Size of the sun's shadow map. Small is blocky.
@export_enum("512:512", "1024:1024", "2048:2048", "4096:4096") var shadow_size: int = 1024:
	set(value):
		shadow_size = value
		_apply()

## Pixel outlines round things and on their creases.
@export var outlines: bool = true:
	set(value):
		outlines = value
		_apply()

## Found by the settings through this group.
const GROUP: StringName = &"ps1_style"
const OUTLINE: Material = preload("res://resources/materials/outline.tres")
## The outline round see-through bodies (slimes), the next pass of their materials.
const HULL: Material = preload("res://resources/materials/outline_hull.tres")
const HULL_STRENGTH: float = 0.8

var _outlines: MeshInstance3D

@onready var _screen: ColorRect = $Screen


func _ready() -> void:
	add_to_group(GROUP)
	# A quad the shader stretches over the screen; never culled, never shadowed.
	_outlines = MeshInstance3D.new()
	_outlines.name = "Outlines"
	_outlines.mesh = QuadMesh.new()
	# Its own copy: its fade follows this map's fog.
	_outlines.material_override = OUTLINE.duplicate()
	_outlines.extra_cull_margin = 16384.0
	_outlines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_outlines)
	get_viewport().size_changed.connect(_apply)
	_apply()


func _apply() -> void:
	if not is_node_ready():
		return
	var size: Vector2 = get_viewport().get_visible_rect().size
	var grid: Vector2 = size / wobble if wobble > 0.0 else Vector2.ZERO
	RenderingServer.global_shader_parameter_set(&"ps1_snap_resolution", grid)
	RenderingServer.global_shader_parameter_set(&"ps1_affine", affine)
	RenderingServer.global_shader_parameter_set(&"ps1_texel", texel)
	RenderingServer.directional_shadow_atlas_set_size(shadow_size, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
	_outlines.visible = outlines
	(HULL as ShaderMaterial).set_shader_parameter(&"strength", HULL_STRENGTH if outlines else 0.0)
	# Outlines fade with the map's fog: from half its end to its end.
	var environment: Environment = get_viewport().find_world_3d().environment
	var fog_end: float = environment.fog_depth_end if environment != null and environment.fog_enabled else 80.0
	(_outlines.material_override as ShaderMaterial).set_shader_parameter(&"fade_start", fog_end * 0.5)
	(_outlines.material_override as ShaderMaterial).set_shader_parameter(&"fade_end", fog_end)
	var material: ShaderMaterial = _screen.material as ShaderMaterial
	material.set_shader_parameter(&"dither_strength", dither)
	material.set_shader_parameter(&"color_bits", color_bits)
