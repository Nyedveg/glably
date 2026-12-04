# Networking: how to work on it

`docs/NETWORK.md` says who decides what and how to make a new thing work. This is what cost time.

- **Try it:** `tools/net_test.sh` (no other Godot beside it). It clears `.godot/tools/net_*.log` first, so don't
  name another log like that. One machine by hand:
  `$G --headless --path . --script res://tests/net_play.gd -- <role> <port>`; `idle` hosts and waits, `crowd` joins
  and runs about. They wait for a time limit, so a forgotten one keeps running: look with `tasklist` before a test.
- A new role goes into `tests/net_play.gd` and, if it checks something, into `tools/net_test.sh`.
- Scripts that open a game set `NetSession.is_private = true`: no UPnP, no broadcast, no firewall question.
- `player.tscn` carries a `LocalInputSource`: a second player made from it obeys this machine's keys until
  `input_source` is null (mirrors once walked along with the host).
- RPCs find the session by its path, so an old one must be out of the tree at once (`remove_child`, then
  `queue_free`): a second node of that name gets another name and hears nothing.
- A guest's saved character loads some ticks after its map. Send its look when someone is met, not once at the start.
- `StreamPeerBuffer` past its end returns 0 and only prints an error: check the exact size of a packet first.
- A shell's own methods must not be named like the locals all maps use (`player`, `slots`): shadowing is an error.
- `GameSettings` are static and read once per start; tests that set a name must not cause a save.

## Stage 2 (2026-12-03)
- **One pair of machines is enough for a fault:** start `fights` and `strikes` by hand instead of the whole
  `net_test.sh` (3.5 minutes). `fights` and `strikes` keep in step by the tier of the guest's hat (`_part`, `_begin_part`).
- Fight on `NetPlay.FIELD`. Around the test map's spawn, skeletons get stuck behind obstacles and arrows hit those.
- Aim `input.look` from `combat.muzzle_at(...)`, not from the body: shots leave the hand and miss a close enemy.
- Judge a throw by height, not by a speed seen between two looks 0.05 s apart.
- **A freed enemy in a typed loop** (`for enemy: Enemy in enemies.values()`) is a script error that ends the function. On a
  guest use `Variant` and `is_instance_valid`.
- **Whoever `Stats` reaches may not `preload` what leads back** (`AttributeConfig`, class actions, sounds):
  `tools/warnings.sh` on the resource's own script finds it ("Could not preload resource file").
- `net_tests.gd` fakes a game with `_game(as_host)`: a bare `NetSession` as `current`, without a `world`. `WorldLink.current()`
  is null then, so whatever uses it must allow that.
- A change of what an enemy's looks read: `net_values` and `take_net_values` together, same order, and raise the protocol.
- **Half precision:** a value whose sign matters must not be a hair off zero (`_put_state` sees to it for enemies).
- **Two resources that point to each other are never freed,** and the engine may crash at exit. Tell-tale: "resources still
  in use at exit" in a log that should have none; `--verbose` names them.
- **Count what appears on both machines** (`child_entered_tree` on the shell, by class) after a wild fight: that found the red
  circles drawn anew every tick, which no check had looked for.
- Headless guests run uncapped and hog the processor: `Engine.max_fps = 60` in them before measuring a host. And keep the
  measured host in place (`undying`, put back), or it is thrown off the map and films the sky.

## Stage 3 (2026-12-03)
- **Four machines in step:** `leads`, `first`, `second`, `late` take about 40 s when all is well. Run only them by starting
  `leads` first, waiting for `host: ready` in its log, then the others.
- **A guest may start in the very map it goes to** (both in the estate): "the map is there" is true at once. Wait for the
  trip (`session._in_trip == session.trip`), as `arrive` does.
- **What a fallen enemy drops is random:** look for an item no enemy there can drop (a tier above the cap), not for "the
  ground is empty". One check failed every other run because of it.
- **Several machines must wait for each other at every step, both ways** (`_begin_part` on the guests, `_all_did` on the host).
  Under load one was 2 s late, took the item the other had dropped again, and it looked as if an item had been doubled. Test
  with busy processes beside it (`timeout 60 python -c "while True: pass"`, ten of them) before calling a net script done.
- Messages go out `test_delay` late, in the physics tick: a host frozen or closed right after one never sends it.
- Stopping a background loop of such scripts leaves its children running and starting more: end the loop's own `bash.exe`
  first, then the `net_play.gd` processes, and look at the command lines before ending anything.
- A bare session in a test needs the tree for `multiplayer`: add it under the root with `process_mode` off, and set
  `NetSession.current = null` before freeing it. The test map's `home_map` is empty: set it for the test, put it back.
- `WorldItem.spawn` returns null on a guest, and `open`, `search`, `_pick` only ask there: whoever calls them must not
  count on the result.
- `net_look3.gd`-like pictures: a headless host, a headless slow guest (`OS.delay_msec` while `Travel.is_going()`) and one
  guest in a window show everything a friend sees.

## Stage 4, Steam (2026-12-03)
- **GodotSteam by name only:** an identifier `Steam` or `SteamMultiplayerPeer` in any script is a parse error without the plugin.
  Prove it after changes: move `addons/` away, `--import`, run, move it back, `--import`, compare hashes.
- **Starting the real Steam needs the user's yes each time it is more than a moment:** their friends see "Spacewar". Never
  invite anyone from a script, never print friends' names. Tests use `SteamTests.Double` through `SteamLink.stand_in`.
- **One account cannot connect to itself** ("Rejected invalid peer ID claim"): two accounts are needed, so only the user can
  try it. A second process of the same account can enter the lobby, no more.
- `server_relay` is off by default in `SteamMultiplayerPeer`, a connection that fails stays CONNECTING for ever, and a closed peer
  cannot be used again.
- Whoever creates a lobby also gets `lobby_joined`. After leaving one, `getNumLobbyMembers` still says the old number;
  `getLobbyMemberByIndex` says 0.
- A test that plants bugs must first pass when its suite runs alone: one check that always failed "caught" all 21.

## Stage 5, talking and trading (2026-12-03)
- **Anything that moves items between machines needs a step where one side holds them out** (`RemoteTrade.held`), is saved
  with them, and gets them back when the other is gone. Test it cut off after every message, not only at the end.
- **A message that arrives while waiting must still be read:** a partner's new offer while the swap is asked, or the two
  sides end up with different offers. The refusal that follows it brings the held items back.
- Roles in `net_play.gd` can meet by chat (`_meet`): it waits for each other's "step n" and tests the chat on the way.
  `NetSession.test_delay = 1000.0` holds back everything one machine sends from then on: a cut-off connection in one line.
