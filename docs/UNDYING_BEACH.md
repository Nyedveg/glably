# The Undying Beach: plan (2026-12-03; stage 1 built 2026-12-04)
The second dungeon: challenge F, levels 2 to 4, harder than the graveyard. Its six enemies exist, and since round 34 its first four islands (DESIGN, "Undying Beach", says what is built). Every number here is a first guess. Questions that are still open stand at the end.

## The place
A sea cave so large that its walls are lost in haze. Moonlight falls through holes in the roof in wide shafts onto the sand, the water glows turquoise from below, and warm lanterns hang on wrecks, piers and bridges. Where the graveyard is green and grey, the beach is **turquoise, sand and lantern orange**.
- **Skeletons keep their green flames.** It is the one colour that says "undead" everywhere.
- **Red stays for warnings** (`Telegraph`, `AimLine`): no red sand, sails or lanterns.
- **Height from the cave:** the roof has no collider that matters (40 m up), so throws and the Tank's jumps work as outside.
- **Way in:** the second arch of the Gate Hall, now "Sealed".

## A run
Drawn anew on every visit, like the graveyard: 8 to 10 islands, a main way to the captain's ship and one branch that ends somewhere worth the swim back. The same code does most of it.

| The graveyard has | The beach uses it as | New work |
|---|---|---|
| `DungeonRoom` (cells, doors, waking, clearing, pausing) | an **island**: cells with a door in the middle of an edge | none |
| `DungeonLayout` (drawing a run, rolling enemies, party scaling) | the same | a choice of passages instead of one; water and sand instead of ground and forest |
| `passage.tscn`, 6 m | a **bridge** or a **boat** | several scenes, 10 to 16 m long |
| `GraveFence` with its 40 m invisible wall | the **shore**: no wall, you may fall in | the water |
| `FlameWall` in a doorway | ghost fire across the bridge's end | none |
| `RoomPaths` (ways for enemies) | the same; water is ground nobody walks on | a mask for water |
| `DugGrave`, `sealed_coffin`, pots | an X in the sand, sea chests, barrels | models |

**The layout's grid stays:** islands are squares of 36 to 50 m with a wavy shore inside them, so doors still meet. Islands stand further apart than rooms do now (14 m instead of 6), so water shows between them.

## Water
- **Falling in costs 20% of your whole health and washes you ashore** where you last stood on this island (or on the last one), wet and without your speed. It can finish you: a low character should fear the shore. Gloop, armor and statuses stay as they are.
- It is one flat surface 1.2 m below the sand, with a swell that is only looks, and shallows of 2 m that are only wading: a warning before it gets deep.
- **Enemies:**
  - Ordinary ones thrown in are gone and count as your kill, with their loot on the shore. Knockback is the point of the game, so this must feel great.
  - Special ones (cannoneer, thief, the bull's kind) lose half their health and climb out.
  - The captain cannot be drowned.
  - A thief that jumps in **with your item** swims off with it. It only does so at its 20 s.
- **Familiars** are gone, as when left behind. **Items** that land in the water float ashore to the nearest sand.
- **Built as** one node per map: a height, and a list of who was last dry where. It asks for no new physics: it is a `KillPlane` that does something else.

## Islands (each kind at most once in a run)
Sandy shore all round, grass and palms in the middle. Height differences of 1 to 3 m, always with a walkable way up.

| Kind | What it is | What makes it different |
|---|---|---|
| **Landing** (always first) | a beach with a wrecked rowing boat and the portal home | quiet; two pirates and a sign |
| **Crescent cove** | a half moon round a lagoon | you can run the long way or throw yourself across the mouth |
| **Palm hill** | a terraced hill, musketeers on top | covers of palms and stones; the hill shoots down at the shore |
| **Twin islets** | two small ones joined by a sandbar that a wave covers every 12 s | crossing by the wave |
| **Powder store** | stacks of barrels among huts | barrels blow up like a Bombardier, for anyone who hits them |
| **Battery** | a stone rampart with three cannoneers at embrasures | approach between their circles, then it is melee |
| **Rookery** | tall rocks to vault up, parrots on each | five parrots wake with each rock you climb; a chest on the highest |
| **Smugglers' tunnels** | two ways through a low cave, a chest in the middle | dark, thieves, lanterns you can knock out |
| **Tidal pools** | shallow pools with stones between | pools slow you; crabs are only looks |
| **Stilt village** | huts on stilts over water, planks between | planks without rails, knockback both ways |

**Ships stand in an island's place, at most two in a run:**
- **The wreck:** a ship lying on its side. You go in through the hull, its decks are walls and its walls are floors.
- **The galleon:** deck, hold and a mast to climb to the crow's nest (chest). Boarded by a plank.

## Ways between
- **Rope bridge:** sways (looks only), 2.5 m wide, low ropes that do not hold anyone.
- **Broken bridge:** planks with gaps of 2 to 4 m: every class can jump them, and below is the water.
- **Sandbar:** 5 m wide and safe. One in three, so a run is not all tightrope.
- **Boat (at least one in a run):** E pushes it off, it takes 8 s along a fixed way with everyone aboard, under fire from musketeers on the shore you are going to. It comes back when someone at the other end presses E. It is a platform that moves in the physics tick; players on it are carried (`platform_on_leave`), nobody steers.
- Enemies cross bridges only once their island is awake, and never use boats.

## Enemies
As built. Rolled by weight like the graveyard's: pirates and bombardiers common, musketeers less, cannoneers, parrots and thieves special (weight 3). **One thief at most per island**, and none on the first two.
- **Synergies to place on purpose:** bombardiers beside barrels, cannoneers behind pirates, a thief in the tunnels where the way out is short.
- Two or three seats per run are posted (musketeers on top of things), as the church's casters are.

## Things to find
- **X in the sand** (`DugGrave`): an item, or a skeleton that was waiting for you.
- **Sea chests** in holds, the crow's nest, the rookery.
- **Barrels and crates** to break, like pots.
- **Messages in bottles** (`Remark`): the character reads them aloud. Good for jokes and for hinting at the captain.
- **The dead-end branch** always ends with a chest of the captain's loot. The graveyard's does not, and nobody goes there twice.

## The captain
A mini-boss at C, like the Necromancer, on the deck of a ship at anchor. You come aboard by boat, and the boat leaves.
- **Name to be found.** Large, a hat with a feather, a cutlass and a pistol, a parrot on the shoulder.
- **Health** about 900 (the Necromancer has 650), scaled by the party.
- **Entrance** through `BossEncounter`: the lanterns on the deck are lit by the wisps of the crew; then the cabin door bursts open. The cinematic is the same code with another view.
- **What he does:**
  - Cutlass: three quick cuts that bleed, with a dash before the first.
  - Pistol: a red `AimLine` for a second, then one hard shot.
  - **Broadside:** he points at the deck, and five to seven red circles run across it, one after another, from a ship in the haze. There is always a gap to stand in.
  - **Boarding party:** at 60% and 30% of his health, three pirates climb over the rail.
  - **Kick:** to whoever stands at the rail for more than 2 s, with a push overboard. The water does the rest.
  - The parrot comes off his shoulder at half health: five of them.
- **The arena** is the deck: 30 x 12 m, masts and the cabin for cover, a low rail with gaps.
- **What he leaves:** the wooden chest (D loot, oozes, his relics rarely) and the portal home.
- **His relics (C), as ideas:**
  - **Boarding Pistol** (weapon, one hand): a shot that pulls you to what it hits.
  - **Peg Leg** (accessory): landing hard makes a small shockwave for every class.
  - **The Captain's Hat** (hat): every tenth hit calls one cannonball onto its target, red circle and all.

## Stages
Each can be played on its own and ends with tests, stills and the frame time.
1. **Water and sand** (built 2026-12-04): the water with its rules, the look of the cave, islands `landing`, `cove`, `palm hill`, `powder store`, the rope bridge and the sandbar; the layout's choice of passages; the arch in the Gate Hall. Unlike the plan: a run is these four islands in a line (the landing first, no branch) and the last opens a portal home once cleared; armor takes its part of a fall; there is no thief yet, no message in a bottle and no captain; the landing has no portal home of its own but the strip of sand south of it.
2. **The rest of the islands**, the broken bridge and the boat.
3. **The two ships.**
4. **The captain**, his entrance, his relics, the branch's chest.

**Risks, to look at first in stage 1:**
- The cost of a large water surface with an outline pass over it. One quad with a vertex swell; no transparency where it is deep.
- Enemies walking into the water: `RoomPaths` must treat it as a wall, and chases that go straight at a target must not cross it.
- Being thrown into the water by things you could not see. Shots from other islands stay off until their island is awake.

## Open questions
1. **Washed ashore as a chain:** two falls in a fight cost 40%. Is 20% right at level 2, or should the second within 10 s cost less?
2. **Friendly knockback:** today only enemies and explosions throw. On narrow bridges, should a friend's explosion be able to throw you into the sea?
3. ~~Should the beach need the graveyard's boss to have fallen once?~~ Its arch is open to everyone (the user, 2026-12-04).
4. **Parrots on water:** they fly. Should they be the one enemy that follows you onto boats and bridges?
5. **Boats with more players:** does it wait for everyone, or leave with whoever is aboard?
6. **Other lands later:** a real boss at the end of both dungeons, or a third one first?
