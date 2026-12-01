class_name ShotPlan
extends RefCounted
## What a screenshot run does, for [ShotTool]: a script that extends this, kept outside the project, overrides
## [method run]. Not part of the game.
##
## [codeblock]
## extends ShotPlan
## func run(shot: ShotTool) -> void:
##     await shot.play_map("res://scenes/maps/estate.tscn")
##     shot.look_from(Vector3(8.0, 1.5, 12.0), Vector3(9.8, 0.3, 10.9))
##     await shot.snap("wares")
## [/codeblock]


## Takes the pictures. Awaited; the tool quits when it returns.
func run(shot: ShotTool) -> void:
	await shot.wait(1)
