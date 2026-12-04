# Performance

## Measuring (do this before and after, never guess)
In a ShotPlan, uncapped, from where a player stands:
```gdscript
Engine.max_fps = 0
DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
var start: int = Time.get_ticks_usec()
for i: int in 240:
	await Engine.get_main_loop().process_frame
print("frame %.2f ms" % ((Time.get_ticks_usec() - start) / 1000.0 / 240))
```
- Render CPU and GPU: `RenderingServer.viewport_set_measure_render_time(vp, true)`, then
  `viewport_get_measured_render_time_cpu/gpu` plus `get_frame_setup_time_cpu()`.
- Find the cost by removing things one at a time (free the enemies, the breakables, hide the forest)
  and comparing frame times. `play_map` sets the frame cap again: set `max_fps = 0` after each.
- The frame cap (100) hides differences; the Performance monitors mislead when uncapped.
- Baseline 2026-12-01 (RTX 3060, 1280 x 720, graveyard run at its spawn): 10.8 ms before the pass,
  3.3 ms after. Render CPU 1.6 ms, GPU 0.9 ms.

## Rules
- **Script ticks were the cost, not drawing.** Every node with `_process` or `_physics_process` pays a
  call each frame or tick, even when it returns at once; hundreds of them add up to milliseconds.
- Idle things skip: `Stats` when full and out of combat, `Statuses` when empty, `Breakable` only while
  broken with a `respawn_time`, `DamageNumbers` only while showing. New per-tick code must do the same
  (turn processing off when idle, back on from the signal that wakes it).
- A dungeon's sleepers have `process_mode` disabled until `rise()`. Rooms with no player within 45 m
  pause whole (`DungeonLayout._pause_far_rooms`).
- Awake enemies cost about 0.25 ms each (animator, flames, stats, body): spread over parts, so pause
  them by distance rather than optimising one part.
- Big static sets (the forest) go into MultiMeshes **in tiles** (24 m) so they can be culled; one
  MultiMesh for everything can never be left out. Give far things `visibility_range_end` past the fog's
  end (90 m in the graveyard: the fog ends at 46 m, and the tree line still makes the horizon).
- Directional shadows: 2 splits are enough at night (`directional_shadow_mode = 1`).
- 640 x 360 makes full-screen passes cheap; per-mesh second passes (inverted-hull outlines) double draws.
- Not worth it now: Jolt (physics was not the cost, and it changes the tuned movement), mesh merging,
  occlusion culling.
- (2026-12-03) `find_in` walks all children of a node. It is asked for every pair of enemy and player each tick, so keep the
  fast way (by the usual name) first, and keep the result in a variable instead of asking twice.
