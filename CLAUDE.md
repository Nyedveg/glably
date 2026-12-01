# Glably

Hub-based online action RPG in Godot 4.5.1 (Forward Plus, GDScript). Third person, modern PS1 look, no texture files. The player is a slime whose shape is its class: octahedron (wizard), sphere (rogue), cube (knight), torus (brute), cone (marksman).
Current stage: a playable prototype (systems listed in STATUS under Done). The game starts in Glably's Estate, the lobby, with doors to a test map and the Haunted Graveyard. The graveyard has three kinds of skeleton that come back after a while; there is a second player for testing, no boss and no networking yet.

@docs/PROJECT_STRUCTURE.md
@docs/STATUS.md

Read when relevant:
- `docs/DESIGN.md`: classes, attributes, tiers, item values, every item, special, set, pet and artifact, drops, map layouts.
- `docs/ARCHITECTURE.md`: tick order, casting, inventory, combat, blocking, vaulting, classes, rendering, how to extend.
- `docs/DECISIONS.md`: why things are the way they are.

## Keep the docs current
`docs/` exists so that nobody has to rescan the project. In the same session as a change:
- file added, moved or removed: update `docs/PROJECT_STRUCTURE.md`
- items, classes, numbers or map layouts changed: update `docs/DESIGN.md`
- data flow or extension point changed: update `docs/ARCHITECTURE.md`
- non-obvious choice made: add a dated entry to `docs/DECISIONS.md`
- work finished, or a problem found: update `docs/STATUS.md`

## Hard rules
1. **Input → simulation → visuals, one way only.**
   - Only `LocalInputSource` reads `Input` for gameplay. The camera reads look input, but reaches the simulation solely through `InputFrame.aim`. `scripts/debug/` may handle debug keys.
   - The simulation takes one `InputFrame` per physics tick, plus queued `InventoryCommand`s, `TradeCommand`s, `MerchantCommand`s and class changes. It does not know about the camera, the UI or devices.
   - Visuals and UI read state and signals. They never change the body, the collider, stats or the inventory.
   - Hits are tested at the simulated position, never at a hand or weapon model.
   - Hands and worn items never touch the environment.
2. **Future multiplayer (authoritative server).**
   - Gameplay state changes only inside the physics tick and depends only on `InputFrame`s, config and the world. No wall-clock time, and no unseeded randomness (critical hits, dodges and loot use seeded generators; pure looks may use real randomness).
   - `InputFrame`, `InventoryCommand`, `TradeCommand` and `MerchantCommand` data is untrusted. Validate in `from_dict`.
   - Items move only through `Inventory.apply`, in trades `Inventory.swap`, and with merchants `Inventory.exchange`. All succeed completely or change nothing. New items come in through `Inventory.pick_up` and `wear_from_ground`.
   - `InputActions.BUTTONS` order is a wire format. Append only.
3. **Spells and combos (fighting-game style, no ability keys).**
   - Every gameplay press goes through `InputBuffer`. Movement marks presses as consumed but never deletes them.
   - Spells are input sequences entered while Shift is held and performed on release. They come from the worn special (`SpecialData.moves`, at most 3) and from scrolls and cantrips in the hotbar (`ConsumableData.spell`), at most 12 in all, each listed once. Don't add dedicated ability actions. Keys 1 to 9 use consumables; on a scroll or cantrip the key only shows how to cast it.
   - Casting presses must never leak into movement or attacks.
4. **Tuning values live in resources** (`MovementConfig`, `AttributeConfig`, `AttackData`, `ItemData`, `ClassAction`...) or exports, not in code.
5. **Nothing may weaken knockback.** No attribute, item, armor or dodge. Being thrown around is the point of the game.
6. Damage goes through `Stats.take_hit(Hit)`. Only `Player.refresh_stats()` writes bonuses into the player's `Stats` and motor.

## Conventions
- Static typing everywhere. `untyped_declaration` is a compile error in this project.
- Work the ponytail way (`.claude/skills/ponytail/SKILL.md`): the smallest complete change, reuse before writing, no abstraction nobody asked for, one small test for logic that is not trivial, and end replies with what was skipped or not checked.
- Work alone, one step at a time: no parallel agents or subagent workers in this project (the user's rule since 2026-11-30).
- Small, single-purpose scripts; `@export` for tunables; `##` doc comments on classes and public methods.
- Scenes and resources are text (`.tscn`, `.tres`). Keep the `.uid` files next to scripts and shaders.
- Opaque meshes use `shaders/toon.gdshader` through a material in `resources/materials/` (exceptions: artifact skins and metal bodies). New spatial shaders include `shaders/ps1.gdshaderinc` and snap their vertices. No texture files; patterns are procedural.
- Groups: `players`, `world_items`, `map_targets`, `map_patches`, `builds`, `interactables`.
- Physics layers: 1 world, 2 players, 3 triggers, 4 hittable, 5 physics objects, 6 bounds (invisible map edges only bodies meet). Render layers: 1 world, 2 own character, 3 items on the ground, 4 other players; everything is on exactly one (`VisualLayers`).
- The colour of an item's frame, name and mark always means its tier. A red background means "not for your class", and nothing else does. The kind of gear is a shape (`ItemFrame`). Tiers are drawn with `TierMark`. Consumables have a size instead of a tier, in the colour of its pair of tiers; oozes have neither.
- Items are made on a value budget: three lines (`bonuses`, `secondary`, `tertiary`), each worth the slot's budget in `ItemValues` points (see PROJECT_STRUCTURE). A test checks every item at every tier.
- The game renders at 640 x 360. Size UI for that. Text uses `PixelFont`, stats have a `StatIcon`. Button commands are always drawn with `CommandArrows`, never written out.
- Damage reduction and drop bonuses (`StatBonuses.RESERVED`) are rare and low: only on complete sets and artifacts.
- Don't overwrite or reorganise existing files without asking.
- Before editing, check that the Godot editor is closed (see `docs/STATUS.md`). Never close it yourself.

## Before calling something done
Run the tests and the import check (commands in `docs/STATUS.md`). Both must be clean. Shader changes also need a windowed run, because headless only checks their syntax.
