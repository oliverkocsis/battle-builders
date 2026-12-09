# Phase 5 — Competitive multiplayer

Dedicated battle arenas, separate from the cooperative campaign.

## Arena loading

**Context**
Competitive matches need their own temporary space, independent of the persistent world.

**Requirements**
- Start independent, temporary arena maps.

## Team management

**Context**
Competitive modes are team-based.

**Requirements**
- Assign players to teams.

## Match state

**Context**
A match needs a defined lifecycle.

**Requirements**
- Track waiting, active, finished states and the resulting outcome.

## Equal starting equipment

**Context**
Fair competition requires a level playing field regardless of campaign progress.

**Requirements**
- Standardize starting equipment for all competitors.

## Arena construction

**Context**
Building as a tactic should also apply in competitive play.

**Requirements**
- Allow building and removal during matches.

## Game modes

**Context**
Per the [product vision](../PRODUCT-VISION.md): at least Battle Builders (build-and-destroy) and Treasure Hunt modes.

**Requirements**
- Implement the Battle Builders and Treasure Hunt game modes.

## Match rewards

**Context**
Competing should be worth doing.

**Requirements**
- Award coins and cosmetic rewards for match participation/results.

## Arena reset

**Context**
Temporary structures must not persist between matches.

**Requirements**
- Restore the arena to its original state after each match.
