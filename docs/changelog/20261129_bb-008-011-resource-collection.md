# BB-008 through BB-011: Resource collection system

## Original Request

<!-- Epic: V0.1 — First playable adventure (see docs/BACKLOG.md). -->

```md
### BB-008 through BB-011 — Resource collection

**Context**
The player needs to gather wood and stone before they can build anything, and see what they have collected.

**Requirements**
- Create resource definitions for wood, stone and soil.
- Implement resource objects (trees give wood, rocks give stone) that the player can collect from.
- Implement an inventory that stores and stacks collected materials.
- Create a resource HUD that displays collected materials.
```

## Implementation Plan

Add `ResourceType` definitions as `.tres` files in `data/` (`resource_wood.tres`, `resource_stone.tres`, `resource_soil.tres`) with `id`, `display_name`, `icon`, `stack_limit`. Add a single reusable `collectable.gd` script used by both the tree and rock scenes, configured per-instance via the Inspector (`resource_type`, `quantity`, `amount_per_collect`). Add a 24-slot inventory to the player with stacking up to 99 per slot. Add `scenes/ui/resource_hud.tscn`, updated via an `inventory_changed` signal.

## Development Updates

- **Changed 2026-11-29 at the project owner's request:** collecting must be deliberate — the player stands next to a tree/rock and presses Interact (E / **Pak**) for one unit per press — rather than collecting automatically by walking near the object. The repair commit ("Repair BB-008..011: deliberate collecting, working inventory") implemented this correction and fixed the inventory to actually work end to end.

## Technical Decisions

- One shared `Collectable` script (`scenes/world/collectable.gd`) backs both trees and rocks; only Inspector properties differ. Avoids duplicating near-identical scripts per resource type.
- `Inventory.add_items()` returns the quantity that did **not** fit, so a collectable can retain the un-stored remainder when the backpack is full — nothing is lost on a partial add.
- Collection requires `Input.is_action_just_pressed("interact")` rather than `is_action_pressed`, so holding the button does not repeat-collect every frame.
- The player has an `InteractionArea` that tracks the nearest in-range collectable each frame and highlights it, so the player always knows what Pak will target.

## Validation

- Manual playtest: walking into a tree/rock without pressing Interact does nothing and does not block movement improperly; pressing Interact repeatedly collects one unit at a time and the tree/rock disappears when its quantity is exhausted.
- Resource HUD updates correctly on each collection via the `inventory_changed` signal.
- A full inventory shows a message and prevents further collection without losing the attempted item.
- Verified in the Godot Editor: `tree.tscn` and `rock.tscn` each expose `Resource Type`, `Quantity` and `Amount Per Collect` on their `Collectable` node; the player's `Interaction Range` and `InteractionArea` are visible on `player.tscn`; `game.tscn`'s `ResourceHUD` node references the player and its `Inventory Full Text`.
- Playtest steps confirmed: approaching a tree highlights it; pressing Interact shows "+1 Wood" and increments the HUD counter; three presses empty and remove the tree; standing against a tree without pressing Interact gives nothing and does not pass through it.

## Release

- Date: 2026-11-29
- Version or release reference: commits `97ce221` (BB-008 through BB-011: Resource collection system) and `3f19849` (Repair BB-008..011: deliberate collecting, working inventory) on `main`
