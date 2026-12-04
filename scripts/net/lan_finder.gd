class_name LanFinder
extends Node
## Finding games on the same network without an address. An open game calls out once a second by UDP
## broadcast ([member describe] says what); whoever looks for one lists what it hears. Every packet
## comes from anyone, so each is checked.

## The list of games changed.
signal heard

const PORT: int = 24546
const INTERVAL: float = 1.0
## Seconds after which a game that has fallen silent is off the list.
const FORGET: float = 4.0
const MAX_GAMES: int = 12
const MAX_PACKET: int = 512


## A game heard of.
class Game extends RefCounted:
	var address: String = ""
	var port: int = 0
	var host: String = ""
	var players: int = 1
	var protocol: int = 0
	var heard_at: float = 0.0


## Games by address and port, while looking.
var games: Dictionary[String, Game] = {}
## Returns the game to call out, see [method NetSession.description]. Without it this looks for games.
var describe: Callable

var _udp: PacketPeerUDP = PacketPeerUDP.new()
var _time: float = 0.0
var _wait: float = 0.0


func _ready() -> void:
	if describe.is_valid():
		_udp.set_broadcast_enabled(true)
	elif _udp.bind(PORT) != OK:
		# Another game on this machine listens already; addresses still work.
		push_warning("Cannot look for games on this network")


func _exit_tree() -> void:
	_udp.close()


func _process(delta: float) -> void:
	_time += delta
	if describe.is_valid():
		_wait -= delta
		if _wait <= 0.0:
			_wait = INTERVAL
			_call_out()
		return
	while _udp.is_bound() and _udp.get_available_packet_count() > 0:
		var packet: PackedByteArray = _udp.get_packet()
		hear(packet, _udp.get_packet_ip())
	for key: String in games.keys():
		if _time - games[key].heard_at > FORGET:
			games.erase(key)
			heard.emit()


## Takes a packet from [param address]. Anything but a call of this game does nothing.
func hear(packet: PackedByteArray, address: String) -> void:
	if packet.size() > MAX_PACKET:
		return
	var json: JSON = JSON.new()
	if json.parse(packet.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return
	var data: Dictionary = json.data
	var port: float = data.get("port") if data.get("port") is float else 0.0
	if data.get("game") != "glably" or port < 1.0 or port > 65535.0:
		return
	var key: String = "%s:%d" % [address, int(port)]
	if not games.has(key) and games.size() >= MAX_GAMES:
		return
	var game: Game = games.get(key, Game.new())
	var before: String = "%s %d" % [game.host, game.players]
	game.address = address
	game.port = int(port)
	game.host = NetSession.clean_name(str(data.get("name", "")))
	game.players = clampi(int(data.get("players") as float), 1, 99) if data.get("players") is float else 1
	game.protocol = int(data.get("protocol") as float) if data.get("protocol") is float else 0
	game.heard_at = _time
	var is_new: bool = not games.has(key)
	games[key] = game
	if is_new or before != "%s %d" % [game.host, game.players]:
		heard.emit()


## To the whole network, and to each network this machine is in by itself: the general address goes out
## on one of them only.
func _call_out() -> void:
	var packet: PackedByteArray = JSON.stringify(describe.call()).to_utf8_buffer()
	var targets: Array[String] = ["255.255.255.255"]
	for address: String in home_addresses():
		targets.append(address.rsplit(".", true, 1)[0] + ".255")
	for target: String in targets:
		if _udp.set_dest_address(target, PORT) == OK:
			_udp.put_packet(packet)


## The addresses of this machine in home networks, as others there reach it. Windows' virtual switches look
## like one, but nobody else is in them.
static func home_addresses() -> Array[String]:
	var found: Array[String] = []
	for device: Dictionary in IP.get_local_interfaces():
		if str(device.friendly).begins_with("vEthernet"):
			continue
		for address: String in device.addresses:
			var second: int = int(address.get_slice(".", 1)) if address.count(".") == 3 else -1
			if address.begins_with("192.168.") or address.begins_with("10.") or (address.begins_with("172.") and second >= 16 and second <= 31):
				found.append(address)
	return found
