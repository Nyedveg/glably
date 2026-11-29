class_name Crosshair
extends Control
## Shown while zooming, with a ranged weapon, or with a primed attack.

@export var color: Color = Color(1.0, 1.0, 1.0, 0.9)
@export var outline: Color = Color(0.1, 0.09, 0.2, 0.8)
@export var gap: float = 3.0
@export var length: float = 4.0
## Extra gap when not zooming.
@export var loose_gap: float = 3.0

var _combat: CombatController
var _spread: float = 0.0


## Follows a [CombatController].
func bind(combat: CombatController) -> void:
	_combat = combat


func _process(delta: float) -> void:
	if _combat == null:
		return
	var weapon: WeaponData = _combat.weapon_in(_combat.main_hand())
	var is_ranged: bool = weapon != null and weapon.style == WeaponData.Style.RANGED
	# Not while a menu has the mouse, like the inventory.
	var camera: FollowCamera = get_viewport().get_camera_3d() as FollowCamera
	var in_menu: bool = camera != null and not camera.look_enabled
	visible = (_combat.is_zooming or is_ranged or _combat.primed != null) and not in_menu
	_spread = lerpf(_spread, 0.0 if _combat.is_zooming else loose_gap, 1.0 - exp(-14.0 * delta))
	queue_redraw()


func _draw() -> void:
	var center: Vector2 = (size * 0.5).floor()
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var start: Vector2 = center + direction * (gap + roundf(_spread))
		draw_line(start - direction, start + direction * (length + 1.0), outline, 3.0)
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var start: Vector2 = center + direction * (gap + roundf(_spread))
		draw_line(start, start + direction * length, color, 1.0)
