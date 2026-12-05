# BB-033: Implement player synchronization

## Original Request

<!-- Epic: V0.1 — First playable adventure, reprioritized co-op multiplayer (see docs/BACKLOG.md). Reprioritized 2026-12-04: co-op multiplayer pulled forward to right after BB-016; BB-032 through BB-036 have no gameplay prerequisites beyond what's already built. -->

```md
### BB-033 — Implement player synchronization

**Context**
Once two players share a session, each needs to see the other move in real time. Basic interactions were originally scoped into this story too, but are already covered by their own stories below (BB-034: terrain, BB-035: resource collection) — kept out of BB-033 to land the simplest useful slice first.

**Requirements**
- Synchronize player position and movement in real time across clients. Other players must appear and move on screen.
- Interactions (building, collecting) are out of scope here — see BB-034 and BB-035.
- Depends on BB-032.
```

## Implementation Plan

Builds directly on BB-032's relay: every connected client already shares one
`MultiplayerAPI` session against the `bb-relay` VM, so this story is "only"
the client-side game logic — spawning an avatar per connected peer and
replicating its movement — with no changes to the relay itself.

Planned approach:
- Replace the single static `Player` node in `scenes/main/game.tscn` with an
  empty `Players` container. Every client spawns one player avatar per known
  peer id (itself included) under `Players`, named by that peer's id string,
  so the same relative node path refers to "peer X's avatar" identically on
  every client — required for Godot's node-path-addressed replication to
  resolve the right node on each machine.
- Each spawned avatar gets `multiplayer_authority` set to its peer id. The
  authority's own client runs its usual input/movement/animation; every other
  client just displays it.
- A `MultiplayerSynchronizer` on the player scene replicates `global_position`,
  `velocity` and `facing` from the authority outward — built-in engine
  behavior, no custom RPCs.
- `ConstructionController` and `ResourceHUD` no longer get their `player`
  wired up in the editor (the local player doesn't exist until runtime); the
  main scene script assigns it once the local avatar is spawned.

## Technical Decisions

- **Spawning is local and signal-driven, not a networked `MultiplayerSpawner`.**
  The relay (`scenes/server/relay_server.gd`) is a headless, scene-less peer
  (see BB-032) — it never runs `game.tscn`, so there is no "server" node tree
  for a `MultiplayerSpawner` to hold spawn authority over. Instead, every
  client independently reacts to the same peer id events
  (`MultiplayerRelay.player_joined`/`player_left`, plus a one-time backfill
  over `multiplayer.get_peers()` for peers already present when it joins) and
  spawns/removes the matching avatar itself. All clients see the same peer
  ids in the same order from the relay, so this stays consistent without any
  spawn message needing to cross the network.
- **Self-spawn waits for a confirmed peer id.** `multiplayer.get_unique_id()`
  is only meaningful once the relay handshake completes; spawning immediately
  at scene load (before `MultiplayerRelay.connected` fires) would spawn the
  local avatar under a stale placeholder id. `game.gd` spawns the local
  avatar immediately only when there is no real relay connection (solo play,
  and every existing headless test), and otherwise waits for
  `MultiplayerRelay.connected` (or spawns locally anyway on
  `connection_failed`, so the game stays playable if the relay is
  unreachable).
  Detecting "no real connection" took a false start: `multiplayer.multiplayer_peer`
  is never actually `null` — with nothing assigned, Godot substitutes a stub
  `OfflineMultiplayerPeer` that even reports itself as "connected" — so the
  real check (`game.gd`'s `_is_offline()`) compares `get_class()` against
  `"OfflineMultiplayerPeer"` instead. Caught by `tests/smoke_test.gd` hanging
  (spawn never happened, so `ConstructionController._process()` ran against
  a null player every frame) before this was corrected.
- **Camera activation uses `make_current()`, not a `current` property.**
  Tried the documented-sounding `camera.current = is_multiplayer_authority()`
  first; Godot 4.7.2 doesn't expose a `current` property or a
  `clear_current()` method on `Camera2D` at all (confirmed by listing its
  actual property/method list) — only `make_current()`/`is_current()`.
  Since there is no way to explicitly release current-ness, and
  `make_current()` always overrides whichever camera got it first, only the
  authority ever calls it; remote avatars' cameras are simply never claimed.
- **No movement interpolation or prediction.** Remote avatars snap directly
  to each replicated position. Acceptable for this foundational slice given
  the relay's low player count and local-network-scale latency target;
  revisit if real-world play feels jittery.
- **`ResourceHUD.player` and `ConstructionController.player` move from an
  editor-wired `@export` to a runtime assignment.** `ResourceHUD` previously
  wired its player-dependent signals inside `_ready()`, which now runs before
  the local player exists (children ready before their parent `Game`, which
  does the spawning). Added `ResourceHUD.set_player()` for `game.gd` to call
  once the local avatar is known; `ConstructionController.player` only matters
  starting next frame (`_process`), so a plain runtime assignment is enough
  there.
- **Reused `player.tscn` for remote avatars rather than a separate scene.**
  `player.gd`'s existing `_physics_process` branches on
  `is_multiplayer_authority()`: the authority reads input and moves as
  before; everyone else only re-runs the animation/facing logic from
  replicated state. Camera2D is made `current` only for the authority, so
  remote avatars never steal the view.

## Validation

- New headless test `tests/player_sync_test.gd`: runs three independent
  peers in one process — a relay server plus two clients — each bound to
  its own `SceneMultiplayer` via `SceneTree.set_multiplayer()`. Unlike
  `tests/multiplayer_relay_test.gd` (a bare `WebSocketMultiplayerPeer` with
  no owning `SceneMultiplayer`, enough to prove peers can connect), the
  server side here runs a real `SceneMultiplayer` of its own, mirroring
  `scenes/server/relay_server.gd` — replication only flows through an
  actual server-relayed session. Spawns a player avatar for each peer id
  under both clients, moves the authority copy of each, and confirms the
  non-authority copy's `global_position` converges to match over real
  WebSocket traffic on localhost. Run 4 times in a row with 0 failures each
  time. The relay's own console reliably logs a benign "Node not found"
  error during this (its path-replication cache tries to resolve the
  moving player's path against the relay's own, scene-less tree while
  relaying the packet to the other client) — harmless and specific to this
  project's scene-less relay (BB-032), not a correctness issue; the
  position still arrives and converges every run.
- `tests/smoke_test.gd` updated for the new `Players` container (reads
  `game.local_player` instead of `game.get_node("Player")`) and re-run in
  full: 169 checks, 0 failures, exit 0.
- `tests/multiplayer_relay_test.gd` re-run unchanged: 6 checks, 0 failures,
  confirming BB-032's relay-level behavior still holds.
- `godot --headless --export-release "Web"` re-run after these changes:
  export succeeds, gzipped size ~9.8 MB (unchanged from BB-016/BB-032),
  still well under the 25 MB budget.

## Release

- Date: 2026-12-05
- Version or release reference: commit `263e202` (BB-033: Multiplayer player synchronization) on `main`
