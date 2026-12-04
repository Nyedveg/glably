class_name Keywords
extends RefCounted
## Words drawn in colour in item descriptions and effects: the statuses and the words for applying
## them, so what an item does reads at a glance. Whole words only, whatever their case ("Burning",
## "burns", "Poison"), never a part of another word.

const FIRE: Color = Color(1.0, 0.62, 0.22)
const POISON: Color = Color(0.62, 0.90, 0.25)
const BLOOD: Color = Color(1.0, 0.40, 0.40)
const SHOCK: Color = Color(1.0, 0.92, 0.40)
const COLD: Color = Color(0.62, 0.88, 1.0)
const HEX: Color = Color(0.86, 0.62, 1.0)
const OTHER: Color = Color(0.98, 0.83, 0.42)

## Lower case words and their colours.
const WORDS: Dictionary[String, Color] = {
	"burn": FIRE, "burns": FIRE, "burning": FIRE, "burned": FIRE, "hellfire": FIRE,
	"poison": POISON, "poisons": POISON, "poisoned": POISON, "infection": POISON, "infected": POISON, "infects": POISON,
	"bleed": BLOOD, "bleeds": BLOOD, "bleeding": BLOOD, "bloodletting": BLOOD, "lifesteal": BLOOD,
	"stun": SHOCK, "stuns": SHOCK, "stunned": SHOCK,
	"slows": COLD, "slowed": COLD, "slowness": COLD,
	"silence": HEX, "silences": HEX, "silenced": HEX, "weaken": HEX, "weakens": HEX, "weakened": HEX, "curse": HEX, "cursed": HEX,
	"taunt": OTHER, "taunts": OTHER, "taunted": OTHER, "fizzy": OTHER, "shelled": OTHER, "blurred": OTHER,
}


## Splits a line into runs of text, each with its colour: keywords in theirs, the rest in [param plain].
static func spans(line: String, plain: Color) -> Array[Dictionary]:
	var runs: Array[Dictionary] = []
	var word: String = ""
	for i: int in line.length() + 1:
		var letter: String = line[i] if i < line.length() else ""
		if not letter.is_empty() and _is_letter(letter):
			word += letter
			continue
		if not word.is_empty():
			_add(runs, word, WORDS.get(word.to_lower(), plain))
			word = ""
		if not letter.is_empty():
			_add(runs, letter, plain)
	return runs


## Draws a line from its baseline with its keywords in colour.
static func draw(canvas: CanvasItem, baseline: Vector2, line: String, plain: Color) -> void:
	var x: float = baseline.x
	for run: Dictionary in spans(line, plain):
		var text: String = run["text"]
		PixelFont.draw(canvas, Vector2(x, baseline.y), text, run["color"])
		x += PixelFont.width_of(text)


static func _is_letter(letter: String) -> bool:
	var code: int = letter.unicode_at(0)
	return (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or letter == "-"


## Adds text to the last run if it has the same colour, else as a new run.
static func _add(runs: Array[Dictionary], text: String, color: Color) -> void:
	if not runs.is_empty() and runs[-1]["color"] == color:
		runs[-1]["text"] += text
	else:
		runs.append({"text": text, "color": color})
