class_name AuraVisual
extends EffectVisual
## A faint ring round the reach of an [AuraEffect], while someone else stands in it.

## Above the feet.
@export var height: float = 0.08
@export var ring: MeshInstance3D


func _process(_delta: float) -> void:
	var aura: AuraEffect = effect as AuraEffect
	visible = aura.has_company and not player.is_gone and not player.stats.is_dead()
	if not visible:
		return
	global_position = player.get_global_transform_interpolated().origin + Vector3.UP * height
	var reach: float = aura.current_reach()
	ring.scale = Vector3(reach, 1.0, reach)
