class_name MovementConfig
extends Resource
## Every movement tuning value. Edit the .tres in the inspector, not the code.
## Distances are metres, speeds m/s, accelerations m/s², times seconds, angles degrees.

@export_group("Ground")
@export var walk_speed: float = 7.0
@export var ground_acceleration: float = 55.0
@export var ground_deceleration: float = 60.0
## Braking when moving faster than the walk speed, e.g. after leaving a slide.
@export var overspeed_deceleration: float = 25.0
## Braking while in casting mode. Low, so you coast instead of stopping dead.
@export var casting_deceleration: float = 14.0
## Steeper floors cannot be stood on.
@export_range(0.0, 89.0, 0.5) var floor_max_angle: float = 50.0
@export var floor_snap_length: float = 0.35
## Steps up to this high are walked up without a jump. Higher ones are vaulted (see
## [member vault_min_height]).
@export var step_height: float = 0.35

@export_group("Air")
@export var gravity: float = 32.0
@export var fall_gravity_multiplier: float = 1.25
@export var max_fall_speed: float = 35.0
## Air control. Above walk speed it turns the velocity without shortening it.
@export var air_acceleration: float = 28.0
## Braking without input. 0 keeps all momentum.
@export var air_drag: float = 0.0

@export_group("Air attacks")
## Seconds the first melee attack of each airtime holds the body up. 0 for none.
@export var air_attack_float: float = 0.0
## Seconds every melee hit that lands in the air holds the body up again. 0 for none.
@export var air_hit_float: float = 0.0
## Gravity while falling and held up, relative to normal. Rising is not slowed.
@export_range(0.0, 1.0, 0.05) var float_gravity_scale: float = 1.0
## Fastest fall while held up.
@export var float_max_fall_speed: float = 35.0

@export_group("Jump")
@export var jump_height: float = 2.2
## Remaining share of upward speed when jump is released early.
@export_range(0.0, 1.0, 0.05) var jump_cut_multiplier: float = 0.45
## Grace time to jump after leaving a ledge.
@export var coyote_time: float = 0.1
## How early jump may be pressed before landing.
@export var jump_buffer_time: float = 0.12

@export_group("Crouch")
@export var crouch_speed: float = 3.0
@export var collider_radius: float = 0.4
@export var stand_height: float = 1.2
## Cannot be lower than twice the radius.
@export var crouch_height: float = 0.8

@export_group("Slide")
## Crouching on a steeper floor than this starts a slide.
@export_range(0.0, 45.0, 0.5) var slide_min_angle: float = 12.0
## Crouching at this speed or faster starts a slide on any floor. Keep above walk speed.
@export var slide_entry_speed: float = 8.5
@export var slide_gravity_scale: float = 1.0
@export var slide_slope_friction: float = 3.0
## Friction on flat ground. Sets how long the run-out lasts.
@export var slide_flat_friction: float = 6.0
## Maximum turn rate while sliding, in degrees per second.
@export var slide_steer_rate: float = 75.0
@export var slide_max_speed: float = 22.0
## On flat ground the slide ends below this speed.
@export var slide_min_speed: float = 2.0
## Share of the speed above walking speed that a jump out of a slide keeps.
@export_range(0.0, 1.0, 0.05) var slide_jump_keep: float = 0.6
## Until this long after a slide a jump counts as one out of it.
@export var slide_jump_window: float = 0.3
## Share of the fall converted into slide speed when landing on a slope while crouching.
@export_range(0.0, 1.0, 0.05) var slide_landing_transfer: float = 0.6

@export_group("Wall")
## Surfaces at most this far from vertical count as walls.
@export_range(0.0, 45.0, 0.5) var wall_max_tilt: float = 12.0
@export var wall_probe_distance: float = 0.12
## How directly the input must point away from the wall to let go of it (0..1).
@export_range(0.0, 1.0, 0.05) var wall_release_threshold: float = 0.3
@export var wall_slide_speed: float = 1.4
## How fast a quicker fall is braked to the wall slide speed.
@export var wall_slide_braking: float = 45.0
## Longest wall slide. Refills on the ground and with every wall jump.
@export var wall_slide_max_time: float = 2.0
## Gloop spent by the first wall jump after touching the floor. Each further one costs this much more
## than the one before: twice, three times, and so on.
@export var wall_jump_cost: float = 8.0
@export var wall_jump_height: float = 2.2
## Speed away from the wall.
@export var wall_jump_push: float = 7.5
## Grace time to wall jump after losing contact.
@export var wall_coyote_time: float = 0.1
## After a wall jump, time with reduced air control and no contact with the same wall.
@export var wall_jump_lock_time: float = 0.15
## Share of air acceleration left during the lock time.
@export_range(0.0, 1.0, 0.05) var wall_jump_air_control: float = 0.1


@export_group("Vault")
## How far in front of the collider the hands can reach.
@export var vault_reach: float = 0.55
## Lowest and highest ledge above the feet.
@export var vault_min_height: float = 0.35
@export var vault_max_height: float = 1.5
@export var vault_time: float = 0.35
## Speed over the edge. A faster approach is kept instead.
@export var vault_exit_speed: float = 4.0

@export_group("Pushes")
## After being thrown by an explosion, time with reduced air control and no vaulting.
@export var push_lock_time: float = 0.2
## Share of the body's speed that physics objects take on when walked into.
@export_range(0.0, 1.0, 0.05) var push_strength: float = 0.25


## Launch speed that reaches [param height] under [member gravity].
func launch_speed(height: float) -> float:
	return sqrt(2.0 * gravity * height)
