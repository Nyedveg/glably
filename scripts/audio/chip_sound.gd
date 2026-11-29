class_name ChipSound
extends Resource
## A short sound made from a few numbers, the way old sound chips made theirs: one wave whose pitch
## glides, an envelope, an optional filter, and a low rate with few bits for a rough sound. There are
## no sound files; [method stream] renders it once. Only looks: nothing in the game depends on it.

enum Wave { SQUARE, TRIANGLE, SAW, SINE, NOISE }

const BUS: StringName = &"Effects"
## Noise takes a new random value this many times per period of its frequency.
const NOISE_STEPS: float = 16.0
## Loudest sample after rendering, of 1. Loudness is [member volume_db].
const PEAK: float = 0.95
## Farther than this, in metres, a sound in the world is not heard.
const MAX_DISTANCE: float = 60.0
## Nearer than this a sound in the world is as loud as its volume; farther it fades.
const NEAR_DISTANCE: float = 4.0
## Samples at the end of a loop that blend into those before its start, so the seam does not click.
const SEAM: int = 256

@export var wave: Wave = Wave.SQUARE
## Pitch at the start and at the end, in Hz; it glides between them. For noise, how fast it changes.
@export var frequency: float = 440.0
@export var frequency_end: float = 440.0
## Share of each period the square wave is up. Thin ones sound nasal.
@export_range(0.05, 0.95) var duty: float = 0.5
## Semitones added to the pitch in turn, each for [member note_time]; the last one stays. Empty for
## none.
@export var notes: PackedFloat32Array = PackedFloat32Array()
@export var note_time: float = 0.06
## Wobble of the pitch, in semitones, and how many times a second.
@export var vibrato_depth: float = 0.0
@export var vibrato_speed: float = 0.0

@export_group("Envelope")
## Seconds to grow, to hold and to fade.
@export var attack: float = 0.0
@export var sustain: float = 0.05
@export var decay: float = 0.15
## Extra loudness at the start of the hold, gone by its end. 1 doubles it.
@export var punch: float = 0.0
## Plays the hold over and over until stopped, without fading. The pitch should not glide then, and the
## hold should take whole wobbles of the filter, or the seam is heard.
@export var loops: bool = false

@export_group("Filter")
## Low-pass cutoff at the start and at the end, in Hz. 0 for none.
@export var low_pass: float = 0.0
@export var low_pass_end: float = 0.0
## Rings at the cutoff, from 0 (not at all) to 0.95: wet, squelchy sweeps. Above 0 the cutoff stops at
## a sixth of [member sample_rate].
@export_range(0.0, 0.95) var resonance: float = 0.0
## The cutoff swings this many octaves up and down, this many times a second: gurgles, gusts.
@export var filter_wobble: float = 0.0
@export var filter_wobble_speed: float = 0.0

@export_group("Resolution")
## Samples per second and bits per sample. Low ones give the rough sound.
@export var sample_rate: int = 11025
@export_range(2, 8) var bits: int = 8

@export_group("Playing")
@export var volume_db: float = 0.0
## Each play is up to this share higher or lower, so repeats do not sound alike.
@export var pitch_spread: float = 0.04

var _stream: AudioStreamWAV
var _played_frame: int = -1


## Renders every sound in [param folder] now, so none stalls a frame the first time it is heard.
static func render_all(folder: String = "res://resources/sounds") -> void:
	for file: String in ResourceLoader.list_directory(folder):
		var sound: ChipSound = load(folder.path_join(file)) as ChipSound
		if sound != null:
			sound.stream()


## Stops every sound and waits until the audio server has let them go. Call it before quitting: a
## sound still playing then, like a loop, is never freed.
static func stop_all(tree: SceneTree) -> void:
	for node: Node in tree.root.find_children("*", "AudioStreamPlayer", true, false):
		(node as AudioStreamPlayer).stop()
	for node: Node in tree.root.find_children("*", "AudioStreamPlayer3D", true, false):
		(node as AudioStreamPlayer3D).stop()
	# The audio thread fades them out, then the main loop frees them. Real time, since with a fixed frame
	# rate (as in tests) frames may pass much faster than the audio thread runs.
	var until: int = Time.get_ticks_msec() + 150
	while Time.get_ticks_msec() < until:
		await tree.process_frame
	for i: int in 3:
		await tree.process_frame


## Seconds it lasts at its own pitch. For a loop, its first round.
func length() -> float:
	return attack + sustain + (0.0 if loops else decay)


## The rendered sound, made the first time it is asked for.
func stream() -> AudioStreamWAV:
	if _stream == null:
		_stream = AudioStreamWAV.new()
		_stream.format = AudioStreamWAV.FORMAT_8_BITS
		_stream.mix_rate = sample_rate
		_stream.data = render()
		if loops:
			_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			_stream.loop_begin = int(attack * sample_rate)
			_stream.loop_end = _stream.data.size()
	return _stream


## Plays it where [param source] is, following it. Each sound plays at most once a frame, however
## often it is asked for, so many hits at once do not pile up. [param louder] is added to its volume.
func play(source: Node3D, pitch: float = 1.0, louder: float = 0.0) -> AudioStreamPlayer3D:
	return play_at(source, source.global_position, pitch, louder)


## Plays it at [param point], under [param parent], and stays there.
func play_at(parent: Node, point: Vector3, pitch: float = 1.0, louder: float = 0.0) -> AudioStreamPlayer3D:
	if not parent.is_inside_tree() or not _is_new_frame():
		return null
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.stream = stream()
	player.bus = BUS
	player.volume_db = volume_db + louder
	# Never louder than its volume, however near: a sound right at the listener is as loud as set.
	player.max_db = player.volume_db
	player.unit_size = NEAR_DISTANCE
	player.pitch_scale = _pitch(pitch)
	player.max_distance = MAX_DISTANCE
	player.finished.connect(player.queue_free)
	parent.add_child(player)
	player.global_position = point
	player.play()
	return player


## Plays it without a place, for the interface.
func play_flat(parent: Node, pitch: float = 1.0, louder: float = 0.0) -> AudioStreamPlayer:
	if not parent.is_inside_tree() or not _is_new_frame():
		return null
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream()
	player.bus = BUS
	player.volume_db = volume_db + louder
	player.pitch_scale = _pitch(pitch)
	player.finished.connect(player.queue_free)
	parent.add_child(player)
	player.play()
	return player


## Samples of the sound: signed, 8 bits each, as loud as they can be, with [member bits] of them used.
func render() -> PackedByteArray:
	var count: int = int(length() * sample_rate)
	var samples: PackedFloat32Array = PackedFloat32Array()
	samples.resize(count)
	# The same noise every time.
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 1
	var noise: float = random.randf_range(-1.0, 1.0)
	var phase: float = 0.0
	var noise_phase: float = 0.0
	var filtered: float = 0.0
	var low: float = 0.0
	var band: float = 0.0
	var damping: float = maxf(2.0 * (1.0 - resonance), 0.1)
	var glide: float = maxf(frequency_end, 1.0) / maxf(frequency, 1.0)
	var cut_glide: float = low_pass_end / low_pass if low_pass > 0.0 and low_pass_end > 0.0 else 1.0
	for i: int in count:
		var time: float = float(i) / sample_rate
		var progress: float = time / length()
		var pitch: float = frequency * pow(glide, progress)
		if not notes.is_empty():
			pitch *= pow(2.0, notes[mini(int(time / maxf(note_time, 0.001)), notes.size() - 1)] / 12.0)
		if vibrato_depth > 0.0:
			pitch *= pow(2.0, vibrato_depth / 12.0 * sin(TAU * vibrato_speed * time))
		phase = fmod(phase + pitch / sample_rate, 1.0)
		noise_phase += pitch * NOISE_STEPS / sample_rate
		if noise_phase >= 1.0:
			noise_phase = fmod(noise_phase, 1.0)
			noise = random.randf_range(-1.0, 1.0)
		var value: float = _wave_at(phase, noise) * _envelope(time)
		if low_pass > 0.0:
			var cutoff: float = low_pass * pow(cut_glide, progress)
			if filter_wobble > 0.0:
				cutoff *= pow(2.0, filter_wobble * sin(TAU * filter_wobble_speed * time))
			if resonance > 0.0:
				# A state-variable filter, which can ring; stable while the cutoff stays this low.
				var tune: float = 2.0 * sin(PI * minf(cutoff, sample_rate / 6.0) / sample_rate)
				low += tune * band
				band += tune * (value - low - damping * band)
				value = low
			else:
				filtered += (1.0 - exp(-TAU * cutoff / sample_rate)) * (value - filtered)
				value = filtered
		samples[i] = value
	if loops:
		_blend_seam(samples, int(attack * sample_rate))
	var loudest: float = 0.0
	for value: float in samples:
		loudest = maxf(loudest, absf(value))
	var levels: float = float((1 << (bits - 1)) - 1)
	var gain: float = PEAK / loudest if loudest > 0.0 else 0.0
	var data: PackedByteArray = PackedByteArray()
	data.resize(count)
	for i: int in count:
		data[i] = int(roundf(roundf(samples[i] * gain * levels) / levels * 127.0)) & 0xFF
	return data


## Fades the end of a loop into what comes just before its start, so that jumping back is smooth.
func _blend_seam(samples: PackedFloat32Array, start: int) -> void:
	var blend: int = mini(SEAM, mini(start, int((samples.size() - start) * 0.5)))
	var end: int = samples.size()
	for i: int in blend:
		var share: float = float(i + 1) / blend
		samples[end - blend + i] = lerpf(samples[end - blend + i], samples[start - blend + i], share)


func _wave_at(phase: float, noise: float) -> float:
	match wave:
		Wave.SQUARE:
			return 1.0 if phase < duty else -1.0
		Wave.TRIANGLE:
			return 4.0 * absf(phase - 0.5) - 1.0
		Wave.SAW:
			return 2.0 * phase - 1.0
		Wave.SINE:
			return sin(TAU * phase)
	return noise


func _envelope(time: float) -> float:
	if time < attack:
		return time / attack
	time -= attack
	if loops:
		return 1.0
	if time < sustain:
		return 1.0 + punch * (1.0 - time / sustain)
	return maxf(1.0 - (time - sustain) / decay, 0.0) if decay > 0.0 else 0.0


func _pitch(pitch: float) -> float:
	return pitch * (1.0 + randf_range(-pitch_spread, pitch_spread))


func _is_new_frame() -> bool:
	var frame: int = Engine.get_process_frames()
	if frame == _played_frame:
		return false
	_played_frame = frame
	return true
