# Backlog

<!-- Epics and stories are ordered by priority. Use this template for each story; use a level-two heading for an epic. -->

```md
### Change request title

**Context**
Why are we doing this?

**Requirements**
What needs to be done?
```

---

## V0.1 — First playable adventure

One small village map, collectible materials, buildable walls and floors, destructible terrain, and one enemy that responds to the changing environment. Full definition in [PRODUCT.md](PRODUCT.md). BB-001 through BB-015 are implemented — see `docs/changelog/unreleased/` for their change request records. The stories below are what remains before V0.1 can be released.

### BB-016 — Implement stone paths and water bridges

**Context**
Digging soil is cut from V0.1: the game is viewed top-down, so there is no "underneath" a dug tile to show, and the designers would rather spend this slot on a second floor material and water crossings. The player still gathers wood and stone the same way (cutting trees, mining rocks with Pak), and now has a second, sturdier floor option, plus the ability to build floors over water.

**Requirements**
- Add a new buildable floor, "Stenen pad" (stone path), costing 2 stone, alongside the existing wooden floor. It does not block movement, same as the wooden floor.
- Both wooden floors and stone paths may be built on water tiles as well as the existing buildable ground, to form bridges.
- Building a floor on water makes that tile walkable; taking the floor back down (Pak, refunding materials, as with any other built block) restores the original water tile and its collision, exactly as removing a floor on land reveals the ground beneath it.
- Update collision (and, once BB-021 lands, enemy navigation) immediately when a floor is built or removed on water.

**Reprioritized 2026-12-04:** co-op multiplayer (formerly Phase 5) is pulled forward to right after this point, ahead of the remaining solo-gameplay stories below (BB-017 onward). BB-032 through BB-036 have no gameplay prerequisites beyond what's already built and can start immediately; BB-037 through BB-040 depend on combat/boss/save stories that still appear later in this list, so build those dependencies first even though they're written here.

### BB-034 — Implement shared terrain synchronization

**Context**
Building together is a core pitch of Battle Builders; one player's walls and floors must be the same for everyone in the session.

**Requirements**
- Synchronize placing and removing floors and walls across all clients in the session.
- Depends on BB-012 through BB-016 (building and removal, done) and BB-032.

### BB-035 — Implement resource transaction synchronization

**Context**
Two players reaching for the same tree or rock at once must not both collect it.

**Requirements**
- Prevent duplicate collection of the same resource instance across clients.
- Depends on BB-032.

### BB-041 — Make the shared-resource decision-maker sticky

**Context**
BB-035 picks the player who decides a collect request ("whichever connected
player currently has the lowest id") fresh, from scratch, on every single
request. That has a disclosed edge case: a player who just joined can
immediately become the decision-maker for a tree or rock that others had
already partly collected before they arrived, since they haven't caught up
on it. Electing the decision-maker once and keeping them for as long as
they stay connected, instead of recomputing it per request, shrinks that
window from "every request" down to "only right after the current
decision-maker disconnects."

**Requirements**
- Elect one decision-maker per session (not per request, and not per
  object) using the same "lowest currently connected id" rule already in
  place — no real coin-flip needed, since ids are already handed out
  essentially at random; the only change is computing it once and
  sticking with the answer.
- A player joining partway through is told who the current decision-maker
  is, rather than guessing — similar in spirit to how a late joiner
  already catches up on existing terrain (BB-034).
- When the current decision-maker disconnects, every remaining player
  elects the same replacement (same rule, re-run once) rather than each
  independently recomputing and possibly disagreeing.
- Does not fully remove the original edge case — a freshly-elected
  replacement could still be behind on a specific object it hasn't
  interacted with — but makes it meaningfully rarer.
- Depends on BB-035.

### BB-036 — Implement session permissions

**Context**
Not every joining player should be able to modify everything; a basic permission model keeps shared building predictable.

**Requirements**
- Control who can build and remove terrain in a shared session.
- Depends on BB-032.

### BB-037 — Implement shared combat

**Context**
Fighting together only works if every player's client agrees on enemy state.

**Requirements**
- Synchronize enemy position, attacks and health across clients.
- Depends on BB-018 (health), BB-019 (basic attacks), BB-020 (slime) and BB-021 (dynamic pathfinding), all below, plus BB-032.

### BB-038 — Implement cooperative boss scaling

**Context**
A boss balanced for one player is trivial or impossible for a group.

**Requirements**
- Scale the Slime King's difficulty with the number of players in the session.
- Depends on BB-024 (Slime King, below) and BB-037.

### BB-039 — Implement revival

**Context**
One player's defeat shouldn't necessarily end the group's run.

**Requirements**
- Allow teammates to revive a defeated player instead of forcing an immediate respawn.
- Depends on BB-026 (respawning, below) and BB-037.

### BB-040 — Implement personal rewards in shared sessions

**Context**
Shared sessions must not lose individual progression.

**Requirements**
- Save each player's own earned progression (inventory, coins) independently, even inside a shared session.
- Depends on BB-027 (save and load, below) and BB-032.

### BB-017 — Implement quick-access toolbar

**Context**
The player needs a fast way to select which tool or building material is active, without opening a full inventory screen, on both touch and keyboard.

**Requirements**
- Six-slot toolbar, selectable via number keys on keyboard and toolbar buttons on touch.
- Selection persists and is visible in the HUD.

### BB-018 — Implement health

**Context**
Combat (BB-019 onward) needs a health system to attach damage, healing and defeat to.

**Requirements**
- Player has configurable maximum health, exposed in the Inspector.
- Damage reduces health; health reaching zero triggers defeat.
- Healing is supported for future use even if no healing item exists yet.

### BB-019 — Implement basic attacks

**Context**
The player needs a way to fight back against slimes, using the wooden hammer specified in PRODUCT.md.

**Requirements**
- Short-range melee attack, configurable damage and cooldown.
- Works identically from touch and keyboard input actions.

### BB-020 — Create slime enemy

**Context**
The slime is the first enemy and the vehicle for proving dynamic pathfinding (BB-021).

**Requirements**
- Detects and slowly pursues the player.
- Has health and can be defeated by the player's attack.
- Depends on BB-018 (health).

### BB-021 — Implement dynamic pathfinding

**Context**
Enemies navigating around player-built walls mid-fight is the central idea of Battle Builders. This is the riskiest remaining task — prove it here, not at the end, so a design change is still cheap if it doesn't work.

**Requirements**
- Slime recalculates its path around walls placed or removed during the fight.
- Does not recalculate every frame.
- Depends on BB-014 (wall placement, done) and BB-020.

### BB-022 — Implement monster rewards

**Context**
Defeating enemies should feel worthwhile and feed the coin economy used for the Slime King's victory reward.

**Requirements**
- Defeated slimes award coins or materials, configurable per enemy type.

### BB-023 — Implement treasure chests

**Context**
PRODUCT.md's level layout includes a treasure chest in the boss clearing as a discovery reward.

**Requirements**
- Chests can be opened once via Interact and grant their configured reward.
- Depends on BB-010 (inventory, done).

### BB-024 — Create Slime King

**Context**
The boss of V0.1, per PRODUCT.md: a basic boss with a basic attack, a telegraphed ground attack, and the ability to summon slimes.

**Requirements**
- Configurable health, movement speed, attack damage and cooldowns per PRODUCT.md's balancing values.
- Ground attack shows a visible warning before it lands.
- Depends on BB-020.

### BB-025 — Implement victory condition

**Context**
Defeating the Slime King is V0.1's win condition.

**Requirements**
- Defeating the boss registers completion exactly once and triggers the victory reward.
- Depends on BB-024.

### BB-026 — Implement respawning

**Context**
Defeat must not be permanent, per PRODUCT.md.

**Requirements**
- On health reaching zero, respawn the player at the village spawn point.
- Collected materials and progression are retained; an uncompleted boss battle restarts.
- Depends on BB-018.

### BB-027 — Implement save and load

**Context**
Progress must survive closing and reopening the browser tab, per PRODUCT.md's success criteria.

**Requirements**
- Save inventory, coins, modified/constructed terrain, player position and boss-defeated state as versioned JSON in `user://`.
- Call `JavaScriptBridge.force_fs_sync()` after every write.
- Write to a temporary file then replace the current save; keep the previous save as a backup.
- Autosave after significant transactions and periodically during play.
- Depends on BB-025.

### BB-028 — Create main menu

**Context**
The player needs an entry point to start or continue a saved game.

**Requirements**
- Start and continue options.
- Depends on BB-027.

### BB-029 — Add sounds and effects

**Context**
Gameplay feedback (collecting, building, attacking, defeat, victory) is currently silent/unanimated.

**Requirements**
- Add sound and basic visual effects for the core mechanics implemented so far.

### BB-030 — Playtest and balance on the tablet

**Context**
V0.1's definition of done requires verification on a real tablet, not just a desktop browser.

**Requirements**
- Play the full adventure start-to-finish on the target tablet by touch only.
- Confirm the performance and definition-of-done checklist in PRODUCT.md / the V0.1 release change request.
- Depends on all previous V0.1 stories.

### BB-031 — Update deploy workflow off deprecated Node.js 20

**Context**
GitHub's Deploy to GitHub Pages run for BB-016 flagged that `actions/checkout@v4` and `actions/upload-artifact@v4` target a deprecated Node.js 20 runtime, forced onto Node.js 24 for now. Not urgent — the deploy still succeeds — but GitHub will eventually stop supporting the old runtime outright.

**Requirements**
- Update `.github/workflows/deploy.yml`'s actions to versions that target a supported Node.js runtime.
- Confirm the Pages deploy still succeeds end to end afterward.

---

## The complete long-term concept

The original pitch from the game designers (Aron, Samuel and Ole), translated to English, kept here as shared context for the phases below. None of it is released; [PRODUCT.md](PRODUCT.md) specifies only what has actually shipped.

> Build your own world, discover new areas, fight together with friends and defeat giant monsters.
>
> Battle Builders is a colorful 2D game combining the freedom of Minecraft with the exciting battles and unlocking of Brawl Stars.
>
> You look down at an angle on a world full of cities, forests, mountains, villages and underground caves. You play as a funny, cartoonish character that you can keep customizing and improving.
>
> You start with a small base. From this base you go on adventures, gather materials, discover treasures and fight monsters. With everything you collect, you can expand your base into a house, a castle, or even a secret underground fortress.
>
> At your base you can also design, build and improve your own machines and vehicles.
>
> During fights you can change the world. You can build walls to protect yourself and your friends, and break down obstacles to open new paths.
>
> Together with friends you can defeat big monsters. Each region has its own final boss. When you defeat it, you unlock a new region with new materials, monsters, vehicles and possibilities.
>
> You can also compete against other players in special arenas where everyone can build and fight.
>
> The biggest and strongest monster is the giant Stone Bear.
>
> Everything in Battle Builders can be earned by playing. You never need real money. The fights are exciting, funny and suitable for children, without blood or scary imagery.

### What can you do?

| Activity | What you can do |
|---|---|
| Build | Make houses, castles, walls, towers, bridges and secret bases. |
| Discover | Find new areas, hidden treasures and special monsters. |
| Fight | Battle monsters and large bosses, alone or with friends. |
| Design | Assemble your own machines and vehicles from different parts. |
| Collect | Collect new characters, tools, vehicles, materials and special items. |
| Trade | Sell materials and buy new things with in-game currency. |
| Improve | Keep making your character, equipment, vehicles and base better. |
| Compete | Battle other players in special arenas. |

### The regions

| Level | Region | Boss | What you unlock |
|---|---|---|---|
| 1 | The Green Village | The great Slime King | Basic tools and new building materials |
| 2 | The Wild Forest | The Walking Tree Monster | Woodworking, better equipment and new traps |
| 3 | The Abandoned City | The Scrap Robot | Vehicles, machines and metal parts |
| 4 | The Deep Caves | The Crystal Monster | Rare materials and special powers |
| 5 | The Stone Mountains | The giant Stone Bear | Legendary equipment and new building possibilities |

After defeating the Stone Bear, players can keep playing: improving their base, designing new vehicles, and going on adventures together with friends.

---

## Phase 2 — Personal base

Introduce the permanent home location and meaningful progression between adventures.

### Separate base map

**Context**
A permanent construction area distinct from adventure regions is the foundation for crafting, storage and equipment progression.

**Requirements**
- A dedicated base map the player can build on persistently, separate from adventure maps.

### Region transitions

**Context**
Players need to travel between the base and adventure maps.

**Requirements**
- A way to leave the base for an adventure region and return.

### Storage containers

**Context**
Base-building needs a way to park resources outside the player's personal inventory.

**Requirements**
- Storage containers the player can deposit into and withdraw from.

### Crafting

**Context**
Equipment progression needs a way to turn materials into gear.

**Requirements**
- Create equipment from defined recipes (materials in, item out).

### Shop

**Context**
Coins need a sink, and players need a way to acquire equipment without crafting it.

**Requirements**
- Purchase and sell items using coins.

### Equipment

**Context**
Players should be able to improve their loadout over time.

**Requirements**
- Select and upgrade tools and weapons.

### Persistent construction

**Context**
Base buildings must survive between sessions.

**Requirements**
- Save and restore buildings at the base.

## Phase 3 — Campaign and additional content

Introduce the remaining four adventure regions (Wild Forest, Abandoned City, Deep Caves, Stone Mountains), each with a new mechanic and boss — see the regions table above.

### World map

**Context**
Players need to see and choose between unlocked and locked regions.

**Requirements**
- Display unlocked and locked regions; select one to travel to.

### Region progression

**Context**
The campaign unlocks regions by defeating bosses, not by purchase.

**Requirements**
- Unlock a new region only after defeating the preceding region's boss.

### New materials

**Context**
Later regions introduce iron, mechanical parts and crystals, per the regions table above.

**Requirements**
- Introduce iron, mechanical parts and crystals, each tied to their region.

### Enemy variety

**Context**
Repeating the slime everywhere would make later regions feel the same as the first.

**Requirements**
- Introduce enemies with different combat behaviors per region.

### Boss framework

**Context**
Four more bosses are coming; boss logic should be reusable rather than bespoke per boss.

**Requirements**
- Support multi-stage boss logic reusable across bosses.

### Additional bosses

**Context**
Per the regions table above: the Walking Tree Monster, the Scrap Robot and the Crystal Monster.

**Requirements**
- Implement the Tree Monster, Scrap Robot and Crystal Monster bosses.

### Stone Bear

**Context**
The Stone Bear is the signature final boss of the five-region campaign, explicitly requested by the designers.

**Requirements**
- Implement the final campaign boss with its described attacks (ground stomp, stone charge, rock throw, summon rocklings, crystal shield) and three health-based stages.

### Additional recipes

**Context**
New materials from later regions need crafting uses.

**Requirements**
- Expand construction and equipment recipes to use the new materials.

## Phase 4 — Machines and vehicles

Modular, component-based design and operation of machines and vehicles, directly requested by the designers.

### Vehicle controller

**Context**
Vehicles are a headline long-term feature from the original concept.

**Requirements**
- Enter, drive and exit a vehicle.

### Vehicle inventory

**Context**
Vehicles should be useful for more than transport.

**Requirements**
- Vehicles carry additional resource storage.

### Vehicle definitions

**Context**
Multiple vehicle types are wanted, not one fixed vehicle.

**Requirements**
- Configurable vehicle types (speed, durability, storage, terrain capability).

### Garage

**Context**
Players should assemble vehicles from parts, not just pick a preset.

**Requirements**
- A garage interface for assembling compatible components into a vehicle.

### Workshop

**Context**
Machines need a dedicated construction location at the base.

**Requirements**
- A workshop facility for constructing machines.

### Machine operation

**Context**
Machines should do something useful, not just exist.

**Requirements**
- Machines consume inputs and produce outputs over time.

### Automatic mining

**Context**
One concrete payoff for machines: automating resource gathering.

**Requirements**
- A machine that gathers materials without direct player action.

### Customization

**Context**
Players should be able to make "their" vehicle or machine, not an identical one.

**Requirements**
- Change components, appearance and performance of owned vehicles/machines.

## Phase 5 — Competitive multiplayer

Dedicated battle arenas, separate from the cooperative campaign.

### Arena loading

**Context**
Competitive matches need their own temporary space, independent of the persistent world.

**Requirements**
- Start independent, temporary arena maps.

### Team management

**Context**
Competitive modes are team-based.

**Requirements**
- Assign players to teams.

### Match state

**Context**
A match needs a defined lifecycle.

**Requirements**
- Track waiting, active, finished states and the resulting outcome.

### Equal starting equipment

**Context**
Fair competition requires a level playing field regardless of campaign progress.

**Requirements**
- Standardize starting equipment for all competitors.

### Arena construction

**Context**
Building as a tactic should also apply in competitive play.

**Requirements**
- Allow building and removal during matches.

### Game modes

**Context**
Per the concept doc: at least Battle Builders (build-and-destroy) and Treasure Hunt modes.

**Requirements**
- Implement the Battle Builders and Treasure Hunt game modes.

### Match rewards

**Context**
Competing should be worth doing.

**Requirements**
- Award coins and cosmetic rewards for match participation/results.

### Arena reset

**Context**
Temporary structures must not persist between matches.

**Requirements**
- Restore the arena to its original state after each match.

## Phase 6 — Multiplayer infrastructure: real sessions

Right now there is exactly one shared session: every connected player joins
the same game automatically, and the relay server (BB-032) only forwards
network traffic — it has no game state of its own. BB-034 and BB-035 worked
around that by having clients agree among themselves on who decides shared
terrain and resource state, which works but has a disclosed edge case (see
`docs/changelog/` for BB-034/BB-035) and leaves every client trusted to
police itself — nothing stops a modified client from skipping material
costs or granting itself extra resources. The two stories below replace
that with a real server and let more than one group play at once.

### Make the relay server authoritative

**Context**
The relay currently loads no game scene and can't run any logic of its
own — BB-034/BB-035 had to invent a client-side "whichever connected peer
has the lowest id decides" rule instead of one trusted referee, which can
occasionally pick a player whose own information is out of date. A server
that actually runs the game's shared-state logic removes that workaround
entirely and stops any client from being able to cheat on costs or
collection.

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

### Let players create or join a specific game

**Context**
Every connected player currently shares one global session, so the game
can't support more than one group playing at the same time, and there is
no way to choose who you play with. The designers wanted a code, or a list
of open games to pick from.

**Requirements**
- Starting the game offers "start a new game" (gets a shareable code) or
  "join a game" (enter a code, or pick one from a short list of currently
  open games).
- The server (see above) keeps each game's terrain and resources
  completely separate from every other game running at the same time.
- A sensible maximum number of players per game, with a clear message if
  a game is full.
- Joining with no code still works for the common case of a small group of
  friends who all just want to play together, so this adds a choice
  rather than a required extra step.
- Depends on the server being authoritative (above) — each game needs its
  own independently-tracked state, which only a server can keep straight.
