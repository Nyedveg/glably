class_name TeleportDoor
extends Interactable
## A portal to another map: a swirling mass with its name above it, and for a dungeon its challenge, a
## tier letter in the tier's colour with the levels it is meant for. Using it saves the character and
## goes there with it (see [Travel] and [GameShell]). It needs the interact key, so nobody walks
## through by accident.

## The map it leads to.
@export_file("*.tscn") var destination: String = ""
## Written above it.
@export var sign_text: String = ""
## The colour of its swirl and light.
@export var color: Color = Color(0.62, 0.32, 1.0)
## The challenge of where it leads, as a tier rank (0 is F); -1 for none, like the estate.
@export var challenge: int = -1
## The levels that challenge is meant for.
@export var levels: Vector2i = Vector2i.ZERO


func _ready() -> void:
	super()
	var label: Label3D = get_node_or_null("Sign") as Label3D
	if label != null:
		label.text = sign_text
	var swirl: GeometryInstance3D = get_node_or_null("Swirl") as GeometryInstance3D
	if swirl != null:
		swirl.set_instance_shader_parameter(&"swirl_color", color)
	var light: OmniLight3D = get_node_or_null("Light") as OmniLight3D
	if light != null:
		light.light_color = color.lerp(Color.WHITE, 0.3)
	var rating: Label3D = get_node_or_null("Rating") as Label3D
	if rating != null:
		rating.visible = challenge >= 0
		if rating.visible:
			rating.text = rating_text()
			rating.modulate = ItemQuality.all()[challenge].color


## What the line under the name says, like "Challenge F, levels 1-3". Empty without a challenge.
func rating_text() -> String:
	if challenge < 0:
		return ""
	return "Challenge %s, levels %d-%d" % [ItemQuality.all()[challenge].label, levels.x, levels.y]
