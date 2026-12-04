class_name AuraEffect
extends ItemEffect
## Gives a status again and again to the wearer's allies around (other players and summons, see [Ally]), to
## the wearer, or both. With a [member when] only meanwhile. The tier makes the status's bonuses larger.
## Several of a kind do not add up: the best one counts.

enum When {
	ALWAYS,
	## Crouched, not sliding.
	CROUCHING,
	## Faster over the ground than the wearer can walk: sliding, dashing, thrown.
	FAST,
}

@export var status: StatusData
## Metres around the wearer, more with ability range. 0 for nobody but the wearer.
@export var reach: float = 0.0
@export var includes_wearer: bool = true
@export var when: When = When.ALWAYS
## Seconds until it is given again; the status lasts a little longer.
@export var interval: float = 0.5
## Times the walking speed that counts as [constant When.FAST].
@export var fast: float = 1.05

## Someone else is in reach. Its ring shows meanwhile.
var has_company: bool = false

var _wait: float = 0.0
var _given: StatusData
var _given_at: ItemQuality


func describe(for_quality: ItemQuality, _attributes: AttributeValues) -> PackedStringArray:
	var who: String = "You and allies" if includes_wearer else "Allies"
	match when:
		When.CROUCHING:
			who = "While you crouch"
		When.FAST:
			who = "While you move faster than you can walk"
		_:
			who += " within %d m" % roundi(reach)
	return ["%s: %s." % [who, ", ".join(status.at_tier(for_quality).bonuses.describe())]]


func step(_frame: InputFrame, delta: float) -> void:
	_wait -= delta
	if not _holds():
		_wait = 0.0
		return
	if _wait > 0.0:
		return
	_wait = interval
	if _given_at != quality:
		_given = status.at_tier(quality)
		_given_at = quality
	if includes_wearer:
		_give(player)
	has_company = false
	if reach <= 0.0:
		return
	for node: Node in player.get_tree().get_nodes_in_group(Ally.GROUP):
		var body: Node3D = node.get_parent() as Node3D
		var other: Stats = Stats.find_in(body)
		if body != player and other.is_ally(player.stats.team) and not other.is_dead() and body.global_position.distance_to(player.global_position) <= current_reach():
			has_company = true
			_give(body)


## Returns how far it reaches now.
func current_reach() -> float:
	return reach * player.stats.total_effect_range()


func _holds() -> bool:
	if player.stats.is_dead():
		return false
	match when:
		When.CROUCHING:
			return player.movement.current == MovementState.CROUCH
		When.FAST:
			var motor: MovementMotor = player.movement.motor
			return motor.horizontal_velocity().length() > motor.walk_speed() * fast
	return true


func _give(body: Node3D) -> void:
	var statuses: Statuses = Statuses.find_in(body)
	if statuses != null:
		statuses.apply_best(_given, player, quality)
