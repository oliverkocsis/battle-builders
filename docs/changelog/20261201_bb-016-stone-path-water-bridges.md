# BB-016: Stone paths and water bridges

## Original Request

<!-- Epic: V0.1 — First playable adventure (see docs/BACKLOG.md). -->

```md
### BB-016 — Implement stone paths and water bridges

**Context**
Digging soil is cut from V0.1: the game is viewed top-down, so there is no "underneath" a dug tile to show, and the designers would rather spend this slot on a second floor material and water crossings. The player still gathers wood and stone the same way (cutting trees, mining rocks with Pak), and now has a second, sturdier floor option, plus the ability to build floors over water.

**Requirements**
- Add a new buildable floor, "Stenen pad" (stone path), costing 2 stone, alongside the existing wooden floor. It does not block movement, same as the wooden floor.
- Both wooden floors and stone paths may be built on water tiles as well as the existing buildable ground, to form bridges.
- Building a floor on water makes that tile walkable; taking the floor back down (Pak, refunding materials, as with any other built block) restores the original water tile and its collision, exactly as removing a floor on land reveals the ground beneath it.
- Update collision (and, once BB-021 lands, enemy navigation) immediately when a floor is built or removed on water.
```

## Implementation Plan

Originally scoped as BB-016 "Implement digging" (remove soil, award material, same deliberate-action rule as collecting). At the project owner's request this was replaced before implementation: top-down 2D has no "underneath" to reveal when terrain is dug, so digging is cut entirely in favor of a second floor material and water bridges, reusing the existing building/removal system (BB-012..015) instead of adding a new verb.

Add a fourth `BuildingDefinition` (`building_stone_path.tres`, 2 stone, non-solid) alongside the existing wooden wall/stone wall/wooden floor. Add a fourth tile to `construction_tiles.png` via `tools/make_placeholder_art.py` (flat grey flagstone, no collision polygon, matching the wooden floor's style). Let any non-solid building (a floor) target water tiles in addition to the existing buildable ground, and swap the water tile to a second, collision-free alternative tile when a floor is built on it, swapping back on take-down.

## Technical Decisions

- **No new verb, no new input action.** Building on water reuses Bouw/Zet/Pak exactly as built on land — a floor is a floor regardless of what it's covering.
- **Water's walkability is an alternative tile, not a code-level collision override.** Godot's `TileMapLayer` collision is baked per-tile in the TileSet; there is no per-cell "ignore collision" flag and no "topmost layer wins" merge between stacked `TileMapLayer`s. `terrain_tileset.tres` now gives the water tile a second alternative (id 1) with no collision polygon; `ConstructionController._set_bridged()` swaps `ground_layer`'s cell between alternative 0 (solid) and 1 (walkable) whenever a floor is built or dismantled on bridgeable ground. This keeps collision truth in the ground layer (not duplicated in construction logic) and — once BB-021 adds enemy pathfinding — keeps the nav mesh in sync for free, since both are baked from the same per-cell tile data.
- **`is_buildable_ground` takes the building, not just the cell.** Walls still can't go on water (checked via `is_solid(building)`); only floors can bridge it. This reuses the existing `is_solid()` check already used to tell walls and floors apart, rather than adding a parallel "is this a floor" flag to `BuildingDefinition`.
- New `bridgeable_ground: PackedStringArray` export on `ConstructionController`, parallel to the existing `buildable_ground`, so the designers can add other bridgeable terrain types later from the Inspector without touching code.

## Validation

- Extended `tests/smoke_test.gd`: a wall is refused on water (`BAD_GROUND`) while a wooden floor and a stone path are both accepted; building a stone path on a real water cell from the village map swaps its alternative tile and the player, previously stopped at the near edge, walks clean through to the far side; taking the bridge back down refunds the stone, reverts the alternative tile, and water blocks the player again. Full suite: 169 checks, 0 failures.
- Verified in the Godot Editor: `ConstructionController` on `game.tscn` lists four buildings including "Stenen pad"; `data/terrain_tileset.tres`'s water tile (4:0) shows two alternatives, the second with no collision shape; `construction_tileset.tres` has a fourth, collision-free tile at column 3.
- Verified `godot --headless --check-only` is clean and a `--export-release "Web"` build still gzips to ~9.8 MB, well under the 25 MB budget.
- Manual playtest pending on a real browser/tablet (per the project's usual tablet playtest pass, not done per-increment).

## Release

- Date: 2026-12-01
- Version or release reference: commit `65fe3e8` (BB-016: Stone paths and water bridges) on `main`
