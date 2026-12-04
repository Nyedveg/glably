# Godot and GDScript pitfalls met in this project

## GDScript
- An inner class cannot use the outer script's enum as a type ("Cannot return DungeonRoom.Side as
  Side"): return `int` and compare with `DungeonRoom.Side.X`.
- A typed array from a ternary with a literal (`var a: Array[T] = [x] if c else other`) can fail at run
  time: assign first, then overwrite in an `if`.
- Appending to a `PackedVector2Array` property of another object (`node.doors.append(p)`) may change a
  copy: build a local array and assign it.
- `a & b == 0` parses as intended, but write `(a & b) == 0`.
- Calling a static function on an instance is a warning, hence an error here: `ItemTests.load_item(...)`,
  not `items.load_item(...)`.
- A lambda that captures an object which is then freed prints "Lambda capture at index 0 was freed":
  capture `get_instance_id()` and test with `is_instance_id_valid(id)`.
- Iterating a typed array that may hold freed objects: loop as `Variant` and check `is_instance_valid`.
- `get_children()` misses nodes added with `INTERNAL_MODE_BACK` (fences, forest bodies): use
  `get_children(true)` or `get_child(i, true)`.
- `_enter_tree` runs parent first, `_ready` children first: a parent sets up a child (a room its fence)
  in `_enter_tree`, before the child builds itself.
- A node whose `process_mode` is disabled still answers method calls (`rise()`, `take_hit()`), and its
  children with `INHERIT` stop too.
- `set_physics_process(false)` in `_ready` works for scripts that define `_physics_process`.
- `change_scene_to_*` frees the current scene: a node that must outlast it goes under `tree.root`.

## Tests
- Tests run on the test map; free ground is around `SPOT = Vector3(-30, 0.05, 40)`; for far stretches,
  build a `BlockoutBox` ground far away (e.g. `Vector3(-700, 0, 300)`).
- A scripted walk: steer toward waypoints every tick (`Round29Tests._walk_to`); with the default aim, `move`'s
  x and y are the world's x and z. To step off a ramp onto the floor beside it, walk diagonally into the wall.
- After a steep ramp the body's lean dies down over a few pose frames: a test that teleports from a ramp
  waits before measuring the lean (2026-12-02).
- `t.place(where)` respawns the player there and waits for the floor; teleporting skips anything that
  only looks every few ticks (paused rooms: set the layout's `pause_distance = 0` in such tests).
- `Travel.dry_run` keeps tests from changing scenes; `AreaTransition` is tested without a switch.
- Dormant enemies made by a `DungeonLayout` do not process until they rise; dormant enemies made by a
  test still do (round 27's status tests rely on that).
- A test that waits for a projectile to exist may miss it (it hit and was freed): count launches with
  `child_entered_tree` on the parent instead.
- The player can go down in long tests (skulls, bosses): set `player.stats.undying = true` and reset it.
- Boss items only exist at their `boss_tier` (the Cursed Finger at C), whatever a test asks for.
- Breakables, enemy stats and statuses skip their ticks when idle: a test that needs a tick to happen
  must first give them something to do (damage, a status).

## Engine
- Instance shader uniforms take 16 slots each of `rendering/limits/global_shader_variables/buffer_size`
  (raised to 262144): "Too many instances using shader instance variables" means the buffer is full.
- `Performance.TIME_PROCESS` and `TIME_PHYSICS_PROCESS` are unreliable uncapped: measure wall-clock
  frame time (`performance.md`).
- Headless runs only parse shaders; check them in a window.
- Unshaded spatial shaders still receive fog (add `fog_disabled` if they should not).
- `FRAGCOORD` works in `light()`; `INV_PROJECTION_MATRIX` and other built-ins do not reach helper functions,
  so pass them in as arguments.
- In Forward+ the depth texture is linearised with `INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, depth, 1.0)`
  (reversed depth: the raw value goes in as is).
- A material resource shared between maps keeps what the last map set on it: tests load several maps
  (the estate in round 19 and 28), so per-map values go on a copy (`Ps1Style` duplicates its outline
  material).
- `await get_tree().process_frame` resumes before the nodes' `_process` of that frame: a test reads the
  previous frame's looks. Never call `PoseClock.advance` from a test (the first caller moves the clock).
- Posing at a lower rate (`pose_rate`): `_process` of `BlobVisual` runs before the hands (tree order), so
  the hands read `is_pose_frame` of the same frame.
- A canvas that draws the pixel font larger than 8 needs `texture_filter = NEAREST`, or the project's
  default filter smooths it (the area title was blurred, 2026-12-02).
- `const X: PackedColorArray = PackedColorArray([...])` is no constant expression; use an export or a var.
- A loop that ends early with `return` when "ready" may skip what comes after the loop: `RoomPaths.survey` laid
  its paths only if the last bite fitted exactly (2026-12-02). State "ready" by the result, not by the counter.
- A local `for layer in` or `var call` shadows members of CanvasLayer or Object: warnings as errors here.
- `PackedStringArray` has no `back()`: use `[-1]`.
- A direction given in a parent's space must not be multiplied by a turned child's own basis: the flame walls'
  `inward` was, so every east and west door let people out on one half (2026-12-03). Test all four sides.
- GDScript has no multi-line lambda whose body is one `and` chain broken over lines: put it into a local first.
- A `const X: SomeResource = preload("x.tres")` in a script that knows many others may come **without its own script**
  (`Nonexistent function 'play_at' in base 'Resource'`), and whether it does changes with any new reference anywhere:
  the explosion's bang went silent when `scripts/net/` was added (2026-12-03). Load such a resource on first use
  (`Explosion.sound()`), or type it as `Resource` (`ClassActionRunner.BASH`). Run the sound tests after adding a
  script that `Player` refers to.
- **A freed object in a `Variant` compares equal to null, and `freed is X` is a script error** ("Left operand of 'is' is a
  previously freed instance"). Keep a separate flag of what it was (`Talk.Ping.follows`) and test `is_instance_valid` first.
- **A `RefCounted` must not be freed while one of its own signal callbacks runs:** connect the friend's `tree_exiting` on
  the node that keeps it (`Trading`), not on the `RefCounted` (`RemoteTrade`).
- `a == [b] as Array[T]` parses as `(a == [b]) as Array[T]`: put the cast in brackets (2026-12-03).
- **A setter that reads another resource sees it empty in an exported game** (binary resources load in another order): `WeaponData.primitive`'s setter left 22 weapons without attacks in the first build. Read such values in a getter (2026-12-03).
- **The export packs every scene again** (`PackedScene.pack`): a node added inside an instance, or a value changed there, is gone in the build unless the instance is marked `[editable path="..."]`. Every enemy lost its weapon in the second build. An instance shader parameter on a mesh whose material sits on the mesh resource is dropped even then (Godot lists it only with a `surface_material_override`). `Round34Tests._test_scenes_survive_export` catches both (2026-12-03).
- **A value inside an instance that equals the class's default is dropped by that repack too**, even when marked editable: the title's slimes set `cast_shadow = 1` (on) over their bodies' 0 and lost it. Use another value that does the job (double-sided, 2) or set it in code (2026-12-04).
- **A typed lambda argument refuses a freed object** ("Cannot convert argument 1 from Object to Object") before `is_instance_valid` can run: filter lists that may hold freed nodes with a `Variant` argument (`Necromancer.minions`) (2026-12-03).
- **"Could not preload resource" in `player.gd` or `merchant.gd`** is a cycle: the resource's script reaches back to `Player`. Export the value and set it in the scene (`player.tscn`'s `revive_draw`, `blacksmith.tscn`'s letters) (2026-12-04).
- **A `Control` member named `hidden` breaks the script** (it shadows the `CanvasItem` signal): pick another name (`MerchantPanel.spinning_to`) (2026-12-04).
- **Item icons frame `MeshInstance3D`s and `MultiMeshInstance3D`s only** (`ItemIcons._bounds_of`): a model of other geometry gets a camera of size 0 ("p_size <= 0.00001") and a broken icon. A model that changes with the tier needs the tier in `ItemIcons.key_of`, or every tier shows the first one drawn (2026-12-04).
- **A second `Ps1Style` (in a `SubViewport`) sets the same shader globals** from its own viewport's size: give that viewport the root's size (a stretched `SubViewportContainer`), or the map's vertex snapping changes (2026-12-04).
- **The tests leave the start menu open** the whole run: whatever it changes while shown (the map's `disable_3d` since round 34) stays changed during the suite (2026-12-04).
- **A body moved by hand keeps `is_on_floor()` from its last `move_and_slide`** until it moves again: whatever reads it in the same tick (the beach's `Water` noting where one stood dry) sees the old floor. Tests throw bodies (`Knockback.push`) rather than teleport them where it matters (2026-12-04).
