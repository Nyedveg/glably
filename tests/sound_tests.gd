class_name SoundTests
extends RefCounted
## The sound chip: what it renders, the sounds of the game, and who plays them when.

const SPOT: Vector3 = Vector3(-30.0, 0.05, 46.0)

var t: TestRunner
var player: Player
var sounds: PlayerSounds


func _init(runner: TestRunner) -> void:
	t = runner
	player = t.player
	sounds = player.get_node("Sounds") as PlayerSounds


func run() -> void:
	_test_render()
	_test_every_sound()
	await _test_player_sounds()
	await _test_hit_sounds()
	await _test_level_sound()
	await _test_menu_sounds()
	await _test_explosion_sound()
	# Lets the last sounds end, so none is still playing when the tests quit.
	var until: int = Time.get_ticks_msec() + 3000
	while not player.get_parent().find_children("*", "AudioStreamPlayer3D", true, false).is_empty() and Time.get_ticks_msec() < until:
		await t.step(1)


# --- The chip ---

func _test_render() -> void:
	var tone: ChipSound = ChipSound.new()
	tone.sustain = 0.5
	tone.decay = 0.0
	var data: PackedByteArray = tone.render()
	t.check("as many samples as it lasts, at its low rate", data.size() == int(0.5 * 11025), data.size())
	t.check("as loud as 8 bits allow", _peak(data) >= 118 and _peak(data) <= 127, _peak(data))
	# 440 Hz for half a second: 220 times up through zero.
	t.check("at its pitch", absi(_crossings(data, 0, data.size()) - 220) <= 3, _crossings(data, 0, data.size()))
	var stream: AudioStreamWAV = tone.stream()
	t.check("an 8-bit stream at that rate, made once", stream.format == AudioStreamWAV.FORMAT_8_BITS and stream.mix_rate == 11025 and tone.stream() == stream, [stream.format, stream.mix_rate])

	tone.notes = PackedFloat32Array([0.0, 12.0])
	tone.note_time = 0.25
	data = tone.render()
	var half: int = int(data.size() * 0.5)
	var first: int = _crossings(data, 0, half)
	var second: int = _crossings(data, half, data.size())
	t.check("notes follow each other", absf(float(second) / first - 2.0) < 0.1, [first, second])

	tone.notes = PackedFloat32Array()
	tone.wave = ChipSound.Wave.TRIANGLE
	tone.bits = 3
	var rough: PackedByteArray = tone.render()
	var levels: Dictionary[int, bool] = {}
	for i: int in rough.size():
		levels[rough.decode_s8(i)] = true
	t.check("few bits leave few levels", levels.size() >= 5 and levels.size() <= 7, levels.keys())

	var noise: ChipSound = ChipSound.new()
	noise.wave = ChipSound.Wave.NOISE
	noise.low_pass = 2000.0
	t.check("the same noise every time", noise.render() == noise.render() and _peak(noise.render()) > 100, _peak(noise.render()))


func _test_every_sound() -> void:
	var count: int = 0
	var bad: Array[String] = []
	for file: String in ResourceLoader.list_directory("res://resources/sounds"):
		var sound: ChipSound = load("res://resources/sounds/" + file) as ChipSound
		count += 1
		if sound == null or sound.length() <= 0.0 or (sound.length() > 1.0 and not sound.loops) or _peak(sound.stream().data) < 100:
			bad.append(file)
	t.check("every sound renders, short and loud enough", count >= 20 and bad.is_empty(), [count, bad])
	var exported: int = 0
	for property: Dictionary in sounds.get_property_list():
		if property["hint_string"] == "ChipSound":
			exported += 1
			if sounds.get(property["name"]) == null:
				bad.append(property["name"])
	t.check("the player has every sound", exported >= 15 and bad.is_empty(), [exported, bad])


# --- Who plays them ---

func _test_player_sounds() -> void:
	await t.place(SPOT)
	t.input.jump = true
	await t.step(2)
	t.input.jump = false
	var jumps: Array[Node] = _playing(player, sounds.jump)
	t.check("a jump is heard, where the player is", jumps.size() == 1 and (jumps[0] as AudioStreamPlayer3D).bus == &"Effects", jumps)
	var until: int = Time.get_ticks_msec() + 3000
	while not _playing(player, sounds.jump).is_empty() and Time.get_ticks_msec() < until:
		await t.step(1)
	t.check("and gone once it is over", _playing(player, sounds.jump).is_empty(), Time.get_ticks_msec() - until + 3000)
	await t.step_until(func() -> bool: return t.motor.on_floor, 90)

	t.input.attack = true
	await t.step(3)
	t.input.attack = false
	t.check("a melee attack without its own sound swings", not _playing(player, sounds.swing).is_empty(), player.inventory.equipment.get_item(Equipment.Slot.WEAPON_RIGHT))
	var gun: AttackData = load("res://resources/attacks/flintlock_shot.tres") as AttackData
	t.check("attacks may have their own", gun.sound == load("res://resources/sounds/gun.tres"), gun.sound)
	await t.step(30)


func _test_hit_sounds() -> void:
	var body: Node3D = Node3D.new()
	var stats: Stats = Stats.new()
	body.add_child(stats)
	var hits: HitSounds = HitSounds.new()
	body.add_child(hits)
	player.get_parent().add_child(body)
	body.global_position = SPOT + Vector3(3.0, 0.0, 0.0)
	await t.step(2)
	var map: Node = player.get_parent()
	stats.take_damage(5.0)
	t.check("a hit is heard beside what was hit", _playing(map, hits.hit).size() == 1 and (_playing(map, hits.hit)[0] as Node3D).global_position.distance_to(body.global_position) < 0.01, _playing(map, hits.hit))
	await t.step(2)
	var before: int = _playing(map, hits.hit).size()
	stats.take_damage(0.2)
	t.check("but not a tiny one", _playing(map, hits.hit).size() <= before, [before, _playing(map, hits.hit).size()])
	await t.step(1)
	stats.take_damage(5.0, Stats.NO_SOURCE, DamageType.Kind.PHYSICAL, true)
	t.check("a critical hit has its own", _playing(map, hits.critical).size() == 1, _playing(map, hits.critical))
	var death: ChipSound = hits.death
	body.queue_free()
	stats.take_damage(1000.0)
	await t.step(2)
	t.check("being knocked out is heard after the body is gone", _playing(map, death).size() == 1, _playing(map, death))


func _test_level_sound() -> void:
	var level: int = player.progression.level
	player.progression.queue_level(level + 1)
	await t.step(2)
	t.check("a level gained is heard", _playing(player, sounds.level_up).size() == 1, player.progression.level)
	await t.step(2)
	for node: Node in _playing(player, sounds.level_up):
		node.free()
	player.progression.queue_level(level + 6)
	await t.step(2)
	t.check("not a level set at once, as on loading", _playing(player, sounds.level_up).is_empty(), player.progression.level)
	player.progression.queue_level(level)
	await t.step(2)


func _test_menu_sounds() -> void:
	var view: MenuView = MenuView.new()
	view.add_button("One", func() -> void: pass)
	view.add_button("Two", func() -> void: pass)
	player.get_parent().add_child(view)
	await t.step(1)
	view.handle(_press(&"ui_down"))
	t.check("moving in a menu ticks", _playing(view, view.move_sound).size() == 1 and _playing(view, view.move_sound)[0] is AudioStreamPlayer, _playing(view, view.move_sound))
	view.handle(_press(&"ui_accept"))
	t.check("choosing clicks", _playing(view, view.click_sound).size() == 1, _playing(view, view.click_sound))
	view.queue_free()
	await t.step(1)


func _test_explosion_sound() -> void:
	var map: Node = player.get_parent()
	Explosion.spawn(map, SPOT, 2.0)
	var bangs: Array[Node] = _playing(map, Explosion.sound())
	t.check("an explosion bangs where it is", bangs.size() == 1 and (bangs[0] as Node3D).global_position.distance_to(SPOT) < 0.01, bangs)
	await t.step(2)


# --- Helpers ---

## Sound players under [param parent] that play [param sound].
func _playing(parent: Node, sound: ChipSound) -> Array[Node]:
	var found: Array[Node] = []
	for child: Node in parent.get_children():
		var player_3d: AudioStreamPlayer3D = child as AudioStreamPlayer3D
		var flat: AudioStreamPlayer = child as AudioStreamPlayer
		if (player_3d != null and player_3d.stream == sound.stream()) or (flat != null and flat.stream == sound.stream()):
			found.append(child)
	return found


func _press(action: StringName) -> InputEventAction:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _peak(data: PackedByteArray) -> int:
	var peak: int = 0
	for i: int in data.size():
		peak = maxi(peak, absi(data.decode_s8(i)))
	return peak


## Times the wave goes from below zero to zero or above, between two samples.
func _crossings(data: PackedByteArray, from: int, to: int) -> int:
	var count: int = 0
	for i: int in range(from + 1, to):
		if data.decode_s8(i - 1) < 0 and data.decode_s8(i) >= 0:
			count += 1
	return count
