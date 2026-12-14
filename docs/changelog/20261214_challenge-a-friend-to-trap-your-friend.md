# Challenge a friend to Trap Your Friend

## Original Request

Approved for development on 2026-12-14. This is the first dedicated competitive mode; unrelated Phase 5 items and the V0.1 adventure remain unchanged.

```md
## BB-043 — Challenge a friend to Trap Your Friend

**Status**
Proposed first 1v1 arena mode. Priority and development approval are pending. This does not change the V0.1 cooperative adventure.

**Context**
Bonking a friend with a hammer is already fun. Give the bonk a purpose without adding flags or another objective: build a pocket, catch your friend near the opening, and place the last wall before they get away. The hammer helps set up the win; the walls decide it.

**Requirements**

- **Challenge.** Walk up to another player in the same adventure world and choose **Daag uit**. The other player can choose **Accepteren** or **Weigeren** on touch or keyboard. Declining, ignoring the challenge until it expires, or leaving before acceptance starts no match. Accept only while both players are still nearby and available. Ordinary hammer bonks in the adventure remain harmless.
- **Enter the arena.** Move only the two players who agreed into a temporary arena. Start them apart with identical wooden hammers and the same building options, regardless of adventure gear or materials. The adventure continues for everyone else.
- **Show where the duel started.** When the two players enter the arena, show their characters hop and disappear in a cartoon puff on the adventure map. Put a small wooden gate with two short fence posts and a **Duel bezig** sign where they met. Anyone in the adventure, including players who join while the duel is underway, can see the marker. It is decorative: it does not block movement, accept interactions, or affect building. The duelists themselves are absent from the adventure map and cannot be seen, bumped into, bonked, or targeted by slimes while they are away.
- **Bonk.** Use **Actie** for a short-range hammer swing that cannot hit through walls. A hit does not cost hearts or cause knockback. The target wobbles with cartoon stars circling their head and cannot move, swing, or build for three seconds as a starting value. Further hits do not extend the daze. After recovery, give the player one second during which they cannot be dazed again so they have a chance to escape.
- **Build.** Use **Zet** to place one wall on a valid tile in front of you, without opening a build menu. Walls are unlimited and free, block both players and their swings, and cannot be removed or destroyed by either player. A wall cannot overlap either character or another obstacle. Leave a short pause between placements: a bonk should give enough time to finish a prepared trap, not to build an entire enclosure around someone in open space.
- **Win by trapping.** After a wall is placed, check where each player can still walk, using the same obstacle and corner rules as movement. A player is trapped when they are confined to a pocket of at most four reachable tiles, counting the one they occupy. Fixed arena obstacles and boundaries can form part of the enclosure. The trapped player loses, even if they boxed themselves in; if both are trapped by the same placement, it is a draw. Merely splitting the arena in two is not a win if both players still have more than four reachable tiles. A trap counts whether or not a player is dazed.
- **Reward the winner.** Award the winner five coins per completed win as a starting balance value. Add them directly to the winner's saved coin balance in that adventure world and show the award on the result screen. No pickup is needed. The loser gets no coins, and draws and cancelled matches pay nothing. Award each win only once, including if the winner reconnects. No rankings or other rewards in this first mode.
- **Finish and return.** Show the outcome in Dutch, including a clear **Gevangen!** cue for a trap. If nobody is trapped when the 60-second round ends, show a draw. If either player leaves or disconnects mid-round, cancel the match and return the player who is still connected. Returning players pop back at their entry points or on the nearest safe, free tiles if those points are now blocked. The wooden gate folds away when the duel ends or is cancelled. Discard arena walls and daze effects; apart from the winner's coin award, keep adventure progress unchanged.

**Playtest and acceptance**

- On touch and keyboard, verify that a nearby challenge starts an arena only after acceptance, and that other players can keep playing in the adventure. Verify that a declined or expired challenge does not move anyone.
- From a third player's view, verify the departure puff, the **Duel bezig** gate, and the pop-back and gate cleanup. While the duel is active, verify that a late arrival sees the gate, that the marker does not affect walking or building, and that duelists cannot be targeted on the adventure map. Build on a departure tile and verify the returning player appears on a free tile. Check that cancellation also removes the gate.
- Verify that the daze is visible, wears off, and cannot be chained; that neither player can break a wall; and that a walkable opening from the pocket into the rest of the arena prevents a trap result.
- Play two situations on a tablet: a bonk at the opening of a prepared pocket should give the builder time to close it; a bonk in open space should give the target time to recover and escape before a full trap can be built. Tune daze length, placement spacing, pocket size, and round length if needed. Verify draw, disconnect, and clean return to the adventure.
- Verify that only the winner's balance in that world increases, that the coins remain after reconnecting without paying again, and that draws and cancelled matches award nothing.

The generic team, wall-removal, and reward ideas below remain separate from this mode.
```

## Implementation Plan

- Add a relay-owned challenge and temporary duel lifecycle alongside each adventure.
- Share arena geometry between movement, wall placement, hammer checks, and trap detection; keep arena state out of world saves.
- Add Dutch challenge, arena, and result controls and adventure-side departure, gate, and return effects.
- Verify multiplayer isolation, rewards, and teardown with independent relay clients and keyboard/touch play in the Web export.

## Development Updates

- Implementation accepted and release authorized on 2026-12-14.

- Used a 12-second challenge, 1.1-second wall spacing, and 78-pixel hammer reach. The arena includes mirrored four-tile practice pockets with one open entrance each. Daze, recovery, pocket size, round time, and reward start at the approved values.
- Keyboard controls: **R** to challenge, **Enter** to accept, **Esc** to decline, **E** to bonk, and **F** to place a wall. Touch uses the matching on-screen challenge/response buttons, joystick, **Actie**, and **Zet**.

## Technical Decisions

- The relay owns transient challenges, arena positions, walls, cooldowns, and outcomes. Arena input is separate from adventure motion. Participants keep their world slots but are removed from the adventure roster, building occupancy, and slime targeting. Reliable gate updates and the admission snapshot keep the decorative marker consistent for spectators and late joiners.
- Arena movement, hammer line of sight, and trap detection share solid-tile geometry. Cardinal flood-fill matches movement connectivity because diagonal movement cannot bypass blocked corners. The winning placement only commits after the private five-coin balance update is saved; a failed write rejects that placement so it can be retried.
- On finish or cancellation the relay restores the entry pose on an unoccupied tile (the nearest safe tile center if blocked), invalidates old motion, and discards the arena and gate. Arena state is never serialized into the adventure save.

## Validation

- Godot 4.7.2 gameplay smoke, standalone multiplayer relay, and account-free integration suites passed. Independent WebSocket clients verified consent, decline/expiry, late admission, independent adventure building, targeting isolation, blocked returns, trap geometry, bonk immunity, reward persistence/no replay, 60-second draws, and disconnect cleanup. Earlier runs exposed a too-tight fixture position, asynchronous result assertions, and local browser/relay contention; the final relay suite passed with explicit aim and no concurrent browser run.
- A clean local Web export built successfully. Chrome verification used independent keyboard, emulated-touch, observer, and late-join profiles. Both input methods challenged, answered, bonked, and placed walls. The touch player closed a prepared pocket and returned with the Dutch result and five coins; in a rematch they recovered and moved away after a keyboard bonk in open space. The spectator saw the puff and gate; the late joiner saw the active gate and its cleanup. Leaving through the menu cancelled the rematch and returned the remaining player.
- No physical tablet was available. Still to playtest: whether a prepared-pocket finish feels achievable and an open-space bonk leaves enough escape time, multi-touch and button reach, actual browser performance, and return/draw/disconnect behavior on-device.
- The original request snapshot matches the backlog byte for byte. `git diff --check` passed.
- Release candidate recheck after acceptance: gameplay smoke, standalone multiplayer relay, and account-free integration suites all passed.

## Release

- Date: 2026-12-14
- Version or release reference: commit \`3343827169a701a75ee115f1d2cb23993d4738e5\`, [Pages deployment 49399601319](https://github.com/oliverkocsis/battle-builders/actions/runs/49399601319).
- The production relay restarted at 21:45:43 UTC. The six checked relay and shared rules files matched the release by SHA-256. The import was slow under memory pressure but finished; the service restarted normally with its existing saved-world directory.
- Fresh browser profiles on [the live game](https://battlebuilders.nl/) verified keyboard challenge, touch-emulated acceptance, a trap win, five coins for the winner and none for the other player, return to the adventure, and the gate appearing and clearing for observers and a late joiner. A profile loaded before the cutover initially had an old RPC checksum; the fresh-profile verification had no browser errors.
