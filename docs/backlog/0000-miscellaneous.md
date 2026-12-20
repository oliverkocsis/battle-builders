# Miscellaneous improvements

Playtest feedback on the current adventure and 1v1 duel. Items are kept in the original order. Suggested tuning values are starting points for playtesting, not final balance or approval to start development.

## Make Puddle Lurkers more challenging

**Context**
Puddle Lurkers are too easy to chase off. They currently have five hearts and wait three seconds after a jump.

**Requirements**
- Increase health and shorten the recovery between jumps. Start playtesting at seven hearts and two seconds of recovery, with both values editable in the Godot Inspector.
- Keep the landing warning readable and give the player time to dodge. Idle slimes stay harmless until provoked. Keep jump damage, hammer damage, coin rewards and the rule that only one slime at a time commits to attacking any one player.
- Verify that the wooden hammer takes more hits, upgrades still take fewer hits than the wooden hammer, and a player on touch controls can dodge after seeing the warning.

## Make Trap Your Friend more active

**Context**
The 60-second duel often ends before players can set up a trap. Placing walls under pressure is too difficult, so there are too few exchanges where one player attacks or builds and the other responds.

**Requirements**
- Give players more time to set up and finish a trap. Start playtesting with a 120-second limit and keep the remaining time visible to both players.
- Make valid wall placements easier to aim and chain together. Use the improved placement preview below, give clear feedback for blocked or cooldown-limited attempts, and try a shorter interval between placements than the current 1.1 seconds.
- Keep trapping as the win condition. On touch and keyboard, verify that a bonk can give a player time to close a prepared trap, but that an opponent bonked in open space still has a chance to escape.
- Keep equal equipment, the existing win reward, and the draw and disconnect rules. Playtest the faster bonk-and-build loop before deciding whether the duel also needs a new move.

## Make targeting and placement easier

**Context**
It takes too much precision to line up a build tile or a hammer swing, especially against a moving opponent in a duel.

**Requirements**
- Show which target **Actie** will affect and which tile **Zet** will use before the player presses either button. Make both previews readable on touch and keyboard, without relying on color alone.
- Make the intended target easier to acquire and keep selected through small direction changes. A player should be able to change targets by deliberately turning, and an eligible nearby opponent should not require exact alignment to bonk.
- Each press affects only the previewed target or tile. If it is no longer valid, do not silently hit or build somewhere else. Preserve reach, obstacle, protected-tile and occupancy rules.
- Verify a moving duel opponent near a wall, two adjacent build tiles, and an adventure scene with a resource and a slime close together. Players should be able to tell what will happen and act on their intended target.

## Let idle monsters roam

**Context**
Monsters that stay where they spawn make the map feel static. Start with Puddle Lurkers, the current adventure enemy.

**Requirements**
- While idle, slimes periodically pick a random reachable destination within their roaming area, move there and pause before choosing again. Use walkable routes and keep protected spawn and shop areas clear.
- Roaming does not start combat. A provoked slime switches to its existing pursuit behavior and returns to roaming when the encounter resets. If construction blocks its route, choose another reachable destination or wait if boxed in.
- Verify that players in the same world, including a late joiner, see the same movement, and that an idle slime can pass near a player without attacking.

## Regrow harvested trees

**Context**
Once a tree is fully harvested, it is gone for good. A shared world should replenish its wood supply over time.

**Requirements**
- Regrow a fully harvested tree at its original spot with its normal wood yield after a configurable delay. Start playtesting with five minutes. Rocks are unchanged.
- If a player, building or another object occupies the spot when the tree is due, defer regrowth until it is clear. Never remove a building or displace a player to regrow a tree.
- Treat regrowth as shared world state: rejoining or restarting the server must not reset the timer or create a duplicate tree. Verify depletion, an occupied regrowth spot, and successful harvesting after the tree returns.

## Support PlayStation controllers

**Context**
Players want to use a PlayStation controller instead of relying on touch or keyboard during play.

**Requirements**
- Support movement and facing, **Actie**, opening and navigating **Bouw**, **Zet**, and challenging, accepting or declining a duel with the controller. Show the button mappings in the existing controls help.
- Verify with a physical controller in the published Web build: gather resources, build a wall, fight a slime, and play a duel without switching input devices during gameplay. Keyboard and touch keep working.
- Confirm which controller model and browser/device to support first, and whether controller-only navigation is also needed for the start/join menus. Entering a game code is outside the proposed gameplay scope.
