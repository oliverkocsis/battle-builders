# BB-001 through BB-007: Project foundation, world, movement, touch controls and Pages deployment

## Original Request

<!-- Epic: V0.1 — First playable adventure (see docs/BACKLOG.md). -->

```md
### BB-001 through BB-007 — Technical prototype

**Context**
The first playable version needs a working Godot project, published to a live GitHub Pages URL, before any gameplay system can be built on top of it.

**Requirements**
- Initialize a Godot 4 project and public GitHub repository.
- Configure the Web (HTML5) export, Compatibility renderer, non-threaded.
- Set up GitHub Pages deployment via GitHub Actions on push to main.
- Create a small tile-based world (grass, soil, stone, paths) using TileMapLayer.
- Implement eight-directional player movement using a CharacterBody2D.
- Implement a camera that follows the player.
- Implement collisions with solid environmental objects (trees, rocks).
- Import and animate the player character (idle, walking).
- Implement full on-screen touch controls so the game is playable on a tablet.
- Use named InputMap actions throughout; never hardcode keys.
```

## Implementation Plan

Initialize the Godot 4.7.2 project with the Compatibility renderer, build the village TileMapLayer world (ground, terrain), add the player `CharacterBody2D` scene with eight-directional movement and a following `Camera2D`, wire collisions for trees/rocks, add the GitHub Actions web-export-and-deploy workflow, and add on-screen touch controls (joystick + buttons) that drive the same InputMap actions as the keyboard.

## Development Updates

None — implemented as originally scoped.

## Technical Decisions

- Godot version pinned at 4.7.2 for the whole project (see [[battle-builders-build-constraints]]).
- Compatibility renderer selected for WebGL 2 reliability across tablet browsers.
- Web export kept non-threaded/single-threaded because GitHub Pages cannot serve the COOP/COEP headers a threaded build requires.
- Touch and keyboard map to the same named `InputMap` actions so gameplay code is input-agnostic.

## Validation

- Project opens in Godot without script errors.
- Player moves in eight directions; solid objects (trees, rocks) block movement; camera follows the player.
- Web export loads and runs in a browser; GitHub Pages URL is live after push to main.
- Touch controls (on-screen joystick and buttons) fully drive the player on a touch device.

## Release

- Date: 2026-11-29
- Version or release reference: commits `8e1329a` (BB-001..006: project foundation, world, movement and Pages deployment) and `a1f5884` (BB-001c: on-screen touch controls for tablet play) on `main`
