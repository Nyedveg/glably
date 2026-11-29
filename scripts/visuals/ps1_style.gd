class_name Ps1Style
extends CanvasLayer
## Controls the PS1 look: shader globals, the dither pass and the sun shadow quality.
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

## Found by the settings through this group.
const GROUP: StringName = &"ps1_style"

@onready var _screen: ColorRect = $Screen


func _ready() -> void:
	add_to_group(GROUP)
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
	var material: ShaderMaterial = _screen.material as ShaderMaterial
	material.set_shader_parameter(&"dither_strength", dither)
	material.set_shader_parameter(&"color_bits", color_bits)
