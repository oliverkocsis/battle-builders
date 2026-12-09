# V0.1 — In-game controls and main menu

## Streamline the in-game controls and main menu

**Context**
The game code and **Naar menu** button currently sit at the top center of the play screen. The main menu looks visually different from the pixel-art game world.

**Requirements**

- Place the game code and return-to-menu button together in the top-right corner of the play screen on desktop and tablet.
- Display the formatted game code without the accompanying **Kopieer link** or **Kopieer code** label. Clicking or tapping the code runs the existing copy action, which copies the invite link in the browser or the formatted code in the native build. Give brief feedback on the result.
- Show a recognizable icon for **Naar menu** with no visible text label. Keep **Naar menu** as the accessible name and return the player to the main menu when activated.
- Give the main menu a simple layout with pixel-art styling that matches the game world. Keep starting a new game, joining by code, and continuing the last game easy to find when available.
