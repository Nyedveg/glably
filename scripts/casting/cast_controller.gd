class_name CastController
extends Node
## Casting mode: while the cast button is held, presses become spell tokens instead of
## movement or attacks. Letting go performs the spell.
##
## Sits between the input frame and everything else. [method step] returns the frame that the
## rest of the simulation should see.

signal casting_changed(is_casting: bool)
## Emitted whenever the entered sequence changes, including when it is cleared.
signal tokens_changed(tokens: Array[InputRecord])
signal spell_cast(spell: Spell)
## Emitted when a sequence was right but there was not enough gloop.
signal cast_failed(spell: Spell)

## More specials than this are never known at once.
const MAX_SPELLS: int = 5

@export var input_buffer: InputBuffer
@export var stats: Stats

## Moves of the equipped special, or of the scrolls in an equipped tome.
var spells: Array[Spell] = []
var is_casting: bool = false
var tokens: Array[InputRecord] = []

## The item each spell comes from.
var _sources: Dictionary[Spell, ItemInstance] = {}
## Buttons that were already down when casting started and have not been let go since.
var _carried: int = 0


## Processes one tick. Call after the frame was recorded in the [InputBuffer].
func step(frame: InputFrame) -> InputFrame:
	var wants_casting: bool = frame.is_held(InputActions.CAST)
	if wants_casting and not is_casting:
		_carried = frame.held & ~frame.pressed
		_set_casting(true)
	elif is_casting and not wants_casting:
		_release()
	if not is_casting:
		return frame
	_carried &= frame.held
	for record: InputRecord in input_buffer.get_history(0.0):
		if record.pressed and record.action in InputActions.TOKENS:
			tokens.append(record)
			tokens_changed.emit(tokens)
	return _filtered_frame(frame)


## Replaces all spells by those of a special, which may be null.
func learn(special: ItemInstance) -> void:
	spells = []
	_sources = {}
	for source: ItemInstance in special.written + [special] if special != null else ([] as Array[ItemInstance]):
		for spell: Spell in (source.data as SpecialData).moves:
			if spells.size() < MAX_SPELLS:
				spells.append(spell)
				_sources[spell] = source


## Returns the spell that letting go would perform now, or null. The longest command wins.
func current_match() -> Spell:
	var best: Spell = null
	for spell: Spell in spells:
		if spell.matches(tokens) and (best == null or spell.command.size() > best.command.size()):
			best = spell
	return best


## Leaves casting mode without performing anything, e.g. on respawn.
func cancel() -> void:
	if is_casting:
		_set_casting(false)


func _release() -> void:
	var spell: Spell = current_match()
	_set_casting(false)
	if spell == null:
		return
	if stats.spend_gloop(spell.gloop_cost):
		spell.cast(get_parent() as Player, _sources.get(spell))
		spell_cast.emit(spell)
	else:
		cast_failed.emit(spell)


func _set_casting(value: bool) -> void:
	is_casting = value
	tokens = []
	tokens_changed.emit(tokens)
	casting_changed.emit(is_casting)


## The rest of the simulation gets no direction and no new presses, but keeps buttons it
## already had, so casting does not end a slide, cut a jump or leave the zoom.
func _filtered_frame(frame: InputFrame) -> InputFrame:
	var filtered: InputFrame = InputFrame.new()
	filtered.tick = frame.tick
	filtered.aim = frame.aim
	filtered.look = frame.look
	filtered.held = _carried
	filtered.is_casting = true
	return filtered
