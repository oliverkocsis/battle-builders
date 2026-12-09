# Development

## Technology Stack

| Component | Technology |
|---|---|
| Game engine | Godot **4.7.2** — pinned; do not upgrade mid-project |
| Programming | GDScript |
| Renderer | Compatibility (required for WebGL 2 in tablet browsers) |
| Map implementation | `TileMapLayer` and `TileSet` |
| Character movement | `CharacterBody2D` |
| Hit/interaction detection | `Area2D` and collision shapes |
| User interface | Control nodes and containers |
| Touch interface | Godot `TouchScreenButton` and an on-screen virtual joystick |
| Data definitions | Custom Godot `Resource` files under `data/` |
| Local save format | Versioned JSON in `user://` |
| Initial build target | Godot Web (HTML5) export, single Web preset — see [Battle Builders is web-only for now] |
| Hosting | GitHub Pages |
| Deployment | GitHub Actions workflow (`.github/workflows/deploy.yml`) exporting the web build and publishing it on push to `main` |
| Version control | Git, public GitHub repository |

Use one Godot version throughout development; do not upgrade automatically when a new release appears.

## Architecture

- **Reusable scenes.** Each major game object (player, slime, tree, treasure chest, each buildable block's logic) is its own Godot scene, so it can be opened, inspected and modified visually.
- **Data-driven values.** Gameplay statistics live in `@export` variables or `.tres` Resource files under `data/`, not hardcoded in scripts, so the designers can change them in the Inspector.
- **Named input actions.** All controls go through Godot's `InputMap`; touch buttons and keyboard keys press the same named actions, so gameplay code never checks which input device is active.
- **Separation of responsibilities.** The player controller does not manage construction costs, saves, or progression directly; systems communicate through direct calls and Godot signals.
- **No server-side game logic (yet).** The relay (BB-032) is scene-less — it routes RPCs between clients but runs none of the game's own logic. Shared state that every client can keep converged on its own (terrain) is just broadcast to everyone. Where exactly one decision has to be made (which player's collect request wins a race), clients elect one of themselves to decide, rather than trusting whoever asks first — see Terrain sync and Resource decision-maker election in Components above. The [multiplayer infrastructure backlog](backlog/0500-multiplayer-infrastructure.md) would move this logic onto the relay itself.
- **A fresh connection's own peer list can briefly lag behind reality over a real network.** Every automated test connects over local loopback, where this settles in well under a frame; two genuinely separate real clients over the real internet were confirmed to sometimes still be learning about each other a moment after `MultiplayerRelay.connected` fires. Anything that runs exactly once right at join time — a late joiner's first terrain-snapshot request, electing the resource decision-maker — must either tolerate and retry past a too-early answer (terrain snapshots) or wait a short grace period before the one attempt that can't be undone (the decision-maker election, which never re-elects once it has an answer) — see `game.gd`'s `_spawn_self_and_known_peers()`/`_retry_terrain_catch_up()`. Confirmed live against `battlebuilders.nl` with two real clients, not just the local multi-peer-in-one-process tests, which never reproduced it.
- **Tiles over scenes for simple construction.** Walls and floors are tiles on a `ConstructionLayer`, not individual scene instances, so the world can hold thousands of built tiles without becoming slow. Interactive objects (chests, future machines) get their own scenes.
- Avoid premature abstraction, generic frameworks and unused systems — build only what the current change request needs.

## Components

| System | Responsibility | Key files |
|---|---|---|
| Player controller | Input, movement, facing direction | `scenes/player/player.tscn` |
| Resource definitions | What a material is (id, display name, icon, stack limit) | `data/resource_*.tres` |
| Collectables | Trees, rocks — anything the player can gather from | `scenes/world/collectable.gd` |
| Inventory | Stacking storage, add/remove, overflow handling | part of the player scene |
| Resource HUD | Displays inventory via the `inventory_changed` signal | `scenes/ui/resource_hud.tscn` |
| Construction definitions | What can be built (id, display name, icon, cost, tile) | `data/building_*.tres` |
| Construction layer | Tile-based placement/removal, collision via tileset | `ConstructionLayer` in the map scene, `data/construction_tileset.tres` |
| Construction controller | Validates and applies placement/removal rules | `ConstructionController` node in `scenes/main/game.tscn` |
| Building panel / key help | On-screen block list and the keyboard key-help card | `scenes/ui/` |
| Touch controls | On-screen joystick and action buttons (Pak/Bouw/Zet) | `scenes/ui/touch_controls.tscn` |
| Multiplayer relay client | Connects the Web build to the shared session, exposes connect/disconnect/peer signals | `systems/network/multiplayer_relay.gd` (autoload) |
| Multiplayer relay server | Headless server peer run on the `bb-relay` VM | `scenes/server/relay_server.gd` |
| Player avatar spawning | Spawns one player avatar per connected peer (self included), keyed by peer id | `Players` container + spawn logic in `scenes/main/game.gd` |
| Player movement sync | Replicates each avatar's position/facing from its authority to every other peer | `MultiplayerSynchronizer` on `scenes/player/player.tscn` |
| Terrain sync | Broadcasts wall/floor placement and removal to every connected peer; catches up a late-joining peer | `TerrainSync` node under `ConstructionController`, `systems/network/terrain_sync.gd` |
| Resource collect arbitration | Grants/denies a collect request so two players can't both collect the same tree/rock | `Collectable`'s request/confirm/deny RPCs, `scenes/world/collectable.gd` |
| Resource decision-maker election | Elects one connected peer, once per session, to arbitrate collect requests; re-elects if it disconnects | `ResourceArbiter` node in `scenes/main/game.tscn`, `systems/network/resource_arbiter.gd` |

Systems not yet implemented (resource gathering beyond collectables' current state, combat, enemy AI, boss system, economy, save system, crafting, progression, machines, vehicles, audio) are introduced only when their backlog item is in progress — see [backlog](backlog/). Multiplayer session management (BB-032), player movement synchronization (BB-033), shared terrain (BB-034), shared resource collection (BB-035) and its sticky decision-maker refinement (BB-041) are implemented; session permissions and shared combat (BB-036 onward) are not yet.

## Data Models

Custom Godot `Resource` definitions under `data/` make content visually editable in the Inspector. Identifiers (`id`) are stable and independent of display names — e.g. `wood` stays `wood` regardless of the Dutch on-screen label.

| Resource type | Key properties |
|---|---|
| Resource (material) definition | `id`, `display_name`, `icon`, `stack_limit` |
| Building definition | `id`, `display_name`, `icon`, `cost_material`, `cost_amount`, `tile_atlas_coords` |

Planned, not yet implemented: `EnemyDefinition`, `BossDefinition`, `RecipeDefinition`, `RegionDefinition`, `VehicleDefinition`, `MachineDefinition` — introduced with their respective backlog items.

## Integrations

**Multiplayer relay (BB-032).** The Web build connects to a small always-on relay VM (`bb-relay`, Google Cloud project `battle-builders-3669`, `us-central1-a`, always-free `e2-micro`) that acts as the server peer in Godot's high-level multiplayer model. Players' browsers can't accept incoming connections, so this relay — not any player's own device — is the "host". `systems/network/multiplayer_relay.gd` (an autoload) is the client side; `scenes/server/relay_server.gd` is the headless server entry point, deployed via `deploy/deploy_relay.sh` and run under systemd (`deploy/bb-relay.service`). Both are excluded from the Web export (`export_presets.cfg`'s `exclude_filter`) since they're not part of what players run. The relay server itself speaks plain, unencrypted WebSocket on `localhost:9000`; since the game is served over `https://`, browsers refuse a direct `ws://` connection to it as mixed content, so an nginx reverse proxy on the VM (`deploy/relay-nginx.conf`, installed by `deploy/enable_relay_nginx.sh`) terminates TLS at `wss://relay.battlebuilders.nl` (cert from Let's Encrypt via certbot, auto-renewing) and forwards to the relay over plain WebSocket locally. No other accounts, analytics or external services are used. `JavaScriptBridge` is used only locally, to flush the web save to browser storage.

## Development Standards

- Named `InputMap` actions, never hardcoded keys.
- Gameplay values exposed through the Inspector so the designer can change them.
- Each major game object is a reusable scene.
- Gameplay logic stays independent of artwork.
- One task at a time; the game stays playable after each one.
- Descriptive English identifiers in code; Dutch for in-game player-facing text.
- Use type annotations where they improve clarity; keep functions focused on one responsibility.

## Testing and Validation

A headless smoke test (`tests/smoke_test.gd`) checks that the player moves, that solid tiles and trees block movement, that the camera follows, that the input actions exist, that the inventory stacks and pays out materials correctly, that collecting only happens when Interact is pressed, and that building follows every rule — range, cost, protected spawn, no walls on trees or players, walls block movement, taking down refunds, and a player walled in can always get out.

```sh
godot --headless --path . --script tests/smoke_test.gd
```

It prints one line per check and exits non-zero if any fail. The deployment workflow runs it on every push.

A second headless test (`tests/multiplayer_relay_test.gd`) checks the relay mechanics (server start, two clients connecting, server seeing both joins) entirely in-process on localhost, without touching the real cloud relay:

```sh
godot --headless --path . --script tests/multiplayer_relay_test.gd
```

A third headless test (`tests/player_sync_test.gd`) checks player movement synchronization (BB-033): it runs a relay server plus two independent clients in one process (each bound to its own `SceneMultiplayer` via `SceneTree.set_multiplayer()`, mirroring `relay_server.gd`'s real server-relayed session rather than the bare transport-only peer in the relay test above), spawns an avatar for each peer under both clients, and confirms a moved avatar's position converges on the non-authority copy over real WebSocket traffic:

```sh
godot --headless --path . --script tests/player_sync_test.gd
```

A fourth headless test (`tests/terrain_sync_test.gd`) checks shared terrain (BB-034) the same way: two clients build and dismantle a wall and confirm it converges on the other, then a third client joins only after the wall already exists and confirms it catches up through a terrain snapshot instead of starting blank.

```sh
godot --headless --path . --script tests/terrain_sync_test.gd
```

A fifth headless test (`tests/resource_collect_test.gd`) checks shared resource collection (BB-035): two clients request to collect from "the same" tree (same node name/path on both) in the same frame, and confirms exactly one is granted the material, the other is told it's gone, and the tree disappears on both once empty.

```sh
godot --headless --path . --script tests/resource_collect_test.gd
```

A sixth headless test (`tests/resource_decision_maker_test.gd`) checks the sticky decision-maker election (BB-041): a client joining late defers to whoever was already established as the decision-maker, even when its own (effectively random) peer id would otherwise look lower, and every remaining client agrees on the same replacement once the current decision-maker actually disconnects.

```sh
godot --headless --path . --script tests/resource_decision_maker_test.gd
```

Manual playtesting on a real tablet remains essential for feel, performance and touch-control usability — the web export is slower than a native build.

## Security

- Public repository: never commit secrets, credentials, personal data or generated caches.
- The only networking is the multiplayer relay connection (see Integrations above); it carries no player accounts, analytics, advertising or tracking — just session/position/game-state traffic between connected players.
- Every imported asset must carry a license permitting public redistribution, recorded in [ASSET-REGISTER.md](ASSET-REGISTER.md) before the import, with required attributions in the game's credits.
- Save files contain data only, never executable script.

## Configuration

Gameplay balancing values are `@export` variables on the relevant scenes/nodes (player stats, construction costs, boss stats) or fields on their `.tres` Resource files under `data/` — see [PRODUCT.md](PRODUCT.md) for the current values. There are no environment variables or secrets to configure. The one piece of infrastructure config is the relay's URL (`RELAY_URL` constant in `systems/network/multiplayer_relay.gd`), which is public information (any player's client already knows it) rather than a secret.

## Deployment and Release

- **Export:** Godot Web (HTML5), the single `Web` preset in `export_presets.cfg`, **non-threaded** (`thread_support` off) — GitHub Pages cannot serve the `Cross-Origin-Opener-Policy` / `Cross-Origin-Embedder-Policy` headers a threaded build requires. Compatibility renderer (set in project settings). **Leave VRAM texture compression off** — enabling it makes the export fail unless every texture is reimported for ETC2/ASTC.
- **Build:**
  ```sh
  mkdir -p build/web
  godot --headless --path . --export-release "Web" build/web/index.html
  ```
  Serve locally over HTTP (the WebAssembly build cannot run from a `file://` path):
  ```sh
  cd build/web && python3 -m http.server 8000
  ```
- **Automated deployment:** GitHub Actions (`.github/workflows/deploy.yml`) exports and publishes to GitHub Pages on every push to `main`. Do not commit build output to the source branch.
- **Size budget:** the raw export is about 38 MB (mostly the Godot `.wasm`); GitHub Pages serves it gzipped, so the real download is roughly 10 MB, within the 25 MB budget in [PRODUCT.md](PRODUCT.md).
- **Release identification:** this project has not yet made a formal versioned release. Until it does, the published GitHub Pages site tracks the tip of `main`, traceable to the corresponding commit. When a version is released, record its Git tag or commit and the date in the change request's Release section (see [change request records](#change-request-records)) and in this section.
- **2026-12-09 documentation release:** [Project structure migration](changelog/20261209_align-the-project-structure-with-the-product-development-template.md), deployed from commit `397d5fa` in [GitHub Pages run 48378825911](https://github.com/oliverkocsis/battle-builders/actions/runs/48378825911).
- **Rollback:** revert the merge commit on `main` and let the deployment workflow republish; GitHub Pages serves whatever `main` last exported.

### Change request records

The [backlog](backlog/) groups related requests in files named `NNNN-title.md`. Lower four-digit prefixes have higher priority. Use multiples of 100 for new groups and an unused number near the middle of the gap for insertions. Renumber only when no integer is available between adjacent groups. Within a file, use one level-two heading per request, highest priority first, with **Context** and **Requirements**.

Create one [active record](changelog/unreleased/) per request using the [change request template](../AGENTS.md#change-request-template). Use the original request title in lowercase with hyphens as the filename. After a confirmed release, finalize the record in [the changelog](changelog/) as `YYYYMMDD_title-of-the-change-request.md`, using the actual release date. On a filename collision, append the next available numeric suffix before `.md`. Use `YYYY-MM-DD` for dates inside records.

Keep a request in the backlog until its release is confirmed. Delete its backlog file once all items in the file have been released. Review released records in reverse chronological order.

## Operations

The game client is a static web build with no accounts or server-side player state — all player state (inventory, coins, progression) lives in the browser's own storage. The one backend piece is the multiplayer relay (BB-032): a small `e2-micro` Compute Engine VM (`bb-relay` in GCP project `battle-builders-3669`, `us-central1-a`) running the server peer under systemd (`bb-relay.service`, `Restart=always`).

- **Redeploy the relay** (after changing `scenes/server/relay_server.gd` or anything else it needs): `deploy/deploy_relay.sh`. Requires `gcloud` authenticated as an account with access to `battle-builders-3669`.
- **Check relay status/logs:** `gcloud compute ssh bb-relay --project=battle-builders-3669 --zone=us-central1-a --tunnel-through-iap --command="sudo systemctl status bb-relay; sudo journalctl -u bb-relay -n 50 --no-pager"`.
- **TLS reverse proxy:** nginx + certbot in front of the relay (see the Integrations section above). Set up once via `deploy/enable_relay_nginx.sh`; re-run it (or just `sudo certbot renew` on the VM) only if the VM is recreated — certbot's own systemd timer otherwise renews the certificate automatically. Requires the `allow-relay-https` firewall rule (`tcp:80,443`, target tag `bb-relay`) and the `relay.battlebuilders.nl` DNS A record (at GoDaddy, pointed at the static IP below) to already exist.
- **Static IP:** reserved as `bb-relay-ip` so the address `relay.battlebuilders.nl` resolves to stays valid across VM restarts; it would need updating (the DNS record, and reissuing the TLS cert) only if the VM itself were recreated.
- No player data passes through or is stored by the relay beyond live session state (connected peer IDs); it does not persist anything to disk.
