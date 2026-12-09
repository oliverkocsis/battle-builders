# Account-free multiplayer games

## Original Request

These two V0.1 backlog items form the top-priority multiplayer change. The user authorized implementation after approving the six-character code layout and priority.

```md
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
```

## Implementation Plan

- Have the relay admit players into individual worlds and own their shared state.
- Add the opening menu, invitations, and reconnect flow. Persist world changes and remove expired worlds.
- Verify existing gameplay and exercise the new flow through the relay.

## Development Updates

- 2026-12-09. Implemented the start, join, and continue flows, including split code entry, browser paste, and shareable links. Replaced the global session and client election with server-owned worlds.
- 2026-12-09. Added persistent world saves and authorization receipts for a tab reconnecting during an action. Added the relay import step and a persistent systemd state directory for release.

- 2026-12-09. The user accepted the implementation and authorized release as verified.

## Technical Decisions

- The relay validates shared interactions using each world's terrain, resources, and reported player positions. Material balances stay in the local backpack and are adjusted after the relay confirms a change.
- The four-player limit includes the creator. Invite URLs identify one world independently of its six-character code. A tab can reconnect to the same world and recover its latest confirmed receipt. Persistent personal inventory and cross-device player identity are covered by separate backlog items.
- An accepted change and its receipt are written together before confirmation. An empty world's 30-day window starts on the last disconnect. Periodic saves keep an occupied world's recovery window current during a relay crash.

## Validation

- Passed the Godot gameplay smoke test and the WebSocket transport test.
- Passed the account-free integration test against the headless relay. Verified separate worlds, same-room movement, late joins, concurrent collection, the four-player limit, creator departure, reconnect receipts, restoration after a relay restart, expiration, and failed-code throttling. Expiration was exercised with a save at the 30-day boundary.
- Exported the Web build and tested two groups in desktop Chrome. Verified fast typing and pasting a formatted code, copying and opening an invite URL, confirming a join, and returning to the same world after restarting the relay.
- Passed `git diff --check` and shell syntax validation for `deploy/deploy_relay.sh`. Physical tablet testing and production release verification remain outstanding.

- 2026-12-09 release check. Gameplay smoke checks passed. An initial relay test connected before the local relay was ready. The test now retries startup connections, and two consecutive full runs passed.

## Release

- Date: 2026-12-09
- Version or release reference: commit `61ab0135c48a10bacd6f3eb8020003ac0d72e8d3`
- The production relay restarted successfully with the matching source files and its persistent state directory. [GitHub Pages run 48384900175](https://github.com/oliverkocsis/battle-builders/actions/runs/48384900175) passed the gameplay and multiplayer tests and published the Web build.
- Two Chrome clients created and joined the same world on [the live site](https://battlebuilders.nl/) over the public TLS relay. The copied invitation opened that world, the relay wrote its save, and the same browser reopened it after both clients left.
- GitHub Actions reported the existing Node.js runtime warning tracked in BB-031. The user accepted release with physical tablet testing outstanding.
