class_name Remark
extends Interactable
## Something the own character has a word to say about, looked at with the interact key, like a
## giant's grave. Its [member lines] show in turn in the [RemarkBox]. Only words: nothing in the game
## changes. With a [member face] it is someone else talking instead, like the estate's chatty slimes.

@export var lines: PackedStringArray = []
## Optional: who talks, filmed for the box, and their name. Without, the own character speaks.
@export var face: Node3D
@export var speaker_name: String = ""

var _next: int = 0


func _ready() -> void:
	super()
	prompt = "Look" if face == null else "Talk"


## The line to say now; the next call gives the one after it, round and round.
func next_line() -> String:
	if lines.is_empty():
		return ""
	var line: String = lines[_next % lines.size()]
	_next += 1
	return line
