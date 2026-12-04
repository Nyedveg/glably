class_name RouterPort
extends Node
## Asks the router to let friends from the internet in (UPnP), and what address they reach it at. Many
## routers refuse, or have it turned off; then the port has to be opened there by hand. Asking takes a
## few seconds, so it runs beside the game.

## The answer is there: [member address], or empty if the router refused.
signal answered

## Seconds the router keeps the port open if the game never closes it.
const LEASE: int = 43200

var port: int = 0
## Where friends on the internet find this game. Empty without an answer.
var address: String = ""
var is_done: bool = false

var _thread: Thread = Thread.new()
var _upnp: UPNP = UPNP.new()
var _is_open: bool = false


func _ready() -> void:
	_thread.start(_ask)


func _process(_delta: float) -> void:
	if _thread.is_started() and not _thread.is_alive():
		address = _thread.wait_to_finish()
		_is_open = not address.is_empty()
		is_done = true
		set_process(false)
		answered.emit()


func _exit_tree() -> void:
	if _thread.is_started():
		_is_open = not (_thread.wait_to_finish() as String).is_empty()
	if _is_open:
		_upnp.delete_port_mapping(port, "UDP")


## In the thread. Returns the address, or nothing.
func _ask() -> String:
	if _upnp.discover(1500) != UPNP.UPNP_RESULT_SUCCESS or _upnp.get_gateway() == null or not _upnp.get_gateway().is_valid_gateway():
		return ""
	# Some routers only take a lease without an end.
	for lease: int in [LEASE, 0]:
		if _upnp.add_port_mapping(port, port, "Glably", "UDP", lease) == UPNP.UPNP_RESULT_SUCCESS:
			return _upnp.query_external_address()
	return ""
