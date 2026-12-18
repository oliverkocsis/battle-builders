# Development

## Technology Stack

| Component | Technology |
|---|---|
| Game engine | Godot **4.7.2** — pinned; do not upgrade mid-project |
| Programming | GDScript |
| Renderer | Compatibility (required for WebGL 2 in tablet browsers) |
| Map implementation | `TileMapLayer` and `TileSet` |
| Character movement | `CharacterBody2D` |
| Hit/interaction detection | `Area2D`, collision shapes, facing and line-of-sight queries |
| User interface | Control nodes and containers |
| Touch interface | Godot `TouchScreenButton` and an on-screen virtual joystick |
| Data definitions | Custom Godot `Resource` files under `data/` |
| Web backpack format | Versioned JSON in browser `localStorage`, keyed by stable world invite |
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
- **The relay owns shared worlds.** The server starts a headless map for each occupied world. It admits players, validates world actions, simulates shared slime encounters and player health, and routes updates to the selected world. Shared world edits and private coin/gear transactions are saved before acknowledgement.
- **The client drives movement and inventory.** Movement is forwarded by the relay. The browser validates material costs and inventory space, then updates its backpack when the server confirms the world change. The server validates world geometry, range, and availability using reported player positions. A modified client can bypass its own inventory checks. The private browser ticket recovers the last committed material action receipt and identifies the world’s private coin and hammer record. The preview and submission refer to the same target; the relay rejects a stale target without selecting a replacement.
- **Tiles over scenes for simple construction.** Walls and floors are tiles on a `ConstructionLayer`, not individual scene instances, so the world can hold thousands of built tiles without becoming slow. Interactive objects (chests, future machines) get their own scenes.
- Avoid premature abstraction, generic frameworks and unused systems — build only what the current change request needs.

## Components

| System | Responsibility | Key files |
|---|---|---|
| Player controller | Input, movement, facing direction | `scenes/player/player.tscn` |
| Resource definitions | What a material is (id, display name, icon, stack limit) | `data/resource_*.tres` |
| Collectables | Trees, rocks — anything the player can gather from | `scenes/world/collectable.gd` |
| Inventory | Stacking storage, add/remove, overflow handling | part of the player scene |
| Backpack recovery | Web material balances and interrupted-action recovery per world and browser profile | `systems/network/backpack_save.gd` |
| Player appearance | Browser-profile preferences, shared validation and shirt palette | `systems/network/player_appearance.gd` |
| Resource HUD | Materials, hearts, coins, equipped hammer and contextual action feedback | `scenes/ui/resource_hud.tscn` |
| Contextual action | Directional selection with reach and line-of-sight checks | `scenes/adventure/action_target.gd` |
| Slime encounters | Per-world targeting, editable slime phases, jump and obstacle-aware grid routing | `scenes/server/slime_encounters.gd`, `scenes/adventure/slime.tscn` |
| Slime visuals | Puddle Lurker sprite poses and defeat puff driven by the existing encounter state on the client | `scenes/adventure/slime.tscn`, `assets/characters/puddle_lurker.png` |
| Hammer Trail progression | Personal pickups, durable balance and gear, and private doorway shops | `scenes/server/trail_progress.gd`, `scenes/adventure/trail_shop.tscn`, `scenes/ui/hammer_shop.tscn` |
| Construction definitions | What can be built (id, display name, icon, cost, tile) | `data/building_*.tres` |
| Construction layer | Tile-based placement/removal, collision via tileset | `ConstructionLayer` in the map scene, `data/construction_tileset.tres` |
| Construction controller | Validates and applies placement/removal rules | `ConstructionController` node in `scenes/main/game.tscn` |
| Building panel / key help | On-screen block list and the keyboard key-help card | `scenes/ui/` |
| Touch controls | On-screen joystick and action buttons (Actie/Bouw/Zet) | `scenes/ui/touch_controls.tscn` |
| Multiplayer lobby | Create, join by code or link, continue, and reconnect | `scenes/main/lobby.gd` |
| Main menu and session HUD | Editable menu and theme, formatted code and clipboard feedback, and return to menu | `scenes/main/lobby.tscn`, `scenes/main/lobby_theme.tres`, `scenes/main/lobby.gd` |
| Multiplayer protocol | Room admission, snapshots, roster, movement, and shared actions | `systems/network/multiplayer_relay.gd` |
| Multiplayer server | Validates shared actions, routes updates within a room, and saves each shared world | `scenes/server/relay_server.gd`, `scenes/server/game_sessions.gd`, `scenes/server/game_world.gd` |
| Player avatar spawning | Spawns and updates room members by peer ID | `scenes/main/game.gd` |
| Avatar appearance | Outlined nickname and shirt-only palette replacement across animation frames | `scenes/player/player.tscn`, `scenes/player/shirt_palette.gdshader` |

Planned systems include session permissions, the boss, broader personal saves, crafting, machines, vehicles, and wider sound coverage. See the [backlog](backlog/).

## Data Models

Custom Godot `Resource` definitions under `data/` make content visually editable in the Inspector. Identifiers (`id`) are stable and independent of display names — e.g. `wood` stays `wood` regardless of the Dutch on-screen label.

| Resource type | Key properties |
|---|---|
| Resource (material) definition | `id`, `display_name`, `icon`, `stack_limit` |
| Building definition | `id`, `display_name`, `icon`, `cost_material`, `cost_amount`, `tile_atlas_coords` |
| Hammer definition | `id`, `display_name`, `price`, `damage`, `head_color` |

Planned, not yet implemented: `EnemyDefinition`, `BossDefinition`, `RecipeDefinition`, `RegionDefinition`, `VehicleDefinition`, `MachineDefinition` — introduced with their respective backlog items.

## Integrations

**Multiplayer relay.** The Web build connects to `wss://relay.battlebuilders.nl`. nginx terminates TLS and forwards to `127.0.0.1:9000` on the always-on `bb-relay` VM in GCP project `battle-builders-3669`, zone `us-central1-a`. `deploy/deploy_relay.sh` imports the runtime assets and installs the systemd service. The Web export includes the shared RPC script and excludes the headless server scripts.

**Trap Your Friend.** The relay owns challenge expiry, arena state, wall placement, hammer checks, trap detection, and return positions. Arena input travels separately from adventure movement. Duelists retain their world slots but leave the adventure roster, building occupancy, and slime targeting until they return. The admission snapshot and live updates keep decorative gates visible to observers and late joiners. Arena state is transient; the winning placement only commits after the private five-coin balance update is saved.

**World storage.** The service writes versioned Godot binary Variant files to `/var/lib/bb-relay/worlds`. A temporary file replaces the current save after each accepted change. Files contain constructions, resource quantities, invite identity, expiry, a bounded set of recent material action receipts, and private coin pickups, balance, ownership and equipped gear per browser ticket. Material balances remain browser-local. Older saves without a progress record start with zero coins and the wooden hammer. Encounter state, current health and shop presence are temporary, not saved. Empty worlds expire after 30 days. The browser uses local storage for its most recent invite.

**Private shops.** The relay keeps shoppers in the room but excludes their avatars from the shared roster, movement, collision checks and slime targeting. Entering and leaving shops (and respawning at the village) advance a movement generation so older movement packets do not undo the transition.

**Player appearance.** The browser stores a generated suggestion, chosen nickname and stable shirt ID together in `battle-builders-appearance-v1`, independent of the last invite and world-specific backpack. The relay validates the nickname and color at admission and keeps the resolved appearance and room slot in transient membership, not in world saves. Resolved appearance travels only in reliable roster snapshots and avatar joins (including shop exit); movement packets are unchanged. Godot's menu exposes an equivalent set of browser accessibility controls without extra Tab stops.

**Backpack storage.** The Web client records at most one pending material action alongside each world's saved balance. After confirmation it writes the new balance and clears the pending action together. If the page closes before confirmation, the next join can settle the action using the relay's retained receipt. Web Locks serialize same-world access across tabs where supported. The local balance is unsigned and unencrypted; it is a progress save for trusted play, not a server-enforced balance or an anti-cheat control.

## Development Standards

- Named `InputMap` actions, never hardcoded keys.
- Gameplay values exposed through the Inspector so the designer can change them.
- Each major game object is a reusable scene.
- Gameplay logic stays independent of artwork.
- One task at a time; the game stays playable after each one.
- Descriptive English identifiers in code; Dutch for in-game player-facing text.
- Use type annotations where they improve clarity; keep functions focused on one responsibility.

## Testing and Validation

A headless smoke test (`tests/smoke_test.gd`) checks that the player moves, that solid tiles and trees block movement, that the camera follows, that the input actions exist, that the inventory stacks and pays out materials correctly, that collecting only happens when Actie is pressed, and that building follows every rule — range, cost, protected spawn, no walls on trees or players, walls block movement, taking down refunds, and a player walled in can always get out.

```sh
godot --headless --path . --script tests/smoke_test.gd
```

It prints one line per check and exits non-zero if any fail. The deployment workflow runs it on every push.

A second headless test (`tests/multiplayer_relay_test.gd`) checks the relay mechanics (server start, two clients connecting, server seeing both joins) entirely in-process on localhost, without touching the real cloud relay:

```sh
godot --headless --path . --script tests/multiplayer_relay_test.gd
```

The account-free multiplayer integration test starts the same relay entry point used in production and connects separate WebSocket clients on localhost. It covers separate rooms, codes and invites, capacity, movement routing, late joins, concurrent collection, creator departure, reconnect receipts, persistence through a relay restart, expiration, failed-code throttling, and Hammer Trail encounters, wall routing, shared hits, private rewards, shopping, and coin/gear recovery.

Its duel checks cover consent, expiry, observer and late-join isolation, daze and recovery, trap geometry, saved rewards without replay, blocked return positions, draws, and disconnect cleanup.

```sh
godot --headless --path . --script tests/account_free_games_test.gd
```

For local browser testing, start the relay and serve the exported game on `http://127.0.0.1:8000`. Web exports served from localhost use `ws://127.0.0.1:9000` when opened at that address.

```sh
godot --headless --path . --script scenes/server/relay_server.gd -- --world-directory=/tmp/battle-builders-local-worlds
```

Manual playtesting on a real tablet remains essential for feel, performance and touch-control usability — the web export is slower than a native build.

## Security

- Public repository: never commit secrets, credentials, personal data or generated caches.
- The only networking is the multiplayer relay connection (see Integrations above); it carries no player accounts, analytics, advertising or tracking — just session/position/game-state traffic between connected players.
- Every imported asset must carry a license permitting public redistribution, recorded in [ASSET-REGISTER.md](ASSET-REGISTER.md) before the import, with required attributions in the game's credits.
- Save files contain data only, never executable script.

## Configuration

Gameplay values live on the relevant scenes or in `.tres` files under `data/`. Native clients can override the public relay URL with `-- --relay-url=ws://127.0.0.1:9000`. The server accepts `--port=` and `--world-directory=` after the `--` separator.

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
- **2026-12-09 multiplayer release:** [Account-free multiplayer games](changelog/20261209_account-free-multiplayer-games.md), deployed from commit `61ab013` in [GitHub Pages run 48384900175](https://github.com/oliverkocsis/battle-builders/actions/runs/48384900175). The matching production relay was verified with browser clients on the live site.
- **2026-12-09 interface release:** [Streamline the in-game controls and main menu](changelog/20261209_streamline-the-in-game-controls-and-main-menu.md), deployed from commit `08276e3` in [GitHub Pages run 48397071933](https://github.com/oliverkocsis/battle-builders/actions/runs/48397071933). The menu and invite flow were verified on the live site.
- **2026-12-11 backpack recovery release:** [Restore materials when players return to a game](changelog/20261211_restore-materials-when-players-return-to-a-game.md), deployed from commit `844cef4` in [GitHub Pages run 48803309014](https://github.com/oliverkocsis/battle-builders/actions/runs/48803309014). Collection and backpack recovery after a refresh were verified on the live site with the existing relay.
- **2026-12-13 Hammer Trail release:** [Chase off little monsters, collect coins, and upgrade your gear](changelog/20261213_chase-off-little-monsters-collect-coins-and-upgrade-your-gear.md), deployed from commit `8627194` in [GitHub Pages run 49156552150](https://github.com/oliverkocsis/battle-builders/actions/runs/49156552150). The matching production relay and the live encounter, shop, and progress recovery flow were verified.
- **2026-12-14 player appearance release:** [Let players choose a nickname and character color](changelog/20261214_let-players-choose-a-nickname-and-character-color.md), deployed from commit `cb7d26f` in [GitHub Pages run 49385009416](https://github.com/oliverkocsis/battle-builders/actions/runs/49385009416). The matching production relay, live multiplayer labels and colors, and appearance recovery after refresh were verified.
- **2026-12-14 Trap Your Friend release (BB-043):** [Challenge a friend to Trap Your Friend](changelog/20261214_challenge-a-friend-to-trap-your-friend.md), deployed from commit `3343827` in [GitHub Pages run 49399601319](https://github.com/oliverkocsis/battle-builders/actions/runs/49399601319). The matching production relay and the live duel, reward, and spectator gate lifecycle were verified.
- **2026-12-18 Puddle Lurker release:** [Update the slime to Puddle Lurker v2](changelog/20261218_update-slime-to-puddle-lurker.md), deployed from commit `3aa2507` in [GitHub Pages run 50355516259](https://github.com/oliverkocsis/battle-builders/actions/runs/50355516259). The live Web pack was verified; no relay update was required.
- **Rollback:** revert the merge commit on `main` and let the deployment workflow republish; GitHub Pages serves whatever `main` last exported.

### Change request records

The [backlog](backlog/) groups related requests in files named `NNNN-title.md`. Lower four-digit prefixes have higher priority. Use multiples of 100 for new groups and an unused number near the middle of the gap for insertions. Renumber only when no integer is available between adjacent groups. Within a file, use one level-two heading per request, highest priority first, with **Context** and **Requirements**.

Create one [active record](changelog/unreleased/) per request using the [change request template](../AGENTS.md#change-request-template). Use the original request title in lowercase with hyphens as the filename. After a confirmed release, finalize the record in [the changelog](changelog/) as `YYYYMMDD_title-of-the-change-request.md`, using the actual release date. On a filename collision, append the next available numeric suffix before `.md`. Use `YYYY-MM-DD` for dates inside records.

Keep a request in the backlog until its release is confirmed. Delete its backlog file once all items in the file have been released. Review released records in reverse chronological order.

## Operations

The game client is a static web build. The multiplayer backend is a small `e2-micro` VM running the headless relay under systemd (`bb-relay.service`, `Restart=always`).

- **Redeploy the relay** (after changing `scenes/server/relay_server.gd` or anything else it needs): `deploy/deploy_relay.sh`. Requires `gcloud` authenticated as an account with access to `battle-builders-3669`.
- **Check relay status/logs:** `gcloud compute ssh bb-relay --project=battle-builders-3669 --zone=us-central1-a --tunnel-through-iap --command="sudo systemctl status bb-relay; sudo journalctl -u bb-relay -n 50 --no-pager"`.
- **TLS reverse proxy:** nginx + certbot in front of the relay (see the Integrations section above). Set up once via `deploy/enable_relay_nginx.sh`; re-run it (or just `sudo certbot renew` on the VM) only if the VM is recreated — certbot's own systemd timer otherwise renews the certificate automatically. Requires the `allow-relay-https` firewall rule (`tcp:80,443`, target tag `bb-relay`) and the `relay.battlebuilders.nl` DNS A record (at GoDaddy, pointed at the static IP below) to already exist.
- **Static IP:** reserved as `bb-relay-ip` so the address `relay.battlebuilders.nl` resolves to stays valid across VM restarts; it would need updating (the DNS record, and reissuing the TLS cert) only if the VM itself were recreated.
- Release the matching relay and Web client together when the multiplayer protocol changes. Client-only updates can be published to GitHub Pages with the existing relay. The service state directory survives relay redeploys.
