class_name DebugOverlay
extends CanvasLayer
## Text readout of the movement simulation and the input history. Off until F4.

const HISTORY_SECONDS: float = 1.0
const HISTORY_LINES: int = 6

@export var player: Player

@onready var _label: Label = $Label


func _ready() -> void:
	_label.add_theme_font_override(&"font", PixelFont.font())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_toggle_overlay"):
		visible = not visible


func _process(_delta: float) -> void:
	if visible and player != null:
		_label.text = _describe()


func _describe() -> String:
	var motor: MovementMotor = player.movement.motor
	var lines: PackedStringArray = [
		"%s, state: %s%s%s" % [player.character_class.display_name, player.movement.current,
			"  (crouched)" if motor.crouch.crouched else "", "  (blocking)" if player.block.is_blocking else ""],
		"speed: %.1f   vertical: %.1f" % [motor.horizontal_velocity().length(), player.velocity.y],
		"attack: %s%s" % [
			player.combat.current.display_name if player.combat.current != null else "-",
			"   primed: " + player.combat.primed.display_name if player.combat.primed != null else ""],
		"floor: %s   angle: %.0f°" % ["yes" if motor.on_floor else "no", motor.floor_angle()],
		"position: %.1f, %.1f, %.1f" % [player.position.x, player.position.y, player.position.z],
		"",
		"F1 damage   F2 gloop   F3 reset   F4 hide",
		"F5 class   F6 level up   F7 highest level",
		"F8 all oozes   F9 creative menu",
		"",
		"inputs:",
	]
	var history: Array[InputRecord] = player.input_buffer.get_history(HISTORY_SECONDS)
	for record: InputRecord in history.slice(-HISTORY_LINES):
		lines.append("  " + _describe_record(record))
	return "\n".join(lines)


func _describe_record(record: InputRecord) -> String:
	var direction: String = InputRecord.Direction.find_key(record.direction)
	if record.action == InputActions.DIRECTION:
		return "%.2f  %s" % [record.time, direction.to_lower()]
	return "%.2f  %s %s [%s]" % [
		record.time, record.action, "down" if record.pressed else "up", direction.to_lower()]
