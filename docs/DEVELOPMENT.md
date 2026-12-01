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

Systems not yet implemented (resource gathering beyond collectables' current state, combat, enemy AI, boss system, economy, save system, crafting, progression, machines, vehicles, multiplayer, audio) are introduced only when their backlog item is in progress — see [BACKLOG.md](BACKLOG.md).

## Data Models

Custom Godot `Resource` definitions under `data/` make content visually editable in the Inspector. Identifiers (`id`) are stable and independent of display names — e.g. `wood` stays `wood` regardless of the Dutch on-screen label.

| Resource type | Key properties |
|---|---|
| Resource (material) definition | `id`, `display_name`, `icon`, `stack_limit` |
| Building definition | `id`, `display_name`, `icon`, `cost_material`, `cost_amount`, `tile_atlas_coords` |

Planned, not yet implemented: `EnemyDefinition`, `BossDefinition`, `RecipeDefinition`, `RegionDefinition`, `VehicleDefinition`, `MachineDefinition` — introduced with their respective backlog items.

## Integrations

None. The game has no networking, accounts, analytics or external services. `JavaScriptBridge` is used only locally, to flush the web save to browser storage.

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

Manual playtesting on a real tablet remains essential for feel, performance and touch-control usability — the web export is slower than a native build.

## Security

- Public repository: never commit secrets, credentials, personal data or generated caches.
- No networking, accounts, analytics, advertising or tracking.
- Every imported asset must carry a license permitting public redistribution, recorded in [ASSET-REGISTER.md](ASSET-REGISTER.md) before the import, with required attributions in the game's credits.
- Save files contain data only, never executable script.

## Configuration

Gameplay balancing values are `@export` variables on the relevant scenes/nodes (player stats, construction costs, boss stats) or fields on their `.tres` Resource files under `data/` — see [PRODUCT.md](PRODUCT.md) for the current values. There are no environment variables or secrets to configure; the game ships as a static web build with no backend.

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
- **Release identification:** this project has not yet made a formal versioned release. Until it does, the published GitHub Pages site tracks the tip of `main`, traceable to the corresponding commit. When a version is released, record its Git tag or commit and the date in the change request's Release section (see the changelog convention below) and in this section.
- **Rollback:** revert the merge commit on `main` and let the deployment workflow republish; GitHub Pages serves whatever `main` last exported.

## Operations

The game is a static, client-only web build with no backend, accounts or server-side state — there is nothing to operate beyond the GitHub Pages deployment above. All player state lives in the browser's own storage and is never transmitted anywhere.
