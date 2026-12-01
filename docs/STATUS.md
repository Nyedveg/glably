# Status

Last updated: 2026-12-01

## Commands
Godot 4.5.1 is `G:\Godot_v4.5.1-stable_win64.exe` on the desktop and `D:\...` on the laptop; `..._console.exe` prints to the terminal. Run from the project root.
```
G:\Godot_v4.5.1-stable_win64_console.exe --path .                                                        # play (starts in Glably's Estate)
G:\Godot_v4.5.1-stable_win64_console.exe --headless --path . --import                                    # after adding scripts or class_names
G:\Godot_v4.5.1-stable_win64_console.exe --headless --fixed-fps 60 --path . res://tests/run_tests.tscn   # tests; exit code = failures
```
**Tools** (Git Bash, from the project root; logs and pictures go to `.godot/tools/`, ignored by git; they find Godot on G: or D:, or `GODOT`):
```
tools/test.sh [log]                 # import, all tests under timeout 1200; prints failures and the summary; exit code = failures
tools/warnings.sh [file.gd ...]     # default warnings as errors (except unused_signal), parse-checks the files (default: changed since the last commit); prints res://file:line: message
tools/shot.sh plan.gd [out dir]     # screenshots at 640 x 360 from a ShotPlan script kept outside the project (see tools/shot_plan.gd and tools/shot.gd)
```
- **Warnings** do not print headless; `tools/warnings.sh` makes them errors in a temporary `override.cfg` that it always removes. `unused_signal` stays off because signals emitted from other classes (`Player.warp_requested`, `failed`, `got_poked`, `used`) are a pattern here.
- **Shaders:** headless only parses them. Check in a window (`--windowed --resolution 1280x720`). A fullscreen project setting may override that, so scale mouse positions by `get_final_transform()`.
- **A test script that fails to parse makes the headless run wait forever** instead of quitting. Run the tests under `timeout 1200` (Git Bash) and read the end of the log. After new `class_name`s, run `--import` first.

**Close the Godot editor before editing files from outside it** (`tasklist | grep -i godot`), or reload the project before saving in it. An editor that stayed open while `toon.gdshader` gained new shader globals could not compile it, and its next save stripped the colours from 14 materials. Empty-looking materials mean that happened. The user closes the editor; never close it yourself.

## Controls
| Input | Action |
|---|---|
| Play (title) | three pedestals in the estate's main room, a card below each. Click a full one to play it (the character starts on its pedestal), or an empty one to make a new character. Delete (button or key) twice empties one; Escape goes back; left, right and Enter work. Graveyard (title): the last ten characters gone, by level or renown |
| Esc, Start | escape menu: resume, records (level, damage, distance, oozes; kills by kind; drops by tier), settings (keys, sound, picture), main menu, quit. The game goes on underneath |
| Mouse, right stick | look; a click grabs the mouse |
| WASD, left stick | move |
| Space, A | jump. Held near a ledge: vault (not while crouch is held) |
| Ctrl, C, B | crouch, slide |
| Class action | Caster: jump again in the air (twice from level 10, three times from 20). Assassin: same direction twice. Tank: crouch, then jump. Ranger: always on. Every class with a shield: attack while blocking (shield bash) |
| Left click, RT | attack; held, it repeats |
| Right click, LT | with a primed throw (flask, scroll, cards, chain, grapnel): aim, with an arc and a ring where it lands. Otherwise: block (shield), special attack (melee), zoom (ranged or unarmed) |
| Shift, LB | hold to enter a spell, let go to perform it; a panel slides up with every spell of the worn special and of the scrolls and cantrips in the hotbar |
| 1 to 9, d-pad | use the consumable in that hotbar slot (the d-pad has 1 to 4). On a scroll or cantrip a notice says to hold Shift to cast it |
| E, X | pick up (consumables go into a free hotbar slot), poke the player beside you, talk to Gobshas (a box with his portrait: Barter or Combine opens that trade beside the inventory; Escape leaves), use a door, open a chest, search a dug grave, look at a giant grave (the character says something in its own box), or use a pedestal to switch character (Escape goes back). Held on an ally who is down: revive (3 s). Held while down: give up (5x faster; a hold from before must be let go first) |
| Q, right stick click | equip the item on the ground (wear it, or put consumables into the hotbar). In the open inventory: drop the item under the mouse |
| T, Y | trade with the player beside you. Right click or drag to offer; click an offered item to take it back |
| I, Back | inventory: equipment slots and attributes, hotbar and bag at the right edge; a bookmark on its left switches to the Character page (class action, its upgrades at levels 10 and 20, oozes, every stat with tooltips). Drag to move; right click to equip, swap or take off; Shift and a click to use a consumable where it is; drag onto the game, or Q, to drop. Combining with Gobshas: right click or drag items into his box |
| M | the large map in the middle of the screen, north up, in place of the minimap (M again closes it) |
| + and - (also the number pad) | zoom the minimap, or the large map while it is open |
| F1 to F9 | damage, spend gloop, reset, overlay, class selection (the character becomes a new one of that class; Escape leaves), level up, highest level, eat every ooze that fits, creative menu (every item by kind at any tier: click into the bag, right click to wear; F9 or Escape closes) |

## Done (by system; the history of each round is in DECISIONS)
- **Movement:** walk, jump, crouch, slide, wall slide, wall jump (price rising per jump since the floor), dash (one in the air), vault (not while crouch is held), steps up to 0.35 m, air momentum, slide jumps that cost speed; one hard landing speed (15 m/s) for the thud and the Tank's shockwave.
- **Camera and look:** third-person camera with zoom; PS1 look (640 x 360, vertex snap, dither, 15-bit colour); slime shader; decal shadows.
- **Classes:** four (Caster, Assassin, Tank, Ranger), with attributes, levels to 20, renown beyond, an action each that gets better at levels 10 and 20, subclasses named by the worn special, oozes up to double, a selection screen whose second page chooses the starting special.
- **Combat:** melee, ranged, special and repeating attacks, weapon paces, magic weapons and special attacks that cost gloop, shield block and bash, projectiles, hitscan guns and a shotgun, fireball knockback, physics objects, damage types (physical and magic damage bonuses), critical hits, soft-capped dodge and resistances, armor as a second pool, damage numbers with sums (physical white, magic pale blue), impacts, physical resistance from Hardness. Round 22: weapons built on primitives (`resources/weapons/`) with damage and reach factors; status chance, lightning chains, flurries, cooldowns, thrown alts, held cone attacks, piercing shots; bleeding, burning, stun; the 22 newer weapons on their primitives (Greatsword, Battle-axe, Morning Star, Spear, Club, Rapier, Handaxe, Mace, Claws, Throwing Knives, Musket, and Staff, Wand and Tome in Fire, Frost, Storm and Arcane); shots that leave the hand and fly straight with a trail; guns with a muzzle flash and impacts, also on walls. Round 25: each staff has its own shot, a cast flash in its colours and its own burst (Fire burns and throws hardest, Frost bursts white, Arcane makes a small shockwave ring, Storm only hits and jumps to two); a bolt of lightning shows every chain; wand bolts fly along the view; Arcane scales 1.3x with Viscosity; tomes aim with the view; status effects on bodies (embers, green skulls, white swirls, stun stars). After stage 4: dual wielding runs 1.5 times as fast; every projectile falls off from 10 m to 60% at 30 m; bosses take 35% of pushes; the Scroll of Fireball burns. Round 26: the Scroll of Sparks zaps the 3 nearest enemies, more with Viscosity.
- **Casting and specials:** casting on release, 17 specials (Arcane Focus, pact, whistle, cloak, flask, deck, horn, reliquary, chalice, banner, totem, chain, quiver, pouch, Manual of Bolts, Survival Manual, grapnel); three scrolls (used up unless Arcane Focus is worn) and three cantrips (Mote, Salve, Feather) cast from the hotbar. Statuses: taunt, marks, heals, slow fall, invisibility. Builds: sentry, campfire, banner.
- **Items:** 14 tiers on a value budget of three lines; slot rules; 125 item files (the Lich set's Cursed Finger, its pact defined but not reachable yet; three artifacts with skins; round 26 stage 2: 9 more accessories and gloves that bleed, burn or poison; round 27: the Rainbow Marble, the Undying Emblem, the Fizzy Cork, and Brimstone, Plague Bell and Bloodstone, which turn the statuses you give into Hellfire, Infection and Bloodletting; every trinket gives three stats at Void; effects written out on cards; thirteen hats, the Wizard Hat with cheaper spells and the Propeller Hat with slower falls; gear stops at S); consumables in seven sizes without stacks; a hotbar of nine; two pets; accessories worn once each; the warp stone without a tier, in stacks of 10; loot and drops; F9 creative menu; Gobshas's swaps and trade-up; the warp stone.
- **Inventory:** one 236 px panel at the right edge, on one grid of columns like Minecraft's: the ten equipment slots around a small live view of the character, the attributes as small numbers, the 9 x 5 bag and the hotbar of nine under it; the slots an item fits are lit while it is hovered or dragged; drag and drop; Q drops the hovered item; wearing from the ground; trades between players.
- **Item cards:** left of the panel at the item's height; changes in green and red; weapons show their damage large with what each attribute adds; Shift adds the worn item's card on the left; the description comes last; hidden while dragging; green upgrade arrows on bag items.
- **World:** the test map; Glably's Estate, redone in round 28 as a rock moored in the night sky (an asymmetric keep with the Great Hall and pedestals, the Gate Hall, the Quest Hall, catacombs with the Blacksmith's forge and the vault; the Spire with its chimney and stones up to the crystal; the Round Tower with the Stylist's balcony reached by rune stones; the gutter slide; the plaza with the healing fountain whose water rises into the arrival portal; the courtyard bowl; the graveyard shelf; the dock; three chatty slimes; a fall drops you back into the fountain; two ghost ships moored at the piers, the big one with the Wilderness door, the small one Gobshas's shop; the vault's chests behind bars; the turning crystal); doors between them that keep the character; one shared shell scene; pots; second player. Round 25: the Haunted Graveyard (challenge F, levels 1 to 3), a run of three rooms in a dead forest (two rooms of different kinds, then the ritual; kinds: graveyard in three sizes, graverobber with dug graves to search, the haunted church, a ruined chapel with casters on its roof, a chest of the boss's loot up the rubble inside and a bell tower casting flaming skulls, the ghastly room whose spirits silence everyone inside and whose pots drop F, the giant graveyard whose two giant graves make the character remark on them in its own box), behind a second portal (portals can be walked through), its rooms empty until a player reaches their middle, when their enemies climb out of the ground; tombstones that the bull smashes and that let loose stray skulls; Skeleton Casters; enemies rolled by weight and grown for more players, with three skeletons, two skeleton archers and a skeleton bull that are animated, fall into piles of bones and stay down (round 29: nothing in a dungeon comes back); after the five casters of the ritual fall the Novice Necromancer rises (staff, burning bolts, homing skulls, raised skeletons) and leaves a wooden chest (oozes, D-tier loot, and rarely his C-tier boss items with swirling frames: the Budget Phylactery, the Scroll of Skulls, the Bone Crusher) and a portal home. Portals are even swirls. The strawman and the Big Ooze are gone. Round 29, stage A: travelling fades through black to the area's name in large letters; no wall jumps off invisible walls; enemy skulls hit for 18, casters see 26 m and cast within 20 m, the belfry reaches 34 m; a skeleton climbing out breaks its tombstone, whose skull flies at once; the Bone Spoon drops only from skeletons (3%) and among the graveyard's finds, where graves and the ghastly room's pots may also turn up the Necromancer's rares (5%); the ghastly room has a green haze along its fence. Stage B: a run is 8 rooms (10 once more kinds exist) joined on any side, a main way to the ritual and a dead-end branch; the XL graveyard is an L of three cells; rooms wake at their halfway mark from the door a player came in by and burn flame walls across their passages until cleared (the ritual until the Necromancer falls); every other sleeper climbs out at its own tombstone.
- **UI:**
  - HUD: blobs, experience line, slots, casting panel, buffs.
  - Explored minimap with floors.
  - Prompts on the screen; nameplates and enemy bars in the world.
  - Start, escape, settings and Records menus; the inventory's Character page; pixel font and icons.
- **Death and saving:** permadeath with 30 s to be revived (or give up); game over screen; graveyard of ten; three saved character slots (autosave; unreadable files kept aside).
- **Sound:** 39 chiptune sounds from our own sound chip, heard from the character; a tome's stream loops while held; confirm and deny for trades, Gobshas and refused hotbar keys.

**Tests:** 3728 headless checks, all passing (2026-12-01, round 29 between stages B and C); round 24's suite and every suite's script also with the default warnings as errors. `round18`'s "a soft step makes no sound" failed once in a full run while another Godot process ran beside it: sounds play in real time while the headless run fast-forwards ticks, so it can flake under load. The optional `unsafe_*` warnings were never on.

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
- **Round 28 redone (2026-12-01), nothing played by hand:** seen in stills: the rock from afar with the logo moon and the red tower, the castle from the plaza and the docks, the hall, the bowl and its stones, the Spire's stones, the graves and Sizzle, the catacombs, the Gate Hall, the underside, Plop and Thwap talking. Never climbed: the chimney and the Spire's stones, the rune stones to the balcony (only their distances are tested), the gutter slide, the toppled tower; never felt: the size, the darkness at night, the catch's drop into the fountain (tested headless). Frame time stayed at the 100 fps cap in a 1280 x 720 window from the plaza, the bowl, afar and the hall. Stage 2 (ships, Gobshas aboard, the vault, the crystal, furnishing) was seen in stills only: walking the gangplanks and decks, trading on the ship and the crystal's turning were not tried in a window.
- **Round 28, stage 1 (replaced by the redo):** seen in stills: the castle from the plaza and the side, the fountain and its portal, the hall and the pedestals, the courtyard from above and inside, the road, the harbour, the Gate Hall, the stairwell, the dungeon. Never walked: the road, the stairs down, the dungeon's darkness, how far everything feels; the frame time stayed at the 100 fps frame cap in a 1280 x 720 window from the plaza, the courtyard and the hall, as on the test map (the cap hides finer numbers; integrated graphics not tried); the pedestal view with statues and the start menu over the new hall were not seen; the turret was removed in the redo.
- **Between round 29's stages B and C (2026-12-01), nothing played by hand:** seen in a still: nothing new (the well and the awning were only checked by their numbers and a test). Never tried: a wand against the crosshair in a window, a full-bag barter or Combine in the dialogue, the large map (its size at 640 x 360, its look with floors), whether paused rooms ever show frozen flames inside 45 m of their edge.
- **Measured (2026-12-01, RTX 3060, 1280 x 720 window, frame cap and V-sync off, from a run's spawn):** 10.8 ms a frame (93 fps) before, 3.3 ms (about 300 fps) after: frozen sleepers, idle stats skipping their tick, pots ticking only while broken, damage numbers only while showing, far rooms paused, the forest in 24 m tiles drawn within 90 m (also the rooms' meshes), the moon's shadows in 2 splits. Render CPU 1.6 ms, GPU 0.9 ms. Not measured on integrated graphics.
- **Round 29, stage B (2026-12-01), nothing played by hand:** seen in stills: a flame wall from inside and outside, the L in a run with trees in its corner, a run from above at night (too dark to read well). Never felt: the halfway mark, being shut in, how long eight rooms take, whether a dead end that holds nothing feels worth the walk, the walk back from it through cleared rooms; the doors of every room were only checked for clear lanes in tests, never walked from each side; the old rooms lost their own paths and lanterns, and their landmarks moved off the lanes (graverobber, regular graveyard), unseen.
- **Round 29, stage A (2026-12-01), nothing played by hand:** seen in stills: the title over the fading dark, the ghastly haze in plain light and at night. Never tried: a real trip through a door in a window (tests use `Travel.dry_run`; the title was shown by hand in a still), whether the black hides the whole hitch on slower machines, a wall jump attempt at a fence, a skull bursting from a riser's tombstone in a real room, how much harder 18-damage skulls and 20 m casters make the graveyard; the spoon's 3% and the finds' 5% are guesses. The estate fountain's motes now rise from boxes, as meant (they came from 1 m sphere surfaces); not seen since.
- **Round 27, stage C (2026-12-01), nothing played by hand:** seen in stills: the chapel from outside, the front, inside along the rubble, from the north roof, the belfry, from above. Never seen: a skull leaving the belfry (moved to its corner after the stills); never felt: the climb (scripted in a test), the skulls every 5 s on the way, how dark the nave is. The tower stands against the west wall, so their corner may be wall-jumped onto the wall tops and along them to the roof.
- **Round 27, stage B (2026-12-01), nothing played by hand:** seen in stills: the thirteen hats in a row, the Wizard Hat on a Caster, the Tricorn on an Assassin, the Viking Helm on a Tank, the Propeller Hat on a Ranger. Never felt: the spell discount in play, the slower falls (tested by a scripted fall), whether S as the cap feels like a wall; the spell cost on cards and the casting panel still shows the full price.
- **Round 27, stage A (2026-12-01), nothing played by hand:** seen in stills: the open coffin from two angles (flicker cannot show in a still), the phylactery ringed with flames, the new trinkets' icons. Never felt: the emblem saving a real fight, Infection running through a crowd, Hellfire and Bloodletting numbers, the Fizzy Cork's 5 s; the written-out card lines were only checked headless (wrapping at 640 x 360 not seen).
- **Round 26, stage 2 (2026-12-01), nothing played by hand:** seen in stills: the new items' icons in the bag, the War Drum, Clover and Cursed Finger drifting in the body and the Barbed Gloves on the hands. Never felt: every number of the 15 accessories and 3 gloves (all on the value budget, all guesses), the War Drum's ramp, the Evil Eye's cap of 50%, the Dandelion's floatiness, a glove's status chance in a fight, the Cursed Finger at low health; the Lich's pact was only tested by starting its effect by hand.
- **Round 26, graveyard stage B (2026-12-01), nothing played by hand:** seen in stills: the four new rooms from above and at eye level, the dug grave, the church and its rubble, a spirit, a giant grave with its prompt, the remark box with a live face and the Silenced buff. Never seen moving: spirits drifting, a grave giving an item or an enemy, the box closing; never felt: the climb to the church roof (only scripted in a test), the roof casters' fire on the way up, silence in a fight, the 55% chance of an item, how often a run draws which rooms. The remark box sits over the lower middle of the view.
- **Round 26, graveyard stage A (2026-12-01), nothing played by hand:** seen in stills: the arrival with the portal in the gap, a long graveyard room at eye level, a passage, the ritual with its five casters and the crypt. Never seen moving: casters casting, a tombstone bursting into its skull, the bull through a stone; never felt: the casters' numbers (all guesses), party scaling (only one player exists), how long a run takes, the forest's frame time (about 700 to 1,000 trees per run). Stage B has added the other kinds.
- **Round 26, stage 1 (2026-12-01), nothing played by hand:** seen in stills: the empty graveyard, a skeleton climbing out beside a tomb, the spark zapping three skeletons. Never seen moving: the climb's wobble and dirt, the stagger between risers; never felt: 1.5 s of rising, the 7 m wake radius, the spark's reach and numbers; the warp stone stack and the refused second accessory were only tested headless.
- **The special choice, the campfire and the Blacksmith (2026-12-01), nothing played by hand:** seen in stills: the special pages of the Caster, Assassin and Ranger, the Blacksmith and his fireplace, a campfire with its ring, Gobshas's new portrait. Never seen moving: the fires, the flickering lights, the Blacksmith turning to players; never heard: the lower charge hum (120 Hz); never felt: Warmed's +4 a second, choosing a special with a gamepad or the mouse in a window. The Blacksmith's hammer hides behind a column from straight in front.
- **After the dead forest (2026-11-30), nothing played by hand:** the fence's invisible wall was never pushed against in a window (only its layer and size are tested); the rubber band hum was never heard; levels at three times the experience never felt; the Bone Crusher's skulls only tested headless (never seen flying from a kill); the hammers were seen held standing, never swung; the Necromancer at 35% knockback never fought.
- **The dead forest and ranged falloff (2026-11-30), nothing played by hand:** the forest was seen in four stills (from the spawn, the west fence, a corner, above); never walked through or seen moving; its cost in frame time was not measured (about 3,800 boxes in two MultiMeshes and 555 collision boxes; trees cast shadows). Whether falloff evens melee and ranged was never felt; enemy archers and the Necromancer fall off too.
- **After stage 4 (2026-11-30), nothing played by hand:** seen in stills: wisps flying to the crypt, the doors burst open with the boss bar, the stepped portal, the green orb. Never felt: dual wielding at 1.5 times (daggers may now be the best weapons), the wait for the wisps, travelling to the estate after making a character in a dungeon (tested with a dry run only).
- **Round 25, stage 4 (2026-11-30), nothing played by hand:** Records and the Character page were seen in stills at 640 x 360 with made-up numbers; the bookmarks were clicked only in tests; long kind names and seven or more kinds were not seen (only six are listed).
- **Round 25, boss items (2026-11-30), nothing played by hand:** seen in stills: the Bone Crusher, the chest closed and opened, the boss items in the bag, the new portals. Never seen moving: the lid, the items arcing out, the swirling frames (they move), the portals' rippling rim. Never felt: the phylactery's armor for its drawback, the Bone Crusher at C.
- **Round 25, stage 3 rework (2026-11-30), nothing played by hand:** seen in stills: idle poses, a bone pile, the Necromancer rising, casting and his portal, the estate's two swirl portals with the rating. Never seen moving: walking and attack animations, the sword's strike timing against a player, the bow draw, the bull's gallop and paw, the pile sinking, homing skulls chasing a player, raised skeletons. Never felt: every number (skeletons faster and harder, the Necromancer's 650 health and spells for levels 1 to 3), halved armor, the phylactery's balance, the Scroll of Skulls' homing.
- **Round 25, stage 3 (2026-11-30), nothing played by hand:** the skeletons, the archer and the bull were seen standing in stills, the graveyard from its spawn, above and the crypt, and the estate's two doors. Never seen moving: walking, the archer's backing off and arrows, the bull's paw, charge, crash and stars, a player stunned against a wall; never felt: any of their numbers (all guesses), oozes now only from the bull (one kill in five), 15 to 20 s to come back, the graveyard's fairness and darkness, travelling there and back in a window.
- **Round 25, stage 2 (2026-11-30), nothing played by hand:** seen in stills from `tools/shot.sh`: the four staff balls, the white and fire bursts, a lightning bolt, the cast flash (small at the normal camera distance), embers, skulls, stars and swirls on dummies (skulls and swirls are small from a few metres). Never seen moving or heard: the tome's loop and its pitches, confirm and deny, the flash's timing, the effects on a player; never felt: the tome near walls, burning Fire Staff balance (it burns on every hit, 4 a second for 3 s), Storm without its splash and knockback, the Arcane shockwave ring (never seen), the Fire Staff's stronger push, two wands shooting side by side.
- **Round 25, stage 1 (2026-11-30), nothing played by hand:** the hard landing at 15 m/s (whether the thud now sounds right, and the Tank's level 20 shockwave only after real drops), no vault while crouching, the Assassin's longer dash from level 10 (0.26 s, a guess), Gobshas's sword on the rag (seen in two stills, resting on it), the new icon (seen as a rendered picture, not in the window or the taskbar), dummies that refill. Checked with the default warnings as errors except `unused_signal`, which flags signals emitted from other classes (`warp_requested`, `failed`, `got_poked`, `used`) and was evidently never on; `--check-only` of `loot_table.gd` alone reports a typed-dictionary error that the real run does not.
- **Round 24 (2026-11-30), nothing played by hand:**
  - the upgrades' feel and numbers (all guesses): the Caster's extra jumps, the cheaper dash and the dash through enemies (passing through a dummy was only tested headless), the Tank's shockwaves (their ring was never seen), the Ranger's gravity and air damage;
  - the Tank's balance as one class of two; the torus body is unused;
  - the Whistle: its model was never seen, the called pets only in one still; its commands and 25 gloop are guesses;
  - the four class cards, "Caster: Warlock" and the small damage numbers were seen in stills; the pointer and icon only as rendered pictures, never in the window or taskbar;
  - the Blunderbuss scatter never fired in a window; resting regeneration (3x) never felt;
- **Round 23 (2026-11-30), nothing played by hand:**
  - the tilt in the estate after the marker fix (the probe showed the body square on its ramps and leaning forward when walking, but nobody walked there);
  - the look over prompts (proven with a pushed event in a window, not with a real mouse);
  - the z-fighting fix, seen in two stills of the hall and courtyard only; other maps and far views not checked;
  - icons in the creative menu and slots, seen in one still; long weapons in 1x1 cells are complete but small and faint;
  - axes held blade forward, seen standing in stills; the swing's edge-leading roll and the wrist turn into it were never seen moving; other weapons (swords, maces, spears) were not looked at;
  - the tome's stippled cone, never seen (only tested);
  - damage numbers on the screen: never seen; size 16 may be large at 640 x 360 with many hits;
  - stuck arrows, bolts, knives, cards and bullet holes, never seen; how deep they sink is a guess;
  - drop arcs, never seen;
  - Gobshas as a snake, his rag of wares and the dialogue with its portrait: never rendered or played (no screenshot taken);
  - the warp stone's model, and travelling with it in a real run (tests use `Travel.dry_run`);
  - the shield bash numbers for every class, and the special slots with one and two moves.
- **The 22 newer weapons (2026-11-30), never played:** their feel and numbers (all placeholders on the old balance: 10 to 18 a second at F), the grips and hand motions with their models (seen only standing, in stills), the tome's stream and its motes, the thrown Handaxe flying as its own model, bleeding and stun chances in a real fight, drop weights (1 each, like the newest weapons).
- **Round 22, nothing played by hand or seen in a window after merging:**
  - the new hand motions (thrust, flurry, claw, channel, flick) and the stun, which has no look beyond its status picture;
  - bleeding, burning and stun numbers, cantrip balance;
  - trails, the muzzle flash, impacts on walls, shots from the hand at a large size and from the left hand, the gun pointing at the crosshair, the shot without a raise before it;
  - the inventory of 2026-11-30 (paper doll on the bag's columns, 9 x 5 bag, lit slots; seen only in stills at 860 x 360), Q to drop, the damage block, the worn card on the left;
  - the nine-slot bottom bar, the cast hint's key cap, the cast panel with 12 spells;
  - the charm and Arcane Focus models and Mote's bolt;
  - the pet's new following, the lean on slopes and edges (back on the ground below, 2026-11-30), the number colours.
- **Feel, never played by hand:**
  - the estate (the size, the road, the stairs down, parkour fairness, hall and dungeon darkness, the pedestal view on other screen shapes);
  - pets in motion, and whether their numbers are fair;
  - Gobshas's idle and the fairness of his swaps;
  - halved weapons, and builds without attributes;
  - the paces (Crossbow and Fire Staff one shot a second, Blunderbuss one every two);
  - the Tank's size at its class maximum, lower dodge and resistance at class maximum (Ranger 20%);
  - the redesigned items; 8x item value without real enemies; a Void+ Fire Staff;
  - faster projectiles and hitscan, the Blunderbuss and its reload, the turret's faster bolts;
  - 30 s down and a 3 s revive;
  - specials (chalice heal, marks and Call, taunt length, banner reach, chain and grapnel throws, how slow Aloft is, cloak length);
  - jelly and post heals;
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
  - the round trip estate → graveyard → estate in the new estate was never made in a window (tests use `Travel.dry_run`);
  - saving on closing the window and on Quit was never tried in a real run;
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
  - Below C, items whose first line is a percentage lose up to 19% of their value (Spiked and Oven Mitts, see DECISIONS).
  - Item lines are rounded to 4 decimals in the files, so values differ from the budget by a hair.
  - Drop rates are placeholders; artifacts drop nowhere, and of sets only the Cursed Finger (from the Necromancer).
  - The Lich set cannot be completed: its other three pieces do not exist yet. No set of the game changes the looks now (set trails and the golden body are only used by the tests' set).
  - The Bone Spoon's regeneration after a kill shows no buff, and a glove's flat fire or poison shows as a second damage number.
  - Written-out effects on cards show no green or red change against what they replace.
  - Gear has no SS+ looks yet, so it drops at S at most; spell costs on cards and the casting panel ignore the Wizard Hat's discount.
  - Bloodletting has no look of its own on bodies (Hellfire shows embers, Infection skulls).
  - Rare animated skins stand still in icons.
- **Estate and maps:**
  - The estate is a blockout: flat roofs, square arches, a rough box underside, ships of boxes. The vault is shut and its chests do nothing yet; the crystal does nothing yet; the Wilderness door goes nowhere and says so only on its sign.
  - Gobshas only idles, and the Blacksmith has nothing to do yet (no talking either).
  - A graverobber's grave and the church's chest are for whoever gets there, and only the shell's own player searches (no networking). A flame wall shuts out a second player who is outside when a room wakes.
  - A room with no player within 45 m of its cells is paused whole: an enemy that wanders there stops too, and a player teleported in waits up to half a second for it to run.
  - The estate's walls can be wall-jumped, and the courtyard's walls (5 m) climbed with the chimney's tricks.
  - Travelling resets health, gloop and statuses and leaves dropped items behind.
  - A character starting on its pedestal stands in its reach, so "Switch character" shows at once.
  - The pedestal view is framed for normal sizes: a large Tank's statue may be cut off.
  - Vaulting opens shortcuts in the test map.
  - A map floor must be marked with a `MapFloor` box (unmarked levels show the topmost surface); floors cannot be turned.
- **Movement:** stepping up moves the body up to 0.15 m further than its own way in that tick, at once.
- **Enemies:**
  - Skeletons walk straight at their target without pathing; an archer backing away can get stuck on a grave or the fence. Raised skeletons can appear inside a grave or the crypt.
  - The Necromancer comes once per visit; travelling resets the count.
  - Enemy bars show only while hurt or carrying a status (bosses always).
- **Pets:** they don't path around walls and can cut through them sideways.
- **Combat:**
  - A primed throw takes the right button, so nobody can block until it is thrown or replaced.
  - No HUD shows a cooldown.
  - A stunned player can't use the hotbar or interact either; an attack already in its windup still strikes when a stun begins.
  - An explosion carrying a chain chains from every victim.
  - The staff's fireball appears at the hand, about 1.2 m behind the gem: the muzzle is the grip.
- **Saving and settings:**
  - Characters are saved per machine in `user://characters.json`. A slot with an unknown class reads "Cannot be read" until deleted; unknown items are left out.
  - Slots can't be deleted with a gamepad, and slot previews show weapons, not the hat.
  - Leaving while down ends the character; a crash while down brings back the last save.
  - Settings are per machine in `user://settings.cfg`. A bad binding is undone with Reset keys, or by deleting the file.
- **Looks:**
  - Accessories would not be seen in a golden opaque body (no set has one now); the faceted wizard shows them several times.
  - Slime hands can't be seen through the slime body (transparent objects are missing from the screen copy).
  - Hats sit on the tip of the cone and look large on the Ranger.
  - Long weapons stick out of the smaller character view in the inventory (the crossbow's tip, the shield's edge).
- **Sound:** no music, so the Music slider does nothing. Footsteps, statuses, projectiles hitting walls and the skeletons' swings, draws and charges are silent (only the bull's crash into a wall is heard). All sounds are rendered when the start menu opens (about 0.2 s).
- **UI:**
  - The stats page has room for one more line, and tooltips need a mouse.
  - The upgrade arrow judges by item value points (weapons by normal-attack damage per second). Set bonuses, effects and pets' attacks are not counted, so it is a hint.
  - The character view shows only the front and does not turn.
  - The bottom bar now stays up beside the open inventory where it fits (it sinks with a special's moves), and the item cards cover it at 640.
- **Windows:** Sticky Keys opens after five Shift presses in a row; it can be turned off in Windows.

## Not started
More enemies, more bosses and events that drop sets and artifacts; drop rates; networking; a hub; saving the world (only characters are saved); names chosen by players; music.

The project is a git repository at `D:\Glably\glably` (GitHub `Nyedveg/glably`, branch `main`). `G:\Glably\glably` is the old copy from before the move.
