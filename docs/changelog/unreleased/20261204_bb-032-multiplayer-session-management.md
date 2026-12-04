# BB-032: Multiplayer session management

## Original Request

<!-- Epic: V0.1 — First playable adventure, reprioritized co-op multiplayer (see docs/BACKLOG.md). -->

```md
### BB-032 — Implement session management

**Context**
Playing together starts with players being able to join a shared game; every other multiplayer story builds on this. The game is Web-export only, and browsers cannot accept incoming connections, so "host a session on a local network" isn't possible as originally scoped — the design was changed before implementation to a small always-on relay instead. Done: all players now connect to a single shared session on a small Compute Engine VM (`bb-relay`, project `battle-builders-3669`) acting as the server peer in Godot's high-level multiplayer model, over `WebSocketMultiplayerPeer`.

**Requirements**
- ~~Host a private game session and have other players join it on a local network.~~ Replaced by: join the shared relay session automatically when the game starts (Web build only; see `systems/network/multiplayer_relay.gd`).
- Room/session codes for multiple concurrent games are out of scope for this story — every connected client currently shares one session.
```

## Implementation Plan

Originally scoped (per the Phase 5 concept) as one player hosting on a local network, with others joining it. Godot's simplest transport, `ENetMultiplayerPeer`, needs UDP, which browsers don't expose, and browsers can't accept incoming WebSocket connections either — so no player's own Web-exported client can act as the host. Replaced with: a small always-on relay (one Compute Engine VM) acts as the server peer that every client connects to as a `WebSocketMultiplayerPeer` client, over the public internet rather than a local network. This stays inside Godot's standard high-level multiplayer model (same RPCs, same `peer_connected`/`peer_disconnected` signals) that BB-033 onward will build on — there is no separate custom relay protocol.

Provisioned a new, dedicated GCP project (`battle-builders-3669`, billing confirmed, account `oliver.kocsis@gmail.com`) rather than reusing an unrelated existing project, to keep this isolated and easy to tear down. Created one `e2-micro` VM (`bb-relay`, `us-central1-a`, within the Compute Engine always-free tier — no EU region qualifies for that tier), a firewall rule opening `tcp:9000`, and a reserved static external IP so the address embedded in the client never changes across VM restarts.

## Technical Decisions

- **The relay runs the actual Godot engine headless, not a separate custom protocol server.** `scenes/server/relay_server.gd` is a `SceneTree`-extending script (same pattern as `tests/smoke_test.gd`) that calls `WebSocketMultiplayerPeer.create_server()` and sets it as the tree's default `MultiplayerAPI` peer. This means the relay *is* peer 1 in Godot's normal multiplayer model, not a dumb byte-forwarder — BB-033 (player sync) and later stories can use ordinary RPCs/`MultiplayerSynchronizer` against it with no new protocol work.
- **No new language or framework.** The relay is GDScript run by the same pinned Godot 4.7.2 binary as everything else, not a Node.js/Python service — consistent with the project's one-engine, one-language stack.
- **Client auto-connects only in the real Web build, or with an explicit `--connect-relay` flag.** `systems/network/multiplayer_relay.gd` (new autoload `MultiplayerRelay`) guards its auto-connect behind `OS.has_feature("web")`. Both `tests/smoke_test.gd` and `tests/multiplayer_relay_test.gd` instantiate/run the game scene or an in-process server+clients setup; without this guard, every offline test run would also try to reach the live internet relay.
- **Deployment is scripted, not manual.** `deploy/deploy_relay.sh` packages git-tracked-and-untracked-but-not-ignored files, copies them to the VM over an IAP SSH tunnel, installs Godot 4.7.2 headless on first run, and installs/restarts a systemd unit (`deploy/bb-relay.service`, `Restart=always`). Both `deploy/*` and `scenes/server/*` are added to `export_presets.cfg`'s `exclude_filter` so none of this ships inside the player-facing Web build.
- **No room/session codes yet.** Every client that connects lands in the same single session. Splitting into multiple concurrent sessions is deferred — not needed for proving the relay works, and adds its own design questions (matchmaking, codes) better scoped separately.

## Validation

- New headless test `tests/multiplayer_relay_test.gd`: starts an in-process server and two clients on localhost (no real network), confirms both connect and the server sees both joins. All 3 checks pass.
- Existing `tests/smoke_test.gd` re-run in full (169 checks) to confirm the new autoload and its `OS.has_feature("web")` guard don't affect offline solo gameplay. 0 failures.
- Verified the real relay end-to-end: deployed to the `bb-relay` VM via `deploy/deploy_relay.sh`, confirmed `systemctl status` shows it running cleanly, then connected to it from this machine over the public internet (not localhost) and confirmed both the client and the server's `journalctl` log show the peer joining and leaving.
- Re-ran `godot --headless --export-release "Web"` after excluding `deploy/*` and `scenes/server/*` from the export filter: build still succeeds, gzipped size ~9.8 MB, unchanged from BB-016 and still well under the 25 MB budget.

## Release

- Date: 2026-12-04
- Version or release reference: commit `b8eb293` (BB-032: Multiplayer session management) on `main`
