class_name VitalsBar
extends Control
## Health as a round blob of jelly left of the hotbar, with armor as hard plates on top of it, and a
## smaller blob of gloop right of the specials. The full health blob is maximum health plus maximum
## armor. Their surfaces slosh when the player moves, and the health blob wobbles when hurt. Where they
## stand comes from [SlotBar].

const BUBBLES: int = 4
## Points of the surface.
const WAVES: int = 7
## Pictures per second. The jelly does not need more.
const REDRAW_RATE: float = 30.0
## Height of a plate.
const PLATE: float = 6.0

@export var slot_bar: SlotBar
@export var health_color: Color = Color(0.94, 0.33, 0.45)
@export var health_light: Color = Color(1.0, 0.52, 0.58)
@export var health_dark: Color = Color(0.74, 0.21, 0.40)
@export var surface_color: Color = Color(1.0, 0.76, 0.78)
@export var armor_color: Color = Color(0.64, 0.72, 0.87)
@export var armor_light: Color = Color(0.86, 0.92, 1.0)
@export var armor_dark: Color = Color(0.32, 0.36, 0.52)
@export var gloop_color: Color = Color(0.42, 0.80, 0.30)
@export var gloop_light: Color = Color(0.68, 0.95, 0.48)
@export var gloop_dark: Color = Color(0.26, 0.58, 0.22)
@export var gloop_surface: Color = Color(0.82, 1.0, 0.70)
@export var ghost_color: Color = Color(1.0, 0.95, 0.75)
@export var outline_color: Color = Color(0.09, 0.07, 0.16)
@export var back_color: Color = Color(0.20, 0.14, 0.28)
@export var flash_color: Color = Color(1.0, 0.35, 0.35)
@export var text_color: Color = Color(1.0, 0.97, 0.96)
@export var faint_color: Color = Color(0.72, 0.68, 0.80)

@export_group("Jelly")
@export var stiffness: float = 120.0
@export var damping: float = 12.0
## Sloshing per m/s of sideways change of speed.
@export var slosh: float = 0.008
## Wobble per share of health lost.
@export var hit_wobble: float = 70.0

var health: BarValue = BarValue.new()
var armor: BarValue = BarValue.new()
var gloop: BarValue = BarValue.new()
var shape: VitalsShape = VitalsShape.new(SlotBar.HEALTH_RADIUS)
var gloop_shape: VitalsShape = VitalsShape.new(SlotBar.GLOOP_RADIUS)

var _player: Player
var _tilt: float = 0.0
var _tilt_speed: float = 0.0
var _bend_speed: float = 0.0
var _last_velocity: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _redraw_left: float = 0.0


## Follows a player and shows the current values.
func bind(player: Player) -> void:
	_player = player
	var stats: Stats = player.stats
	stats.health_changed.connect(_on_changed.bind(health))
	stats.armor_changed.connect(_on_changed.bind(armor))
	stats.gloop_changed.connect(_on_changed.bind(gloop))
	stats.damaged.connect(_on_damaged)
	stats.armor_broken.connect(_on_armor_broken)
	health.set_value(stats.health, stats.total_max_health())
	armor.set_value(stats.armor, stats.total_max_armor())
	gloop.set_value(stats.gloop, stats.total_max_gloop())


## Blinks the gloop blob, when there is not enough to spend.
func flash_gloop() -> void:
	gloop.flash = 1.0


## Share of the blob that is filled with health, and up to where armor reaches.
func health_share() -> float:
	return health.fill * health_portion()


func armor_share() -> float:
	return health_share() + armor.fill * (1.0 - health_portion())


## Share of the blob that full health takes. The rest is for armor.
func health_portion() -> float:
	var armor_maximum: float = armor.maximum if has_armor() else 0.0
	return health.maximum / (health.maximum + armor_maximum)


## Returns true if anything worn gives armor.
func has_armor() -> bool:
	return armor.maximum >= 1.0


func _process(delta: float) -> void:
	_age += delta
	for value: BarValue in [health, armor, gloop]:
		value.process(delta)
	_update_jelly(minf(delta, 1.0 / 30.0))
	if slot_bar != null:
		shape.center = slot_bar.health_center()
		gloop_shape.center = slot_bar.gloop_center()
	_redraw_left -= delta
	if _redraw_left <= 0.0:
		_redraw_left = 1.0 / REDRAW_RATE
		queue_redraw()


## The number can change while the bar stays full.
func _on_changed(current: float, maximum: float, value: BarValue) -> void:
	value.set_value(current, maximum)


func _on_damaged(amount: float, _type: DamageType.Kind, _is_critical: bool) -> void:
	_bend_speed += hit_wobble * minf(amount / health.maximum, 0.4)


func _on_armor_broken() -> void:
	armor.flash = 1.0


## Springs: the surface follows sideways movement on the screen, the health blob follows hits.
func _update_jelly(step: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if _player != null and camera != null:
		var change: Vector3 = _player.velocity - _last_velocity
		_last_velocity = _player.velocity
		_tilt_speed += change.dot(camera.global_basis.x) * slosh * stiffness * 0.1
	_tilt_speed += (-_tilt * stiffness - _tilt_speed * damping) * step
	_tilt = clampf(_tilt + _tilt_speed * step, -0.06, 0.06)
	_bend_speed += (-shape.bend * stiffness * 2.0 - _bend_speed * damping) * step
	shape.bend = clampf(shape.bend + _bend_speed * step, -5.0, 5.0)


func _draw() -> void:
	_draw_health()
	_draw_gloop()
	_draw_numbers()


func _draw_health() -> void:
	_draw_back(shape, back_color)
	var level: float = health_share()
	var ghost: float = health.ghost * health_portion()
	if ghost > level + 0.004:
		_fill(shape.part(-1.0, 1.0, maxf(level - 0.05, 0.0), [ghost]), ghost_color)
	if level > 0.004:
		_draw_jelly(shape, level, health_color, health_dark, health_light, surface_color)
		_draw_bubbles(level)
	_draw_armor(level)


func _draw_gloop() -> void:
	_draw_back(gloop_shape, back_color.lerp(flash_color, gloop.flash))
	if gloop.ghost > gloop.fill + 0.004:
		_fill(gloop_shape.part(-1.0, 1.0, maxf(gloop.fill - 0.05, 0.0), [gloop.ghost]), ghost_color)
	if gloop.fill > 0.004:
		_draw_jelly(gloop_shape, gloop.fill, gloop_color, gloop_dark, gloop_light, gloop_surface)


## Outline and the empty inside.
func _draw_back(blob: VitalsShape, color: Color) -> void:
	_fill(blob.part(-1.0, 1.0, 0.0, [1.0], 2.0), outline_color)
	_fill(blob.part(-1.0, 1.0, 0.0, [1.0]), color)


## Jelly up to a level, with a darker side, a light on the other and its sloshing surface.
func _draw_jelly(blob: VitalsShape, level: float, color: Color, dark: Color, light: Color, top: Color) -> void:
	_fill(blob.part(-1.0, 1.0, 0.0, surface(level, -1.0, 1.0)), color)
	_fill(blob.part(0.5, 1.0, 0.0, surface(level, 0.5, 1.0)), dark)
	if level > 0.25:
		_fill(blob.part(-0.78, -0.5, level * 0.35, [level * 0.85]), light)
	draw_polyline(_surface_line(blob, level), top, 1.0)


## Bubbles that rise in the health.
func _draw_bubbles(level: float) -> void:
	for i: int in BUBBLES:
		var up: float = fposmod(_age * (0.05 + i * 0.013) + i * 0.37, 1.0)
		if up < level - 0.06 and up > 0.06:
			var at: Vector2 = shape.point(sin(_age * 0.9 + i * 2.4) * 0.35 + 0.05, up).floor()
			draw_rect(Rect2(at - Vector2.ONE, Vector2.ONE * (1.0 + i % 2)), Color(health_light, 0.8))


## Hard plates on the jelly. They lie flat, whatever is below them.
func _draw_armor(level: float) -> void:
	if not has_armor():
		return
	var top: float = armor_share()
	var ghost: float = level + armor.ghost * (1.0 - health_portion())
	if ghost > top + 0.004:
		_fill(shape.part(-1.0, 1.0, top, [minf(ghost, 1.0)]), ghost_color)
	var plate: float = PLATE / shape.height()
	var inside: float = 1.0 / shape.height()
	var up: float = level
	while up < top - 0.002:
		var end: float = minf(up + plate, top)
		_fill(shape.part(-1.0, 1.0, up, [end]), armor_dark)
		if end - up > inside * 3.0:
			_fill(shape.part(-0.9, 0.9, up + inside, [end - inside]), armor_color.lerp(Color.WHITE, armor.flash))
		up = end
	if armor.flash > 0.0:
		draw_polyline(_surface_line(shape, level), Color(armor_light, armor.flash), 2.0)


func _draw_numbers() -> void:
	var middle: Vector2 = shape.center
	var current: String = str(BarValue.whole(health.current, health.maximum))
	PixelFont.draw_outlined(self, (middle + Vector2(-PixelFont.width_of(current, PixelFont.SIZE * 2) * 0.5, 4.0)).floor(), current, text_color, outline_color, PixelFont.SIZE * 2)
	var maximum: String = "/%d" % roundi(health.maximum)
	PixelFont.draw_outlined(self, (middle + Vector2(-PixelFont.width_of(maximum) * 0.5, 13.0)).floor(), maximum, faint_color, outline_color)
	var amount: String = str(BarValue.whole(gloop.current, gloop.maximum))
	PixelFont.draw_outlined(self, (gloop_shape.center + Vector2(-PixelFont.width_of(amount) * 0.5, 4.0)).floor(), amount, gloop_light, outline_color)
	if not has_armor():
		return
	# Armor beside the health blob, with the time until it grows again under it.
	var end: Vector2 = (middle + Vector2(-shape.radius - 4.0, 3.0)).floor()
	var text: String = str(BarValue.whole(armor.current, armor.maximum))
	PixelFont.draw_outlined(self, end - Vector2(PixelFont.width_of(text), 0.0), text, armor_light, outline_color)
	StatIcon.draw_in(self, &"max_armor", end - Vector2(PixelFont.width_of(text) + 9.0, 7.0), armor_color)
	var waits: bool = _player != null and _player.stats.is_in_combat() and armor.ratio() < 1.0
	if waits:
		var left: float = 1.0 - _player.stats.combat_left / maxf(_player.stats.combat_time, 0.01)
		draw_rect(Rect2(end + Vector2(-18.0, 3.0), Vector2(18.0 * left, 1.0)), armor_color)


## Draws a part of a blob. Slivers at the round ends have points too close together to be drawn.
func _fill(points: PackedVector2Array, color: Color) -> void:
	var kept: PackedVector2Array = []
	for point: Vector2 in points:
		if kept.is_empty() or kept[-1].distance_squared_to(point) > 0.01:
			kept.append(point)
	if kept.size() > 2 and kept[0].distance_squared_to(kept[-1]) <= 0.01:
		kept.remove_at(kept.size() - 1)
	var area: float = 0.0
	for i: int in kept.size():
		area += kept[i].cross(kept[(i + 1) % kept.size()])
	if kept.size() >= 3 and absf(area) > 1.0:
		draw_colored_polygon(kept, color)


## Returns the heights of the sloshing surface between two positions across the blob.
func surface(level: float, left: float, right: float) -> PackedFloat32Array:
	var heights: PackedFloat32Array = []
	# Calm where it has no room to move.
	var room: float = minf(minf(level, 1.0 - level) * 6.0, 1.0)
	for i: int in WAVES:
		var across: float = lerpf(left, right, i / (WAVES - 1.0))
		var ripple: float = sin(across * 4.0 + _age * 4.0) * 0.006
		heights.append(clampf(level + (_tilt * 1.5 * across + ripple) * room, 0.0, 1.0))
	return heights


func _surface_line(blob: VitalsShape, level: float) -> PackedVector2Array:
	var line: PackedVector2Array = []
	var heights: PackedFloat32Array = surface(level, -1.0, 1.0)
	for i: int in WAVES:
		line.append(blob.point(lerpf(-1.0, 1.0, i / (WAVES - 1.0)), heights[i]))
	return line
