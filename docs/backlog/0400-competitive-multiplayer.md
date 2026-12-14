# Phase 5 — Competitive multiplayer

Dedicated battle arenas, separate from the cooperative campaign.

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

## Arena loading

**Context**
Competitive matches need their own temporary space, independent of the persistent world.

**Requirements**
- Start independent, temporary arena maps.

## Team management

**Context**
Competitive modes are team-based.

**Requirements**
- Assign players to teams.

## Match state

**Context**
A match needs a defined lifecycle.

**Requirements**
- Track waiting, active, finished states and the resulting outcome.

## Equal starting equipment

**Context**
Fair competition requires a level playing field regardless of campaign progress.

**Requirements**
- Standardize starting equipment for all competitors.

## Arena construction

**Context**
Building as a tactic should also apply in competitive play.

**Requirements**
- Allow building and removal during matches.

## Game modes

**Context**
Per the [product vision](../PRODUCT-VISION.md): at least Battle Builders (build-and-destroy) and Treasure Hunt modes.

**Requirements**
- Implement the Battle Builders and Treasure Hunt game modes.

## Match rewards

**Context**
Competing should be worth doing.

**Requirements**
- Award coins and cosmetic rewards for match participation/results.

## Arena reset

**Context**
Temporary structures must not persist between matches.

**Requirements**
- Restore the arena to its original state after each match.
