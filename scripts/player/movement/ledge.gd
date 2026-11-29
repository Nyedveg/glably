class_name Ledge
extends RefCounted
## A ledge that can be vaulted onto, found by [LedgeSensor].

## Point on the edge in front of the body.
var edge: Vector3 = Vector3.ZERO
## Horizontal direction away from the wall.
var normal: Vector3 = Vector3.ZERO
## Where the feet end up.
var target: Vector3 = Vector3.ZERO
## True if there is only room to crouch.
var needs_crouch: bool = false
