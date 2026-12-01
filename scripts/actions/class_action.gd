class_name ClassAction
extends Resource
## The default ability of a class. Every player runs an own copy, which holds its state.
## Its strength scales with Elasticity, see [method strength]. It gets better at the levels in
## [member upgrade_levels], see [method upgrades].

@export var display_name: String = ""
@export_multiline var description: String = ""
## Buttons that trigger it, for showing. See [CommandArrows].
@export var command: Array[StringName] = []
@export var gloop_cost: float = 20.0
## Optional. Always given, times [method strength].
@export var bonuses: StatBonuses
## Levels at which it gets better, lowest first, and what each of them gives, for showing.
@export var upgrade_levels: Array[int] = [10, 20]
@export var upgrade_names: Array[String] = []
## What each upgrade does, a sentence each, for the Character page.
@export var upgrade_descriptions: Array[String] = []

var runner: ClassActionRunner
var player: Player


## Called once when a player gets this action.
func enter(new_runner: ClassActionRunner) -> void:
	runner = new_runner
	player = new_runner.player


## Called when the player gets another one. Must undo everything [method enter] did.
func leave() -> void:
	pass


## Processes one tick. Runs after blocking and before attacks and movement.
func step(_frame: InputFrame, _delta: float) -> void:
	pass


## Stops everything, e.g. on respawn.
func reset() -> void:
	pass


## How far it is charged, 0 to 1. For visuals.
func charge() -> float:
	return 0.0


## Factor from Elasticity and gear.
func strength() -> float:
	return player.stats.total_action_strength()


## How many of [member upgrade_levels] the player has reached.
func upgrades() -> int:
	var level: int = player.progression.level
	return upgrade_levels.filter(func(at: int) -> bool: return level >= at).size()


## Factor for the damage of the player's attacks as things stand. 1 unless an action says otherwise.
func damage_factor() -> float:
	return 1.0


## Spends gloop. Tells the interface whether it worked.
func pay(amount: float) -> bool:
	if not player.stats.spend_gloop(amount):
		runner.failed.emit()
		return false
	runner.used.emit()
	return true
