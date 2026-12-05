# BB-034, BB-035, BB-041: Shared terrain, shared resource collection, sticky decision-maker

## Original Request

<!-- Epic: V0.1 — First playable adventure, reprioritized co-op multiplayer (see docs/BACKLOG.md). Reprioritized 2026-12-04: co-op multiplayer pulled forward to right after BB-016; BB-032 through BB-036 have no gameplay prerequisites beyond what's already built. BB-041 was added during BB-035's implementation, as a refinement to it. -->

```md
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
```

## Implementation Plan

Builds on BB-032/BB-033's relay and per-peer avatar spawning. The relay
(`scenes/server/relay_server.gd`) stays scene-less per BB-032's constraint
— no game logic moves onto it in this change. Two different problems need
two different approaches:

- **Terrain (BB-034)** needs every connected client's `ConstructionLayer`/
  `player_built` to converge, plus a way for a late joiner to catch up.
  Planned approach: broadcast every build/dismantle to all peers (`call_local`
  so the actor applies through the same path as everyone else), and have a
  newly-joined client ask any other connected peer for a snapshot — no
  single "authority" needed here, since every connected peer's terrain state
  is already correct once broadcasts land.
- **Resource collection (BB-035)** needs exactly one decision per object per
  moment, to close the actual race (two players pressing Interact on the
  same tree at once). Planned approach: a request/confirm/deny round trip
  arbitrated by one elected peer, with materials only ever added to the
  requester's own inventory (never the arbiter's).
- **BB-041** was scoped after first shipping BB-035's straightforward "lowest
  connected id, recomputed every request" election and finding, during
  implementation, that it had a sharper edge than first described: Godot
  assigns peer ids essentially at random, not by join order, so a client
  could become the decision-maker for an object it has no history with
  immediately upon joining, not just in some theoretical corner case. Added
  a session-wide `ResourceArbiter` that elects once and stays, asked by late
  joiners rather than recomputed by them.

## Technical Decisions

- **No single "authority" for terrain, by design.** `TerrainSync`
  (`systems/network/terrain_sync.gd`, a child of `ConstructionController`)
  has `broadcast_build`/`broadcast_dismantle` (`@rpc("any_peer", "call_local",
  "reliable")`) driving a new `ConstructionController.apply_build`/
  `apply_dismantle` — the tilemap/collision mutation, split out from the
  existing `try_build`/`try_dismantle`, which now only run the rule checks
  and the acting player's own material cost/refund before broadcasting.
  `request_terrain_snapshot`/`receive_terrain_snapshot` let a joining client
  ask any one other connected peer (picked by lowest id, just as a
  deterministic choice — not an authority) and get answered unconditionally.
- **Resource collection needs a real decision-maker.** `Collectable` gained
  `request_collect()` → `_handle_collect_request` (checks `quantity`, decides
  `wanted`, replies `_confirm_collect`/`_deny_collect` to the requester only,
  and `_broadcast_depleted` to everyone so the shake/disappear visuals and
  remaining count stay in sync). `collect_into()` was removed — its two
  halves (decrement + reply vs. add-to-inventory) now live on the arbiter
  side and the requester side respectively, since the arbiter never has
  access to a remote player's own `Inventory`.
- **Self-targeted RPCs need `call_local`.** Discovered the hard way: Godot
  rejects `rpc_id(my_own_id, ...)` outright ("RPC on yourself is not allowed
  by selected mode") unless the method's `@rpc` annotation includes
  `call_local` — it does not silently resolve to a plain local call as the
  docs' phrasing suggests. Every RPC that could legitimately target the
  calling peer itself (the common case: the elected decision-maker collecting
  for themselves) needed this added.
- **`multiplayer.get_peers()` returns `PackedInt32Array`, which has no
  `.filter()`** in this Godot version — every election helper wraps it as
  `Array(multiplayer.get_peers())` first.
- **GDScript lambda closures capture value-type locals by value, not by
  reference.** A `var count := 0` mutated inside a `func(...): count += 1`
  connected to a signal never updates the outer scope's `count`. Discovered
  while writing `resource_collect_test.gd`'s race assertions; fixed by
  boxing in a one-element `Array` instead (`var count := [0]`, mutate
  `count[0]`), which is a reference type.
- **Peer ids are not join-ordered — tried and reverted a per-client
  "peers before me" snapshot.** First attempt at closing BB-035's edge case
  had each `TerrainSync`/`Collectable` record `multiplayer.get_peers()` once,
  at join time, and always defer to anyone in that list. This made a
  genuinely new bug worse: different clients' snapshots, captured at
  different moments, could disagree about who the senior peer even was,
  causing a correctly-addressed RPC to go completely unanswered (the
  receiving peer's own snapshot said someone else was senior, so it ignored
  the request). Reverted for terrain (no authority needed there at all, see
  above) and reverted for resources in favor of BB-041's sticky, explicitly
  asked-and-told election — same underlying "lowest id" rule, but
  established once and propagated by asking, not independently recomputed
  from a private, possibly-stale snapshot.
- **`ResourceArbiter` is one node per client, not one per `Collectable`.**
  Added to `scenes/main/game.tscn` (named explicitly — an auto-named node
  would get a different name per peer in the headless multi-peer test
  harness, breaking RPC addressing, which depends on matching relative
  paths). `game.gd` wires the same instance onto every tree/rock (via the
  existing `"collectables"` group) and calls `establish_if_needed()` once,
  right after spawning avatars; `_remove_player` now also calls
  `reelect_if_current_disconnected()` so a real disconnect re-elects for
  every remaining client.
- **Godot's global script class cache needs an explicit rebuild for a brand
  new `class_name`.** A fresh script's class isn't visible to other scripts
  referencing it by name until something rescans the project — plain
  `godot --headless --script ...` runs don't trigger this on their own.
  `godot --headless --editor --quit-after 60 --path .` (the same warm-up
  `.github/workflows/deploy.yml` already runs before its own first export)
  fixes it; without it, dependent scripts fail to parse with a misleading
  "Could not find type X" error that looks unrelated to the real cause.

## Validation

- New headless test `tests/terrain_sync_test.gd`: two clients build and
  dismantle a wall, confirming convergence on `ConstructionLayer`/
  `player_built` each time; a third client then joins only after the wall
  exists and confirms it catches up via a snapshot instead of starting
  blank. 6 consecutive full runs, 0 failures each time.
- New headless test `tests/resource_collect_test.gd`: two clients request
  to collect from "the same" tree (same node name/path) in the same frame;
  confirms exactly one is granted the wood, the other is denied or simply
  sees the tree vanish (both are acceptable outcomes — the one invariant
  checked is that no client is ever told both "granted" and "gone" for the
  same tree), and the tree disappears on both clients once empty. 6
  consecutive full runs, 0 failures each time.
- New headless test `tests/resource_decision_maker_test.gd`: confirms a late
  joiner defers to the already-established decision-maker regardless of its
  own numerically-lower id, and that actually closing the current
  decision-maker's connection (not just calling the reelection function with
  a made-up id) causes every remaining client to agree on the same
  replacement. 6 consecutive full runs, 0 failures each time.
- `tests/resource_collect_test.gd` updated for BB-041's `ResourceArbiter`
  wiring (each tree now has one, mirroring game.gd).
- `tests/smoke_test.gd`, `tests/player_sync_test.gd` and
  `tests/multiplayer_relay_test.gd` re-run unchanged: all pass, confirming
  solo play and BB-032/BB-033 behavior are unaffected.
- `godot --headless --export-release "Web"` re-run after these changes:
  export succeeds, within the existing size budget.

**Known, disclosed limitation (not a defect):** a freshly-elected
decision-maker (after the previous one disconnects) could still be behind
on a specific resource it has no interaction history with, since BB-041
only elects once per session rather than also snapshotting every
`Collectable`'s current quantity the way BB-034 snapshots terrain. Judged
acceptable for V0.1 — closing it fully would mean a second, resource-wide
state-snapshot mechanism mirroring BB-034's, a bigger addition than this
story's scope. See BACKLOG.md's Phase 6 for the longer-term fix (an
authoritative server removes the need for client-side election entirely).

## Release

- Date: 2026-12-05
- Version or release reference: commit `c1c9626` (BB-034, BB-035, BB-041: Shared terrain, shared resource collection, sticky decision-maker) on `main`
