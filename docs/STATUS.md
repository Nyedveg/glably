# Status

Last updated: 2026-11-30

## Commands
Godot 4.5.1 is `G:\Godot_v4.5.1-stable_win64.exe` on the desktop and `D:\...` on the laptop; `..._console.exe` prints to the terminal. Run from the project root.
```
G:\Godot_v4.5.1-stable_win64_console.exe --path .                                                        # play (starts in Glably's Estate)
G:\Godot_v4.5.1-stable_win64_console.exe --headless --path . --import                                    # after adding scripts or class_names
G:\Godot_v4.5.1-stable_win64_console.exe --headless --fixed-fps 60 --path . res://tests/run_tests.tscn   # tests; exit code = failures
```
- **Warnings** do not print headless. Create a temporary `override.cfg` with `[debug]` and `gdscript/warnings/<name>=2`, run the tests, then delete it.
- **Shaders:** headless only parses them. Check in a window (`--windowed --resolution 1280x720`). A fullscreen project setting may override that, so scale mouse positions by `get_final_transform()`.
- **A test script that fails to parse makes the headless run wait forever** instead of quitting. Run the tests under `timeout 1200` (Git Bash) and read the end of the log. After new `class_name`s, run `--import` first.

**Close the Godot editor before editing files from outside it** (`tasklist | grep -i godot`), or reload the project before saving in it. An editor that stayed open while `toon.gdshader` gained new shader globals could not compile it, and its next save stripped the colours from 14 materials. Empty-looking materials mean that happened. The user closes the editor; never close it yourself.

## Controls
| Input | Action |
|---|---|
| Play (title) | three pedestals in the estate's main room, a card below each. Click a full one to play it (the character starts on its pedestal), or an empty one to make a new character. Delete (button or key) twice empties one; Escape goes back; left, right and Enter work. Graveyard (title): the last ten characters gone, by level or renown |
| Esc, Start | escape menu: resume, statistics (records and every stat, with tooltips), settings (keys, sound, picture), main menu, quit. The game goes on underneath |
| Mouse, right stick | look; a click grabs the mouse |
| WASD, left stick | move |
| Space, A | jump. Held near a ledge: vault |
| Ctrl, C, B | crouch, slide |
| Class action | Wizard: jump again in the air. Rogue: same direction twice. Knight: attack while blocking. Brute: crouch, then jump. Marksman: always on |
| Left click, RT | attack; held, it repeats. In the air, melee hits that land keep you floating |
| Right click, LT | with a primed throw (flask, scroll, cards, chain, grapnel): aim, with an arc and a ring where it lands. Otherwise: block (shield), special attack (melee), zoom (ranged or unarmed) |
| Shift, LB | hold to enter a spell, let go to perform it; a panel slides up with every spell of the worn special and of the scrolls and cantrips in the hotbar |
| 1 to 9, d-pad | use the consumable in that hotbar slot (the d-pad has 1 to 4). On a scroll or cantrip a notice says to hold Shift to cast it |
| E, X | pick up (consumables go into a free hotbar slot), poke the player beside you, talk to Gobšas (his swaps open beside the inventory), use a door, or use a pedestal to switch character (Escape goes back). Held on an ally who is down: revive (3 s). Held while down: give up (5x faster; a hold from before must be let go first) |
| Q, right stick click | equip the item on the ground (wear it, or put consumables into the hotbar). In the open inventory: drop the item under the mouse |
| T, Y | trade with the player beside you. Right click or drag to offer; click an offered item to take it back |
| I, Back | inventory: equipment slots and attributes, hotbar and bag at the right edge. Drag to move; right click to equip, swap or take off; Shift and a click to use a consumable where it is; drag onto the game, or Q, to drop. With Gobšas: right click or drag items into his box to trade up |
| + and - (also the number pad) | zoom the minimap |
| F1 to F9 | damage, spend gloop, reset, overlay, class selection (the character becomes a new one of that class; Escape leaves), level up, highest level, eat every ooze that fits, creative menu (every item by kind at any tier: click into the bag, right click to wear; F9 or Escape closes) |

## Done (by system; the history of each round is in DECISIONS)
- **Movement:** walk, jump, crouch, slide, wall slide, wall jump (price rising per jump since the floor), dash (one in the air), vault, steps up to 0.35 m, air momentum, slide jumps that cost speed.
- **Camera and look:** third-person camera with zoom; PS1 look (640 x 360, vertex snap, dither, 15-bit colour); slime shader; decal shadows.
- **Classes:** five, with attributes, levels to 20, renown beyond, an action each, oozes up to double, a selection screen.
- **Combat:** melee, ranged, special and repeating attacks, weapon paces, magic weapons and special attacks that cost gloop, shield block and bash, projectiles, hitscan guns and a shotgun, fireball knockback, physics objects, damage types (physical and magic damage bonuses), critical hits, soft-capped dodge and resistances, armor as a second pool, damage numbers with sums (physical white, magic pale blue), impacts, physical resistance from Hardness. Round 22: weapons built on primitives (`resources/weapons/`) with damage and reach factors; status chance, lightning chains, flurries, cooldowns, thrown alts, held cone attacks, piercing shots; bleeding, burning, stun; air attacks that float while hits land; shots that leave the hand and fly straight with a trail; guns with a muzzle flash and impacts, also on walls.
- **Casting and specials:** casting on release, 18 specials (Arcane Focus, pact, chalice, cloak, flask, deck, horn, reliquary, banner, totem, two trophies, chain, quiver, pouch, two manuals, grapnel); three scrolls (used up unless Arcane Focus is worn) and three cantrips (Mote, Salve, Feather) cast from the hotbar. Statuses: taunt, marks, heals, slow fall, invisibility. Builds: sentry, post, banner.
- **Items:** 14 tiers on a value budget of three lines; slot rules; 37 items (two sets with looks and buffs, three artifacts with skins); consumables in seven sizes without stacks; a hotbar of nine; two pets; loot and drops; F9 creative menu; Gobšas's swaps and trade-up.
- **Inventory:** one 236 px panel at the right edge: the ten equipment slots around a small live view of the character, the attributes as small numbers, the hotbar of nine and the bag; drag and drop; Q drops the hovered item; wearing from the ground; trades between players.
- **Item cards:** left of the panel at the item's height; changes in green and red; weapons show their damage large with what each attribute adds; Shift adds the worn item's card on the left; the description comes last; hidden while dragging; green upgrade arrows on bag items.
- **World:** the test map; Glably's Estate (pedestals, slide hall, parkour, courtyard, Gobšas, Pudding); doors between them that keep the character; one shared shell scene; pots; strawman; big ooze boss; second player.
- **UI:**
  - HUD: blobs, experience line, slots, casting panel, buffs.
  - Explored minimap with floors.
  - Prompts on the screen; nameplates and enemy bars in the world.
  - Start, escape, settings and statistics menus; pixel font and icons.
- **Death and saving:** permadeath with 30 s to be revived (or give up); game over screen; graveyard of ten; three saved character slots (autosave; unreadable files kept aside).
- **Sound:** 36 chiptune sounds from our own sound chip, heard from the character.

**Tests:** 3064 headless checks, all passing. Each part of round 22 passed with the default warnings as errors (except `unused_signal`, which `class_action_runner.gd` and `interactor.gd` trip) before it was merged; the merged whole has not had that run. The optional `unsafe_*` warnings were never on.

**Deliberate bugs:** 501 were put into copies of the project in earlier sessions, the last run in round 14.
- **Rounds 13 and 14:** of 75, all but one are caught; the exception only changes drawing (a tier mark on consumables). 11 needed new checks.
- **Round 12:** all 34 are caught, 7 after new checks.
- **Harmless, uncaught:** seven, made harmless by other code:
  - a banner healing for 0;
  - a repeat armed by a click already let go;
  - two in the ledge code (the jump press, the angle of the top);
  - three in class actions (`leave` of both jumps, the charge after a jump).

**Measured:**
- **Slides:** a long slide reaches 20.6 m/s and stops 34.8 m after the foot. From 16 m/s after 2 s, a held slide is at 4.0 m/s and slide hops at 8.8.
- **Reach:** a jump plus a vault reaches 3.4 m.
- **Frame time** (1920 x 1080, RTX 3060, frame cap off, round 13): 2.9 ms in game, 3.9 with 40 items, 4.7 with the menu open, 6.0 with cards and Rainman.
  - Round 9 against just before it: 3.3 / 4.5 / 5.4 / 6.8 against 2.8 / 3.75 / 4.5 / 5.8 ms, with another Godot game open. Its 22 pickups cost about 0.3 ms, and the glow of 40 items 0.2.
  - Round 13's menu first cost up to 2.7 ms more by projecting the character for every slot.
  - Intel Iris Xe on battery: 21 to 26 ms (older).

## Working rule (from the repeated fixes found 2026-11-29)
Play a change by hand before the next round builds on it. Most things below were only seen in still pictures, and several were redone a round later: the inventory 4 times, card placement 5, the experience line 3, stacks 4. Keep the HUD shapes (blobs, experience line) and the item numbers as they are unless the user asks.

## Not verified
- **Round 22, nothing played by hand or seen in a window after merging:**
  - the air float (0.35 s, then 0.6 s per hit, 1 m/s) and its feel;
  - the new hand motions (thrust, flurry, claw, channel, flick) and the stun, which has no look beyond its status picture;
  - bleeding, burning and stun numbers, cantrip balance;
  - trails, the muzzle flash, impacts on walls, shots from the hand at a large size and from the left hand, the gun pointing at the crosshair, the shot without a raise before it;
  - the one-panel inventory (seen only in its builder's stills at 640 and 860 x 360), Q to drop, the damage block, the worn card on the left;
  - the nine-slot bottom bar, the cast hint's key cap, the cast panel with 12 spells;
  - the charm and Arcane Focus models and Mote's bolt;
  - the pet's new following, the upright lean, the number colours.
- **Feel, never played by hand:**
  - the estate (slopes, parkour fairness, hall darkness, the pedestal view on other screen shapes);
  - pets in motion, and whether their numbers are fair;
  - Gobšas's idle and the fairness of his swaps;
  - halved weapons, and builds without attributes;
  - the paces (Crossbow and Fire Staff one shot a second, Blunderbuss one every two);
  - the smaller Brute (1.35 at its class maximum), lower dodge and resistance at class maximum (Marksman 20%);
  - the redesigned items; 8x item value without real enemies; a Void+ Fire Staff;
  - faster projectiles and hitscan, the Blunderbuss and its reload, the turret's faster bolts;
  - 30 s down and a 3 s revive, the big ooze;
  - specials (chalice heal, marks and Call, taunt length, banner reach, chain and grapnel throws, how slow Aloft is, cloak length);
  - jelly and post heals, the strawman's speed and hits;
  - armor, gloop costs, Rainman, the poke, repeating attacks, Kicking Crossbow recoil, Downhill Stone, wall slide, vault, block, knockback, attack timing, hand springs;
  - no stacks, the rising wall jump price, giving up at 5x.
- **Sound:** no sound has been heard by anyone; all were checked by numbers. That includes the charge hum, launch, slam, knock, softer slide, wind, volumes, the mix in a fight, and the audio settings.
- **Looks, seen in still pictures only:**
  - impacts and facing streaks in motion; the swing trail at speed;
  - screen prompts, statues, slot cards, the down text, the game over screen and graveyard;
  - arc, puddle, bars, pips, sparks, tracers, the rope;
  - two-handed holds, the dimmed map in the house;
  - whether green, teal and blue tiers are told apart everywhere.
- **Steps:** tried on flat boxes of 0.3 and 0.6 m, head on only. Not on the estate's stairs, at an angle or crouched; the 0.15 m forward pop is unseen in motion.
- **Travel and saves:**
  - the round trip estate → testing grounds → estate ran once in a window (tests use `Travel.dry_run`);
  - saving on closing the window and on Quit was never tried in a real run;
  - old saves with stacks were only read in tests.
- **Devices:**
  - a physical gamepad (the inventory, trading and creative menu need a mouse; hotbar slots 5 to 9 have no gamepad button);
  - settings on another machine;
  - window mode and V-sync were only set headless.
- **Performance:** frame time since round 10, and on integrated graphics.
- **Network:** trading between two real players (there is no network).
- **Editor:** the look of `@tool` pieces in the editor; pickups build their model at run time, so the editor doesn't show them.

## Known issues
- **Items:**
  - The hotbar holds nine consumables and is not refilled from the bag.
  - Gobšas's trade-up refuses scrolls, though they now have tiers.
  - Below C, items whose first line is a percentage lose up to 19% of their value (Spiked and Oven Mitts, see DECISIONS).
  - Item lines are rounded to 4 decimals in the files, so values differ from the budget by a hair.
  - Old saved oozes (tier A) count as Large (3 points).
  - Drop rates are placeholders; sets and artifacts drop nowhere.
  - Rare animated skins stand still in icons.
- **Estate and maps:**
  - The estate is a blockout: flat roof, no arches or stained glass, a gap of light where the window piers meet the roof.
  - Gobšas only idles.
  - The parkour course has no wall-jump pair, and the estate's walls can be wall-jumped.
  - Travelling resets health, gloop and statuses and leaves dropped items behind.
  - A character starting on its pedestal stands in its reach, so "Switch character" shows at once.
  - The pedestal view is framed for normal sizes: a large Brute's statue is cut off.
  - Vaulting opens shortcuts in the test map.
  - A map floor must be marked with a `MapFloor` box (unmarked levels show the topmost surface); floors cannot be turned.
- **Movement:** stepping up moves the body up to 0.15 m further than its own way in that tick, at once.
- **Enemies:**
  - The strawman and the big ooze walk straight at their target without pathing; the big ooze has no attacks of its own.
  - Enemy bars show only while hurt or carrying a status (bosses always).
- **Pets:** they don't path around walls and can cut through them sideways.
- **Combat:**
  - A primed throw takes the right button, so a Knight can't block until it is thrown or replaced.
  - Chains have no look; no HUD shows a cooldown.
  - A stunned player can't use the hotbar or interact either; an attack already in its windup still strikes when a stun begins.
  - An explosion carrying a chain chains from every victim.
  - The staff's fireball appears at the hand, about 1.2 m behind the gem: the muzzle is the grip.
  - A held cone attack keeps its user floating in the air while it hits, like melee.
  - Cards and upgrade arrows don't know held cone attacks (damage per second would be damage / interval).
- **Saving and settings:**
  - Characters are saved per machine in `user://characters.json`. A slot with an unknown class reads "Cannot be read" until deleted; unknown items are left out.
  - Slots can't be deleted with a gamepad, and slot previews show weapons, not the hat.
  - Leaving while down ends the character; a crash while down brings back the last save.
  - Settings are per machine in `user://settings.cfg`. A bad binding is undone with Reset keys, or by deleting the file.
- **Looks:**
  - Accessories can't be seen in the golden opaque body; the faceted wizard shows them several times.
  - Slime hands can't be seen through the slime body (transparent objects are missing from the screen copy).
  - Hats sit on the tip of the cone and look large on the Marksman.
  - Long weapons stick out of the smaller character view in the inventory (the crossbow's tip, the shield's edge).
- **Sound:** no music, so the Music slider does nothing. Footsteps, statuses, projectiles hitting walls, the strawman's swing and trading are silent. All sounds are rendered when the start menu opens (about 0.2 s).
- **UI:**
  - The stats page has room for one more line, and tooltips need a mouse.
  - The upgrade arrow judges by item value points (weapons by normal-attack damage per second). Set bonuses, effects and pets' attacks are not counted, so it is a hint.
  - The character view shows only the front and does not turn.
  - The bottom bar now stays up beside the open inventory where it fits (it sinks with a special's moves), and the item cards cover it at 640.
- **Windows:** Sticky Keys opens after five Shift presses in a row; it can be turned off in Windows.

## Not started
The 22 new weapons on the primitives: Greatsword, Battle-axe, Morning Star, Spear, Club, Rapier, Handaxe, Mace, Claws, Throwing Knives, Tome, Staff and Wand in Fire, Frost, Storm and Arcane (the Fire Staff exists), and the Musket. Real enemies, bosses and events that drop sets and artifacts; drop rates; networking; a hub; saving the world (only characters are saved); names chosen by players; music.

The project is a git repository at `D:\Glably\glably` (GitHub `Nyedveg/glably`, branch `main`). `G:\Glably\glably` is the old copy from before the move.
