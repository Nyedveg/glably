---
name: glably
description: >
  How work on Glably (Godot 4.5.1 GDScript, PS1-look slime action RPG) is done here, and the mistakes
  already made once. Use for any task in this project: generating or changing scenes, props, rooms or
  maps (tools/generators), writing items, shaders or effects, enemies and dungeons, tests and
  screenshots, measuring or improving performance, and before reporting work as done.
---

# Glably

CLAUDE.md holds the rules; `docs/` holds the game (STATUS, DESIGN, ARCHITECTURE, DECISIONS,
PROJECT_STRUCTURE). This skill holds the *how* and the lessons learned. Load the reference that fits
the task before starting it:

| Task | Read |
|---|---|
| Scenes, props, rooms, the estate, anything a generator writes; new items | `references/generators.md` |
| Running checks, temporary test runners, screenshots, docs, reporting | `references/workflow.md` |
| GDScript or Godot behaving oddly; writing tests | `references/godot-pitfalls.md` |
| Shaders, effects, looks | `references/shaders.md` |
| Frame time, anything that runs per frame or per tick, big scenes | `references/performance.md` |
| Combat, targeting, loot, enemies, dungeons | `references/game-rules.md` |
| Anything another player should see, or that one machine tells another | `docs/NETWORK.md`, `references/networking.md` |

## The rules that cost the most when forgotten
1. **Generated files are rewritten by their generator.** Change the generator in `tools/generators/`, run it, and compare every file before and after (`references/generators.md`). An edit made only in a generated `.tscn` is lost on the next run.
2. **Check the editor first, in its own step:** `tasklist //v //fo csv | grep -i "godot\|glably"`. The Project Manager and a "glably (DEBUG)" run from the editor are fine; an open editor is not, nor a build (`glably.exe`) before exporting over it. Never close either yourself.
3. **Rotations:** in `tscn.py`, a positive pitch (`rot_x`) lowers a piece's **+Z** end. Gable boards: the one at +Z gets a positive pitch, the one at -Z a negative one. The well and an awning were upside down because of this.
4. **Measure, don't guess:** frame time uncapped with wall-clock time, not the Performance monitors (`references/performance.md`).
5. **Things that run every tick must skip when idle.** Hundreds of pots, stats and sleeping enemies once cost 7 ms a frame.
6. **Tests and the import check before "done"**, warnings on the changed scripts, and a window for shader changes. Report what was not checked.
7. **Animation is 12 poses a second** through `PoseClock`; effects, positions and UI stay smooth.
8. **Plain language to the user**, outcome first; stop after each stage so they can play.
9. **A scene that adds or changes nodes inside an instance marks it `[editable path="..."]`** (the generators do it): the export packs every scene again and drops the rest. Every enemy lost its weapon in a build (`references/godot-pitfalls.md`).

## Keeping this skill current
When a mistake is found or a non-obvious fact is learned (a sign convention, an engine quirk, a test
trap), add one line to the matching reference, with the date. Keep lines short; this is a checklist,
not a diary. Facts about the game itself belong in `docs/`, not here.
