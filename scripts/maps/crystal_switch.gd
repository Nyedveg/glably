class_name CrystalSwitch
extends Interactable
## The crystal at the top of the estate's Spire: the interact key opens the game to friends, on Steam while it
## runs, else on the network, and closes it again (the [GameShell] listens). A guest's crystal belongs to the
## host. Its beacon shines brighter while friends may come.

@export var beacon: OmniLight3D
@export var closed_energy: float = 2.0
@export var open_energy: float = 4.0


func _process(_delta: float) -> void:
	var session: NetSession = NetSession.current
	if session == null:
		prompt = "Open to friends"
	elif session.is_hosting:
		prompt = "Close to friends"
	else:
		prompt = "Look at the crystal"
	if beacon != null:
		beacon.light_energy = closed_energy if session == null else open_energy


## Opens the game or closes it, and says what came of it in [param shell].
func use(shell: GameShell) -> void:
	var session: NetSession = NetSession.current
	if session != null:
		if session.is_hosting:
			session.leave("You play alone again")
		else:
			shell.tell("Only the host can close the game")
		return
	var steam: SteamLink = SteamLink.start(get_tree()) if SteamLink.is_there() else null
	if steam != null:
		var answer: String = steam.open(shell)
		shell.tell(answer if not answer.is_empty() else "Opening the game on Steam")
		return
	var trouble: String = NetSession.open(shell)
	shell.tell(trouble if not trouble.is_empty() else "Open to friends: %s" % ", ".join(LanFinder.home_addresses()))
