class_name TeleportDoor
extends Interactable
## A portal to another map: a swirling mass with its name above it, and for a dungeon its challenge, a
## tier letter in the tier's colour with the levels it is meant for. Using it saves the character and
## goes there with it (see [Travel] and [GameShell]), with friends once all are ready (see [Party]). It needs the
## interact key, so nobody walks through by accident.

const SCENE: String = "res://scenes/maps/teleport_door.tscn"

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


## Opens a portal beside a body while the game goes on, for everyone. Only on the machine that decides about the world.
static func open_beside(body: Node3D, parent: Node, way: Vector2, distance: float, to: String, text: String) -> TeleportDoor:
	var portal: TeleportDoor = (load(SCENE) as PackedScene).instantiate() as TeleportDoor
	portal.destination = to
	portal.sign_text = text
	WorldLink.bring(portal, parent)
	portal.global_position = DropPoint.find(body, way, distance)
	return portal


func _ready() -> void:
	super()
	add_to_group(WorldLink.STATE_GROUP)
	_show_sign()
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


func _show_sign() -> void:
	var label: Label3D = get_node_or_null("Sign") as Label3D
	if label != null:
		label.text = sign_text


## A friend is ready to go through.
func take_ask(by: Player, what: StringName, _args: Array) -> void:
	if what == &"ready":
		NetSession.current.party.be_ready(NetSession.current.id_of(by), self)


func net_state() -> Array:
	return [destination, sign_text]


## For one that has opened during the game.
func take_net_state(state: Array) -> void:
	if NetCheck.fits(state, [TYPE_STRING, TYPE_STRING]) and NetSession.is_map(state[0]):
		destination = state[0]
		sign_text = (state[1] as String).left(40)
		_show_sign()


## What the line under the name says, like "Challenge F, levels 1-3". Empty without a challenge.
func rating_text() -> String:
	if challenge < 0:
		return ""
	return "Challenge %s, levels %d-%d" % [ItemQuality.all()[challenge].label, levels.x, levels.y]
