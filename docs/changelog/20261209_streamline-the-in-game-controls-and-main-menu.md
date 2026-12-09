# Streamline the in-game controls and main menu

## Original Request

This is backlog item 0050 for V0.1. The user authorized implementation.

```md
## Streamline the in-game controls and main menu

**Context**
The game code and **Naar menu** button currently sit at the top center of the play screen. The main menu looks visually different from the pixel-art game world.

**Requirements**

- Place the game code and return-to-menu button together in the top-right corner of the play screen on desktop and tablet.
- Display the formatted game code without the accompanying **Kopieer link** or **Kopieer code** label. Clicking or tapping the code runs the existing copy action, which copies the invite link in the browser or the formatted code in the native build. Give brief feedback on the result.
- Show a recognizable icon for **Naar menu** with no visible text label. Keep **Naar menu** as the accessible name and return the player to the main menu when activated.
- Give the main menu a simple layout with pixel-art styling that matches the game world. Keep starting a new game, joining by code, and continuing the last game easy to find when available.
```

## Implementation Plan

- Define the menu and in-game controls in the editable lobby scene and keep the existing multiplayer flows.
- Reuse the game's terrain and sprites for the menu art. Anchor the HUD controls together at the top right and show transient clipboard feedback separately from the formatted code.
- Verify the local Web export on desktop and with emulated tablet touch, and run the existing gameplay and relay checks.

## Development Updates

- After trying the local preview, the user asked for lowercase characters to display as uppercase immediately in both join-code fields.
- The user accepted the updated implementation and authorized release on 2026-12-09.

## Technical Decisions

- The menu uses the existing world tiles and sprites, with a square-edged theme and a prominent start action. The layout and theme are editable in Godot.
- The play-screen controls share the top-right inset. The code stays visible and copy feedback appears below it for two seconds. The home icon exposes the accessible name `Naar menu`.

## Validation

- Godot 4.7.2 imported the project and exported the Web build. The gameplay smoke test, multiplayer relay test, and account-free multiplayer integration test passed. The two relay tests required localhost socket access after the default sandbox blocked them.
- Desktop Chromium at 1440 × 900 and Chromium with tablet touch emulation at 1024 × 768 verified the menu and HUD layouts. Browser checks exercised creating, resuming, joining by pasted code and invite link, copying the current invite, returning to the menu, and clipboard failure. Screenshots confirmed that copy feedback clears while the formatted code stays visible.
- A headless lobby scene check verified the icon-only button and its accessible name, HUD alignment, the native no-clipboard outcome, feedback expiry, and returning to the menu. A graphical native clipboard and a physical tablet remain untested.
- Regenerating the two new art assets produced byte-identical files. `git diff --check` passed.
- After the uppercase change, the Web export rebuilt successfully. Desktop Chromium showed uppercase immediately in both fields and preserved the insertion point during a mid-field edit. Typing a lowercase code and pasting its lowercase, hyphenated form both joined the same world.
- Release checks on 2026-12-09 passed the gameplay smoke test, multiplayer relay test, account-free multiplayer integration test, and `git diff --check`.

## Release

- Date: 2026-12-09
- Version or release reference: commit `08276e343d618e9a20d2e7584beddaca9fe684f6`
- [GitHub Pages run 48397071933](https://github.com/oliverkocsis/battle-builders/actions/runs/48397071933) passed the Web export, gameplay smoke test and account-free multiplayer integration test, then published the client. The run reported the existing Node.js 20 deprecation warning.
- On [the live site](https://battlebuilders.nl/), Chromium verified uppercase entry, creating a world, copying its invite from the top-right HUD, returning to the pixel-art menu, and joining the same world from the copied invite. The Web client used the existing production relay.
