# V0.1 — First playable adventure

One small village map, collectible materials, buildable walls and floors, destructible terrain, and one enemy that responds to the changing environment. Full definition in [PRODUCT.md](../PRODUCT.md). See the [changelog](../changelog/) for released work.

**Reprioritized 2026-12-04:** co-op multiplayer (formerly Phase 5) is pulled forward to right after BB-016, ahead of the remaining solo-gameplay stories below (BB-017 onward). BB-032 through BB-036 have no gameplay prerequisites beyond what's already built and can start immediately; BB-037 through BB-040 depend on combat/boss/save stories that still appear later in this list, so build those dependencies first even though they're written here.

**Reprioritized 2026-12-09:** Account-free games are the top priority. Complete the authoritative relay prerequisite first, then deliver create, join, and reconnect, followed by saved worlds. This work precedes BB-036.

## Let players start, join, and return to a game without an account

**Status**
Top development priority. Draft for product review.

**Context**
Opening Battle Builders currently puts everyone in one shared world. Players should choose where they play, invite friends in one step, and be able to pick up their shared world after everyone leaves. Creating a world should also work for one player who wants to start alone and invite friends later.

**Requirements**

- On opening the game, show **Start a new game** and **Join a game** before entering a world. A successful create or join selects exactly one world. Games are accessible by invitation only.
- Starting a game creates a fresh world and places the creator in it. Show its six-character join code as two groups of three separated by a hyphen, for example `K7M-4TX`, with a **Copy invite link** action the creator can use while playing.
- Generate codes that are unique among available games, use letters and digits, and omit lookalike characters such as `0`/`O` and `1`/`I`. On the join screen, show two three-character input groups with a hyphen between them. Accept lowercase input, ignore leading and trailing spaces, and let players paste the full code with or without the hyphen. An invite link opens the join screen with the game selected. Confirming the join is a single action.
- Joining requires only the code or link. Anyone holding a valid invitation can enter an available slot. Limit repeated failed code attempts. Propose a maximum of four simultaneous players per world, including the creator. Show clear feedback for invalid or expired invitations, a full game, and connection failures, and let players try again.
- Keep each world's players, terrain edits, constructions, and depleted resources separate. A late joiner sees the current shared world. If the creator leaves, the remaining players can keep playing. If a player's connection drops, offer to reconnect to the same world.
- Save shared world changes so the world survives everyone leaving and a server restart. Keep it available for 30 days after the last player disconnects. A successful return brings the same world back into use and starts a fresh 30-day window when it becomes empty again. Delete the saved world when that window runs out. An old invite link must never open a different world.
- On a browser that remembers the last game, offer **Continue last game** while it is available. The same code or link lets players return to the shared world from another device. Personal inventory and cross-device player identity remain covered by separate backlog items.
- Verify with two independent groups using browser clients against the relay. Cover late joins, the creator leaving, reconnection, isolation between worlds, restoration after a relay restart, and expiration at the 30-day boundary.

**Dependency**
The authoritative server work below must establish and own each world's state. If delivered in stages, ship reliable create, join, and reconnect first, then add saved worlds and the 30-day return flow.

## Make the relay server authoritative

**Context**
This is the first implementation step for account-free games. The relay
currently loads no game scene and can't run any logic of its
own — BB-034/BB-035 had to invent a client-side "whichever connected peer
has the lowest id decides" rule instead of one trusted referee, which can
occasionally pick a player whose own information is out of date. A server
that actually runs the game's shared-state logic removes that workaround
entirely and stops any client from being able to cheat on costs or
collection. The [BB-034/035/041 release record](../changelog/20261205_bb-034-035-041-shared-terrain-and-resources.md)
documents the current synchronization limitation.

**Requirements**
- The relay server loads the terrain and resource logic itself and becomes
  the one source of truth for both.
- Clients send requests ("I want to build here", "I want to collect from
  this object") instead of deciding the outcome themselves and announcing
  it; the server validates and applies them.
- Each player's own inventory stays only on their own client, never
  server-held — personal progression is explicitly not shared state (see
  BB-040).
- Remove `TerrainSync`'s and `Collectable`'s client-side "lowest peer id"
  arbitration once the server can answer directly.
- Existing gameplay (BB-032 through BB-035) behaves identically to
  players; this is an internal architecture change, not a visible new
  feature.
- Depends on BB-034 and BB-035 (already built); replaces their client-side
  arbitration, not their request/response shape.

## BB-036 — Implement session permissions

**Context**
Not every joining player should be able to modify everything; a basic permission model keeps shared building predictable.

**Requirements**
- Control who can build and remove terrain in a shared session.
- Depends on BB-032.

## BB-037 — Implement shared combat

**Context**
Fighting together only works if every player's client agrees on enemy state.

**Requirements**
- Synchronize enemy position, attacks and health across clients.
- Depends on BB-018 (health), BB-019 (basic attacks), BB-020 (slime) and BB-021 (dynamic pathfinding), all below, plus BB-032.

## BB-038 — Implement cooperative boss scaling

**Context**
A boss balanced for one player is trivial or impossible for a group.

**Requirements**
- Scale the Slime King's difficulty with the number of players in the session.
- Depends on BB-024 (Slime King, below) and BB-037.

## BB-039 — Implement revival

**Context**
One player's defeat shouldn't necessarily end the group's run.

**Requirements**
- Allow teammates to revive a defeated player instead of forcing an immediate respawn.
- Depends on BB-026 (respawning, below) and BB-037.

## BB-040 — Implement personal rewards in shared sessions

**Context**
Shared sessions must not lose individual progression.

**Requirements**
- Save each player's own earned progression (inventory, coins) independently, even inside a shared session.
- Depends on BB-027 (save and load, below) and BB-032.

## BB-017 — Implement quick-access toolbar

**Context**
The player needs a fast way to select which tool or building material is active, without opening a full inventory screen, on both touch and keyboard.

**Requirements**
- Six-slot toolbar, selectable via number keys on keyboard and toolbar buttons on touch.
- Selection persists and is visible in the HUD.

## BB-018 — Implement health

**Context**
Combat (BB-019 onward) needs a health system to attach damage, healing and defeat to.

**Requirements**
- Player has configurable maximum health, exposed in the Inspector.
- Damage reduces health; health reaching zero triggers defeat.
- Healing is supported for future use even if no healing item exists yet.

## BB-019 — Implement basic attacks

**Context**
The player needs a way to fight back against slimes, using the wooden hammer specified in PRODUCT.md.

**Requirements**
- Short-range melee attack, configurable damage and cooldown.
- Works identically from touch and keyboard input actions.

## BB-020 — Create slime enemy

**Context**
The slime is the first enemy and the vehicle for proving dynamic pathfinding (BB-021).

**Requirements**
- Detects and slowly pursues the player.
- Has health and can be defeated by the player's attack.
- Depends on BB-018 (health).

## BB-021 — Implement dynamic pathfinding

**Context**
Enemies navigating around player-built walls mid-fight is the central idea of Battle Builders. This is the riskiest remaining task — prove it here, not at the end, so a design change is still cheap if it doesn't work.

**Requirements**
- Slime recalculates its path around walls placed or removed during the fight.
- Does not recalculate every frame.
- Depends on BB-014 (wall placement, done) and BB-020.

## BB-022 — Implement monster rewards

**Context**
Defeating enemies should feel worthwhile and feed the coin economy used for the Slime King's victory reward.

**Requirements**
- Defeated slimes award coins or materials, configurable per enemy type.

## BB-023 — Implement treasure chests

**Context**
PRODUCT.md's level layout includes a treasure chest in the boss clearing as a discovery reward.

**Requirements**
- Chests can be opened once via Interact and grant their configured reward.
- Depends on BB-010 (inventory, done).

## BB-024 — Create Slime King

**Context**
The boss of V0.1, per PRODUCT.md: a basic boss with a basic attack, a telegraphed ground attack, and the ability to summon slimes.

**Requirements**
- Configurable health, movement speed, attack damage and cooldowns per PRODUCT.md's balancing values.
- Ground attack shows a visible warning before it lands.
- Depends on BB-020.

## BB-025 — Implement victory condition

**Context**
Defeating the Slime King is V0.1's win condition.

**Requirements**
- Defeating the boss registers completion exactly once and triggers the victory reward.
- Depends on BB-024.

## BB-026 — Implement respawning

**Context**
Defeat must not be permanent, per PRODUCT.md.

**Requirements**
- On health reaching zero, respawn the player at the village spawn point.
- Collected materials and progression are retained; an uncompleted boss battle restarts.
- Depends on BB-018.

## BB-027 — Implement save and load

**Context**
Progress must survive closing and reopening the browser tab, per PRODUCT.md's success criteria.

**Requirements**
- Save inventory, coins, modified/constructed terrain, player position and boss-defeated state as versioned JSON in `user://`.
- Call `JavaScriptBridge.force_fs_sync()` after every write.
- Write to a temporary file then replace the current save; keep the previous save as a backup.
- Autosave after significant transactions and periodically during play.
- Depends on BB-025.

## BB-028 — Create main menu

**Context**
The player needs an entry point to start or continue a saved game.

**Requirements**
- Start and continue options.
- Depends on BB-027.

## BB-029 — Add sounds and effects

**Context**
Gameplay feedback (collecting, building, attacking, defeat, victory) is currently silent/unanimated.

**Requirements**
- Add sound and basic visual effects for the core mechanics implemented so far.

## BB-030 — Playtest and balance on the tablet

**Context**
V0.1's definition of done requires verification on a real tablet, not just a desktop browser.

**Requirements**
- Play the full adventure start-to-finish on the target tablet by touch only.
- Confirm the performance and definition-of-done checklist in PRODUCT.md / the V0.1 release change request.
- Depends on all previous V0.1 stories.

## BB-031 — Update deploy workflow off deprecated Node.js 20

**Context**
GitHub's Deploy to GitHub Pages run for BB-016 flagged that `actions/checkout@v4` and `actions/upload-artifact@v4` target a deprecated Node.js 20 runtime, forced onto Node.js 24 for now. Not urgent — the deploy still succeeds — but GitHub will eventually stop supporting the old runtime outright.

**Requirements**
- Update `.github/workflows/deploy.yml`'s actions to versions that target a supported Node.js runtime.
- Confirm the Pages deploy still succeeds end to end afterward.
