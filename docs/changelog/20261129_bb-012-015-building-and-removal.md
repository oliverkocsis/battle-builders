# BB-012 through BB-015: Targeting, building preview, walls and floors, taking down

## Original Request

<!-- Epic: V0.1 — First playable adventure (see docs/BACKLOG.md). -->

```md
### BB-012 through BB-015 — Building and removal

**Context**
Building and digging during combat is the central idea of Battle Builders. The player must be able to build before that idea can be proven with enemies (BB-021).

**Requirements**
- Implement targeting: highlight the selected world cell.
- Implement a building preview that shows valid (green) and invalid (red) placements.
- Implement wall placement: consume materials and place wooden/stone walls and wooden floors.
- Implement building removal: take down a placed wall/floor and refund materials.
```

## Implementation Plan

Add a `BuildingDefinition` Resource type (`id`, `display_name`, `icon`, `cost_material`, `cost_amount`, `tile_atlas_coords`) with one `.tres` file per buildable block in `data/`. Add a `ConstructionLayer` `TileMapLayer` above `GroundLayer` in the map scene, with collision carried by the tile itself (via `construction_tileset.tres`) so walls block and floors don't, without per-instance scenes. Add a `ConstructionController` that validates and applies placement/removal using `set_cell()` / `erase_cell()`. Target the tile in front of the player using `get_facing_direction()` plus a body-clearance adjustment so a wall can't land on the player's own feet. Reuse the existing Interact/Pak action for take-down: if a built tile is in front of the player, take it down and refund; otherwise fall through to collecting.

## Development Updates

- **Changed 2026-11-29 at the project owner's request (building controls, first pass):** building must work entirely via keyboard and the on-screen joystick/buttons — no mouse, no tapping the world. Controls changed from "tap on the world / left mouse button to place building" (too hard to control) to Pak/Bouw/Zet.
- **Changed 2026-11-29 at the project owner's request (Bouw list, same day):** **Bouw** changed from "press to step to the next block" to opening a list of cards (A/D or arrow keys to pick on keyboard, tap to pick on tablet), closing on a second Bouw press, on walking away, or on Zet. A key-help card was added at the bottom right on desktop, driven live from the Input Map so it never goes stale. Keys chosen as E/Q/F specifically because they sit next to W A S D, so one hand does both movement and building. Commits: "BB-012..015: targeting, building preview, walls and floors, taking down", "Keyboard and joystick only: Pak, Bouw, Zet; Dutch text", "Bouw list, bottom-right buttons, key help, E/Q/F keys".
- **Bug found and fixed during this change:** the on-screen touch buttons' tap targets were offset to the button's top-left corner instead of centered, so only a quarter of each visible button actually responded to touch. Fixed by setting `shape_centered = true` on each `TouchScreenButton` in `touch_controls.tscn`.
- All in-game text changed to Dutch as part of this change.

## Technical Decisions

- Walls and floors are **tiles**, not scenes — the only way the map stays editable and performant with potentially thousands of built tiles (see [[battle-builders-build-constraints]] on keeping the project simple and visually inspectable).
- Whether a tile blocks movement is a property of the **tile itself** in `construction_tileset.tres` (collision shape present or absent), not of construction logic — so a new buildable block only needs the right tile authored, no new code.
- "Is something in the way?" (player, enemy, collectable) is answered with a Godot physics shape query against a configurable `Walls Blocked By` collision mask on the `ConstructionController`, rather than manual overlap checks.
- Placement targets the cell in front of the player via facing direction, with a `Body Clearance` adjustment so a wall can never be placed directly under the player's own feet — except when something is already built there, in which case targeting intentionally lands on it so it can be taken down while standing against it.
- Protected cells (spawn, boss clearing entrance) are authored visually as a `ProtectedZones` node in the map scene, not hardcoded coordinates.
- Take-down reuses the Interact/Pak action rather than adding a separate key: pressing Pak checks "is there something I built in front of me?" first, and only falls through to resource collection if not.

## Validation

- Manual playtest: collect wood from a tree, open the Bouw list (the wooden wall, stone wall, wooden floor and "nothing" cards appear, selected card has a yellow border), pick wooden wall with A/D (or tap on tablet), close the list with Bouw, face an empty tile (highlights green), place with Zet (wall appears, wood decreases), walk into the wall (blocked), face the wall (highlights orange), take down with Pak (wall gone, wood refunded), select "nothing" in Bouw (clears current selection), attempt to build on/near the protected spawn (rejected with a message).
- Verified rejection messages appear for each invalid case, matching the rule that produced them: insufficient materials ("Je hebt 2 hout nodig" / "You need 2 wood"), cell already built on ("Er staat al iets" / "Something is already there"), something in the way ("Er staat iets in de weg" / "Something is blocking it"), protected cell ("Hier mag je niet bouwen" / "You can't build here").
- Verified a player who builds themselves in on all sides can always escape: facing a wall they built and pressing Pak takes it down and refunds the material, every time.
- Verified in the Godot Editor: `ConstructionController` on `game.tscn` exposes `Buildings`, `Buildable Ground` and `Walls Blocked By`; `key_help.tscn`'s `Rows` list the key-help card's lines; `village_map.tscn`'s `ConstructionLayer` shows the tile palette for walls/floor and `ProtectedZones` shows the protected cells as red squares; `player.tscn` exposes `Construction Range`; `touch_controls.tscn`'s `CollectButton`/`ChooseButton`/`PlaceButton` each show their bound `Action`; Project Settings → Input Map lists `interact` (E), `choose_building` (Q) and `place_building` (F).
- Verified on tablet after the touch-target fix (`shape_centered = true` on each `TouchScreenButton`): tapping Bouw, tapping a card, and tapping Zet all work as expected — previously only a quarter of each button's visible area registered a tap.

## Release

- Date: 2026-11-29
- Version or release reference: commits `26dcda4` (BB-012..015: targeting, building preview, walls and floors, taking down), `a288038` (Keyboard and joystick only: Pak, Bouw, Zet; Dutch text) and `9ee7906` (Bouw list, bottom-right buttons, key help, E/Q/F keys) on `main`
