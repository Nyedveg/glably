# Generators (`tools/generators/`)

Python scripts that write Godot text scenes and resources. They run from anywhere (they `os.chdir`
to the project root) and are the source of truth for what they write.

| Script | Writes |
|---|---|
| `graveyard.py` | `scenes/props/graveyard/*` (tombstone, tomb, graves, statues, lanterns, well, coffin, mausoleum, sealed_coffin...), the rooms `graveyard`, `graveyard_long`, `graveyard_xl` (the L), `ritual`, `scenes/maps/graveyard/passage.tscn`, `scenes/maps/graveyard.tscn`, `resources/materials/dirt.tres` |
| `graveyard_rooms.py` | after `graveyard.py`: props `dug_grave`, `giant_grave`, `spirit`, `church`, `urn`; `scenes/enemies/lane_ghost.tscn`; rooms `graverobber`, `haunted_church`, `ghastly`, `giant_graveyard`, `urn_crypt`, `mass_grave`, `bog`, `gallows_hill`, `mausoleum_maze`; the map's room list; `resources/materials/ghost.tres`, `bog.tres` |
| `estate.py` | `scenes/maps/estate.tscn` (with the airships, `balloon()`), `scenes/maps/estate/rooms/*`, `estate/dungeon.tscn`, `scenes/npcs/plop|thwap|sizzle.tscn`, `scenes/props/vault_chest.tscn` and `vault_chest_shared.tscn`, `resources/materials/balloon_red|balloon_cream.tres` |
| `title.py` | `scenes/ui/title_world.tscn`: the title screen's ramps, surfing slimes, clouds, camera (round 34) |
| `beach.py` | `resources/materials/sand|beach_grass|sea|shaft.tres`, `scenes/props/beach/*` (palm, barrel, powder_barrel, rowing_boat, sign, x_mark, lantern, hut), `scenes/maps/beach/rope_bridge.tscn` and `sandbar.tscn`, `scenes/maps/beach/islands/*` (landing, cove, palm_hill, powder_store), `scenes/maps/beach.tscn` (round 34, stage 5) |
| `room.py` | library: the dungeon `Room` helper |
| `tscn.py` | library: the scene writer |
| `items.py` | library: items on the value budget, models, loot entries (no side effects) |

```
python -I tools/generators/graveyard.py && python -I tools/generators/graveyard_rooms.py
python -I tools/generators/estate.py
python -I tools/generators/beach.py
```

Everything else in `scenes/` and `resources/` (enemies, items, materials, most props) is edited by hand
or by one-off scripts that were not kept: their output was changed afterwards, so rerunning them would
undo work. Edit those files directly.

## Before and after every run
1. Editor closed (SKILL.md rule 2).
2. Hash every file under `scenes/` and `resources/`, run, hash again; list changed, new and gone files.
   Only the files you meant to change may differ. (2026-12-01: a stale caster section in the graveyard
   generator would have overwritten the hand-kept `skeleton_caster.tscn`; it was removed.)
3. `--import`, then the tests that touch the scenes, and stills of what changed.

## Conventions (`tscn.py`)
- `tr(origin, m)`: `m` is a 3x3 matrix row by row, as Godot writes `Transform3D(xx, xy, xz, yx, ...)`.
- `rot_x(a)`, `a > 0`: the **+Z end goes down** (the -Z end up). `turned(origin, yaw, pitch, roll, size)`:
  turn about Y, then tilt about X, then about Z, then scale along its own axes.
- `rot_y(a)`, `a > 0`: +Z turns toward +X, and +X toward -Z. Check a new orientation in one still anyway.
- `Scene.box(name, parent, origin, size, material, m=None, lies_on=None)` writes a `BlockoutBox`:
  **origin is the middle of its bottom face**. Floors lie on 1 surface (`lies_on`).
- `BlockoutRamp`: origin is the middle of its **low** edge, rising toward -Z. Yaw +pi/2 rises toward -X,
  -pi/2 toward +X, pi toward +Z.
- `Scene.patch(...)` writes a `BlockoutPatch` (floor colour, no collider). **Patches are never turned**;
  the map reads them as axis-aligned rectangles (the layout un-turns a turned passage's path).
- A patch is drawn one depth step in front (`lies_on` 1), and from about 10 m away that step is more than
  0.3 m: anything low standing on a patch needs `lies_on` 2 (2026-12-01: the bog's stones vanished).
- `s.material("name")` = `res://resources/materials/name.tres`; `s.sub(kind, props)` returns a
  `SubResource` reference; `s.node(name, kind, parent, props, instance=..., paths=[...])`.
- Values go in as strings: `num()`, `vec2()`, `vec3()`, `color()`.
- `CPUParticles3D.emission_shape`: **3 is a box**, 2 is a sphere's surface (2026-12-01: the fountain's
  motes used 2 by mistake).

## Rooms (`room.py`)
- `Room(file, root_name, kind, size, final, seed, cells, sides, fence_y, first)`; `cells` as `(x, z, width,
  depth)`; `sides` bits 1 N, 2 E, 4 S, 8 W; `fence_y` stands the fence on a raised floor; `first=False` keeps
  a room from starting a run. `prop`, `tilted` and `spawn_at` take `y=` for things on a raised floor.
- Ramps: `ramp(s, name, parent, low_edge, yaw, angle, height, width, material)` (in `graveyard_rooms.py` and
  `estate.py`). A floor a player must not vault onto needs more than `jump_height` + `vault_max_height`
  (3.7 m with neutral stats); class actions go higher anyway.
- A ramp laid across a narrow band has its foot near the band's edge and can only be met from the side: lay
  it along the wall it climbs (2026-12-01, gallows hill).
- A door sits in the middle of every cell edge on the outline; a **lane** 10 m in from each door (radius
  2.2 m) stays free. `free()` respects lanes; a forced `prop()` or `thing()` asserts it is off them.
  Move a landmark rather than loosening the assert.
- `spawns()` puts a tombstone 1 m behind every other spawn (risers break it).
- `thing(path, base, x, z, ..., y=)` places any scene among the props; `pot(x, z)` a pot with the graveyard's
  finds; `loot(pots, coffins)` scatters pots and sealed coffins on free ground. Call `loot` last, so the
  other props keep their seeded places.
- The room's root is written at `save()`: add to `r.root_props` (and `r.root_paths` for node paths) before.
- A hole in the ground: `r.root_props["pits"]` (`Array[Rect2]`); the layout cuts its ground, the room brings
  floor and walls (the mass grave).
- Every `CPUParticles3D` is written with `cast_shadow` off; `mesh(..., shadow=False)` for ghosts and glows.
- Melee models strike with -Y (tip -Z). Lying or leaning ones placed by hand need their own roll.
- Rooms have no paths or lanterns of their own; the layout lays paths in from the doors it uses.
- **Islands** (`beach.py`'s `Island(Room)`, `fence=False`): things go only on dry land (`free` checks the outline and keeps 1.2 m from the shore, and `ground` lists raised areas to keep off). Choose the portal spot and the light shafts first, in `__init__`, while there is room: chosen last, the cove had none (2026-12-04).
- A `SandIsland`'s outline is in the island's (x, z); an island needs a sand ring of about 5 m round any terraces, or its spawns find no room (palm hill, 2026-12-04).

## Creatures (`beach_enemies.py`, `familiars.py`)
- Parts go onto the skeleton's joints by path (`Pivot/Model/Hips/Torso/Head`). An arm hangs down at rest: a gun is
  turned `rot_x(-90)` to lie along it and points ahead once the arm is up (`SkeletonAnimator.Style.GUN`).
- The `ooze_*` materials glow (neon); living things take matt toon colours (`paint_*`, `balloon_*`, `belly`).
- `BonePile` pieces are taken from `Pivot/Model`; a flying one needs the ground looked up.

## Items (`items.py`)
- Point values are read from `scripts/items/item_values.gd`, so they never drift.
- `write_item(id, name, desc, kind, [line1, line2, line3], budget=..., category=...)` asserts each line
  is worth the slot's budget (hats 25, accessories 22, hands 20 at F; see DESIGN).
- Body armor: `KIND_ARMOR` with `effect=` (its effect's resource) and `lowest=` (first tier), budgets in
  `ARMOR_BUDGETS` by cells.
- `add_entries(table_path, ids, weight)` adds loot entries; check `loot_tests` counts afterwards.
- A boss's own item needs `boss_tier`: it drops only at that tier and is never made below it; the Blacksmith raises it higher (2026-12-04).

## Instances changed inside
- `Scene.text()` writes `[editable path="..."]` for every instance a scene adds to or changes inside (a weapon in a model's hand, an override of a turret's part), also for nodes appended to `s.nodes` by hand. Without it the export drops them (2026-12-03). A scene written by hand needs the line itself.

## Shell quirks met while writing generators
- A heredoc with nested quotes can break the shell's parsing ("unexpected EOF"): write such a patch script with
  the Write tool and run it.
- The Bash tool collapses `\\` to `\` even in a quoted heredoc. Python written through a heredoc should
  avoid backslash escapes (use `chr(10)`, `chr(92)`), or be written with the Write tool.
- Some old files mixed CRLF and LF; read with universal newlines and write with `newline="\n"`.
- Run Python with `-I`; scripts add their own folder to `sys.path`.
