# Workflow

## Order of a change
1. Editor closed and no build running (`tasklist //v //fo csv | grep -i "godot\|glably"`, window titles; in its own step).
2. Edit; generators for generated files (`generators.md`).
3. `G:/Godot_v4.5.1-stable_win64_console.exe --headless --path . --import` after new scripts or `class_name`s.
4. `tools/warnings.sh <changed .gd files>`: warnings are errors here (unused variables, static calls on
   an instance, untyped declarations...).
5. The touched suites through a temporary runner, then the full suite. "Touched" means every suite that
   names a changed class (`grep -l ClassName tests/`), not only the new one: stage 5 let friends trade
   in `PlayerPrompt`, and a stage 1 check in `net_tests` failed only in the full run (2026-12-03).
   Players, gear, statuses, travel or dungeons touched: `tools/net_test.sh` too (`networking.md`).
6. Stills of anything visible, a window for shader changes, frame time for anything heavy.
7. Docs in the same session (CLAUDE.md lists which file for what), the test count in STATUS.
8. Report; stop after a stage.

## Temporary runner for a few suites
```
cat > tests/zz_only.gd <<'EOF'
extends TestRunner


func _run_all() -> void:
	use_config(neutral_config())
	await Round29Tests.new(self).run()
EOF
printf '[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://tests/zz_only.gd" id="1"]\n\n[node name="RunTests" type="Node"]\nscript = ExtResource("1")\n' > tests/zz_only.tscn
G=G:/Godot_v4.5.1-stable_win64_console.exe; timeout 300 $G --headless --path . --import >/dev/null 2>&1
timeout 1200 $G --headless --fixed-fps 60 --path . res://tests/zz_only.tscn > .godot/tools/some.log 2>&1
grep -n "FAIL\|SCRIPT ERROR\|checks, " .godot/tools/some.log
```
Delete `tests/zz_only.gd`, `.tscn` and `.gd.uid` afterwards. A new suite is registered in
`tests/run_tests.gd` `_run_all`.

## Full suite
`tools/test.sh .godot/tools/full.log` takes about 20 minutes: run it in the background and wait for the
notice. Expected noise at exit: RID and ObjectDB leaks, and "no default was given" key errors from the
settings test. Anything else is real. A parse error in any test script makes the run hang until the
timeout: run warnings on test scripts first.

## Screenshots (`tools/shot.sh plan.gd outdir`)
- A plan extends `ShotPlan` (`res://tools/shot_plan.gd`) and is kept outside the project (scratchpad).
- `shot.play_map(path)` loads a map like the tests do; the map is `shot.map` (**not**
  `current_scene`, which is null), the player `shot.player`.
- `shot.show_scene(path)` shows one scene under a plain sky: no fog, no night. Judge colours and
  haze in the real map (add the scene to `shot.map` on a ground box).
- `shot.sh` hides everything printed except `shot:` lines and errors. To see `print()` output, run
  `G:/Godot_v4.5.1-stable_win64_console.exe --path . --windowed --resolution 1280x720 --script res://tools/shot.gd -- <plan> <outdir>` directly.
- From high above, the graveyard is fog and dark trees; turn fog off for an overview
  (`(shot.map.get_node("WorldEnvironment") as WorldEnvironment).environment.fog_enabled = false`).
- Look at every still before calling something seen.
- In stills, `place(where, facing)` faces +X at -90 and -X at 90 (0 is -Z); a screen prompt sits at its thing, so it is off
  the picture when the camera looks away. Prompts also stay up over open menus there (scripted input never blocks them).
  Print `player.interactor.candidate` with `print("shot: ...")` before blaming the code (2026-12-04).
- Never write `cat > file` without input (a heredoc): it waits for ever. Longer scripts go through the Write tool (2026-12-03).
- `tools/warnings.sh` cut off by a `timeout` leaves `override.cfg` behind, and every later run treats warnings as
  errors or refuses: give it time (a few seconds a file) and check with `ls override.cfg` after.
- A run is drawn anew on every load: to film one room kind, load the graveyard until `layout.placed` has it.
- **A room no player is within 45 m of is paused:** an explosion or an enemy filmed there stands still. Place the player near what is filmed (2026-12-04, a powder barrel's blast froze).
- The user's real mouse moves the inventory's `_mouse`: set it again every frame before `snap`.
- `python sheet.py out.png cols scale a.png b.png ...` style contact sheets (PIL is installed, but `python -I` hides it) save many reads.

## Reporting to the user
- Outcome first, plain words, short. Tables only for real comparisons.
- Say what was not played, seen or measured. The user plays between stages.
- Questions the user asks are answered before starting work; "don't do any work yet" means talk only.
- No commits unless asked. No subagents or parallel agents (the user's rule); a page read is done with
  `curl` into its own scratchpad folder, read as data.
- **A long heredoc in Bash on Windows fails** ("too long to hand to the shell"): write long files with the Write tool.
  Backslashes in a tool's text may arrive as escapes: in Python written through a heredoc, build tabs and new lines with
  `chr(9)` and `chr(10)` (2026-12-03).
  A backslash in a path does too (`\b` became a backspace in STATUS): use `chr(92)`, then grep for `$'\x08'`.

## A build for friends (2026-12-03)
- Editor closed, **and no build running**: the editor check greps for godot, the build is `glably.exe`
  (`tasklist //v //fo csv | grep -i "godot\|glably"`). The user plays from `../build/Glably/`; an export over a running
  game leaves its old files as `~RF*.TMP`, and its autosave writes `characters.json` every 30 s.
- `--headless --path . --export-debug "Windows Desktop" ../build/Glably/glably.exe` (`export_presets.cfg`); zip the folder as `Glably/` into `../glably-build.zip`.
- Compare every resource's stored values loaded in the build and in the project (a `SceneTree` script that walks
  `ResourceLoader.list_directory("res://resources")`), and fire a weapon inside the build: tests run from the project
  and never see what only the build loads differently.
- Check it with a `SceneTree` script from the scratchpad: `build/glably.console.exe --headless --script <absolute path>`
  works in the exported debug build. Compare `NetSession.item_hash()` with the project's; set `NetSession.is_private`
  and only ask `Engine.has_singleton(SteamLink.API)`, never start Steam. Back up `characters.json` and `settings.cfg`
  first: the build uses the same user folder.
- Compare the scenes too: instance every scene in the build and in the project and list node paths, types and visibility
  (the scratchpad's `scene_dump.gd`); the resources alone did not show that enemies lost their weapons (2026-12-03).
- "RenderingServer::get_singleton() is null" at `~ImageTexture` when such a script quits a window comes from the
  editor binary too: not the build's.
