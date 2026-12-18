# Product

Battle Builders is a child-friendly top-down 2D action-adventure game that combines the building freedom of Minecraft with the combat and unlocking of Brawl Stars: explore, gather, build and fight — and reshape the battlefield while the fight is happening.

This document specifies the behavior **released so far**, toward the first version (V0.1): a small, complete playable adventure, played either solo or together with friends in a shared session. The Slime King boss, broader progress saves, and the rest of V0.1 are specified and sequenced in the [V0.1 backlog](backlog/0088-first-playable-adventure.md) until each is released, at which point it is folded in here. The [product vision](PRODUCT-VISION.md) describes the longer-term plans for multiple regions, a permanent base, vehicles, machines and competitive arenas.

## Product Definition

### Problem

Aron, Samuel and Ole (the game designers, ages 8–14) want to play and build a game that combines free-form construction with cooperative monster combat, and to understand how the game they play is actually made.

### Target Users

Children aged 8–14 and their friends, playing on a tablet in a browser. The designers themselves are also the primary stakeholders: they review and change gameplay values and the world layout in the Godot Editor.

### Existing Alternatives

Minecraft (building, exploration) and Brawl Stars (combat, unlocking, cooperative play) each provide half of the experience the designers want, in separate games.

### Value Proposition

A single game where building is not just a creative tool but a tactical option during combat — players reshape the battlefield while the fight is happening.

### Solution

A top-down 2D tile-based world, played with touch controls on a tablet (and keyboard on desktop), where the player collects materials and builds and removes walls and floors. Blue slimes navigate around what the player builds. Chasing them off earns coins for hammer upgrades.

### Success Criteria

A child opens the published GitHub Pages URL on a tablet, collects wood and stone by touch, builds walls and bridges, fights slimes, defeats the Slime King, and their progress is still there when they reopen the page. This is the target for V0.1; see [V0.1 backlog](backlog/0088-first-playable-adventure.md) for what is still needed to reach it.

### Scope

Released so far:

- One hand-designed village map (at least 64 × 64 tiles): forest, rocky area, starting village, boss clearing.
- One playable character with eight-directional movement and a top-down camera.
- Wood and stone resources, collected deliberately (not by walking past).
- An inventory with stacking and a resource HUD.
- Building and removing wooden walls, stone walls, wooden floors and stone paths, including over water to form bridges.
- Full play by touch on a tablet, and by keyboard on desktop.
- Account-free multiplayer for up to four players in each world. Players can start a world, join by code or link, or continue their last game. Shared buildings and resources are saved for 30 days after the last player leaves.
- The Hammer Trail: six starter hearts, a wooden hammer, Puddle Lurker encounters, personal coin pickups, and three shops with stone and iron upgrades.
- Each browser profile remembers its material backpack, coins, owned hammers, and equipped hammer separately for each shared world.
- Players can choose a nickname and shirt color in the main menu. The same browser profile remembers both across worlds.
- A pixel-art main menu and top-right in-game controls for copying an invitation and returning to the menu.
- **Trap Your Friend**, an optional 1v1 duel that takes place outside the cooperative adventure.
- Deployment to a public, live GitHub Pages URL.

Not yet released, but planned for V0.1 — see [V0.1 backlog](backlog/0088-first-playable-adventure.md): a six-slot quick-access toolbar, the Slime King, treasure chests, broader progress saves and sound effects, session permissions, cooperative boss scaling, and teammate revival.

Explicitly out of scope for V0.1 entirely, even if related or seemingly easy:

- Other competitive modes, teams, and rankings — see the [competitive multiplayer backlog](backlog/0400-competitive-multiplayer.md).
- Vehicles and machines.
- Multiple adventure regions.
- Character customization beyond a nickname and shirt color.
- Advanced crafting, complex economy.
- Procedurally generated worlds.
- Digging, tunnels and underground floors — the map's terrain is fixed; players reshape it only by building and removing walls, floors and paths on the surface.
- Large permanent bases.
- Special abilities.
- Advanced lighting and animation.
- Native desktop and app-store builds.

## Features

### World

- One small hand-designed village map, at least 64 × 64 tiles, with a forest (trees), a rocky area (rocks), and the starting village (player spawn). A boss clearing is laid out in the map but its treasure chest and the Slime King are not yet released — see [V0.1 backlog](backlog/0088-first-playable-adventure.md).
- The player may explore the map in any order.
- The map must remain editable visually in the Godot Editor; it is not generated from code.

### Character and Movement

- One playable character, free eight-directional movement.
- A smooth top-down camera that follows the player.
- The player starts with six hearts and a wooden hammer. At zero hearts they return to the village with full health and keep their materials, coins and hammers.
- Movement speed and other balancing values are exposed in the Inspector.
- Each visible player, including the local player, has a small outlined nickname above their avatar. The chosen color changes only the shirt. The avatar and nickname disappear together when a player enters a private shop and return together on exit.

### Resources and Inventory

- Materials: wood (from trees), stone (from rocks).
- **Actie** (E / tablet button) previews the closest valid target in reach in the direction the player faces. One press acts on that target only, never through an obstacle, and does nothing without a target. It harvests materials, picks up coins, removes eligible built blocks, swings the hammer or opens a shop door.
- One press on a tree or rock gives one unit of material; the object disappears when empty. Walking past does nothing.
- Materials stack up to 99 per slot. Tools and weapons occupy individual slots. A full inventory prevents collection and shows a clear message.
- A quick-access toolbar and the rest of the inventory UI are not yet released — see [V0.1 backlog](backlog/0088-first-playable-adventure.md).

### Building and Removal

Controls use named `InputMap` actions only, mapped identically for keyboard and touch — no mouse and no tapping the world is required.

- **Bouw** (Q / tablet button) opens a list of buildable blocks plus "nothing"; A/D or the arrow keys pick on keyboard, tapping a card picks on tablet. The player stands still while the list is open.
- The tile in front of the player (in the direction they are facing) highlights green if buildable, red with a cross if not.
- **Zet** (F / tablet button) places the selected block on the highlighted tile, consuming the required materials.
- **Actie** (E / tablet button) on a block the player built takes it down and refunds all its materials; there is no separate take-down control.
- Buildable: wooden walls (2 wood), stone walls (3 stone), wooden floors (1 wood), stone paths (2 stone). Walls block movement; floors and paths do not.
- Wooden floors and stone paths may also be built on water, bridging it; taking the floor or path back down makes the water block movement again, exactly as it did before.
- A placement is rejected, without consuming materials, if: nothing is selected, the tile is out of construction range, the tile is a protected cell (player spawn, boss clearing entrance, shop doors and exit areas), the ground type is not buildable (not grass/soil/path, or water for a wall), something already occupies the cell, or there are insufficient materials.
- A player can wall themselves in on up to eight sides but is never permanently trapped: facing a wall they built and pressing **Actie** always takes it down.
- A key-help panel on desktop shows the current key bindings, read live from the Input Map.

### Slime encounters and shops

- Idle Puddle Lurkers are harmless blue blobs. A slime has five hearts and only chases players who hit it during that encounter. If none remain in chase range, it returns to idle, heals, and clears reward eligibility. A hammer bonk on a friend is harmless and causes no damage or knockback.
- A slime flattens into a puddle and marks its landing before springing up as a droplet. A hit costs one heart; the player can move out of the landing area. A slime waits three seconds after a jump, and only one slime at a time commits to attacking any one player. Slimes route around construction and wait if boxed in; opening a route lets them resume pursuit.
- The last hit makes the slime turn pale, give a startled hop, and disappear in a cream-colored pixel puff with gold flecks and a pop sound. Each player who hit it earns one personal pickup worth five coins at that spot, regardless of hammer or last hit. Pickups must be collected with **Actie**, are visible only to their owners, and cannot be collected twice. The slime can return after 60 seconds once its spawn is clear.
- The village, forest edge and rocky area each have a shop with the same hammer sign and catalogue. **Actie** at a doorway opens a private shop. The shopper keeps their slot but is absent from the shared map: other players cannot see, collide with, or target them, and slimes stop targeting them. **Naar buiten** returns the shopper to a free tile outside that shop. The shared world keeps running.
- The wooden hammer is free and deals one heart. Stone costs 15 coins and deals two hearts. Iron costs 25 coins and deals three hearts. Upgrades can be bought independently; a successful purchase equips the new hammer, and owned hammers can be swapped at any shop. A blocked purchase explains why without changing coins or equipment.

### Multiplayer

- The opening menu lets players start a fresh world or join an existing one. To play alone, start a world and keep its invitation to yourself.
- Friends join using a six-character code displayed as two groups of three (for example `K7M-4TX`) or a copied invite link. The join form displays letters in uppercase as the player types and accepts a full pasted code with or without the hyphen. A valid invitation grants access to an open slot, up to four players per world.
- Players see the other characters in their own world move in real time. Each world has its own buildings and resources, and play can continue when the person who started the world leaves.
- Players already in a world and late joiners see the same nicknames and colors. Duplicate nicknames are allowed: the first label stays unchanged, and a later same-name player (ignoring capitalization) gets their room slot appended, such as **Bram · 2**, for that connection. A client without a valid nickname or color uses **Speler #1** through **Speler #4**, according to slot, or the original blue shirt, respectively.
- A browser that remembers an available game offers **Laatste spel hervatten**. The invite works on another device. Shared world changes survive a server restart, and a world expires 30 days after the last player disconnects.
- Building and removing walls and floors is shared: a block one player places or takes down appears or disappears for everyone, and blocks (or doesn't block) movement the same way for every player. A player joining partway through catches up on everything already built.
- Collecting is shared: a tree or rock is the same one for every player in the session, so two players reaching for it at the same time cannot both collect it — one gets it, the other is told it's already gone. Materials collected go only into the collecting player's own backpack; backpacks are never shared.
- The game saves the material balance after confirmed gains and spending. It restores that balance when a player returns to the same world in the same browser profile, whether they resume from the menu, refresh or reopen the browser, or rejoin by code or link. A different world, a different browser profile or cleared site data starts with an empty backpack. An invitation grants access to the world, not to another player's backpack.
- Coins and hammer ownership/equipment are private to the same world and browser profile, like the backpack. They are restored on returning, including after closing the browser; an invite alone cannot access someone else’s progress.
- Session permissions, cooperative boss scaling and revival are still to come — see [V0.1 backlog](backlog/0088-first-playable-adventure.md).

### Trap Your Friend

- Walk near another player in the same adventure world and choose **Daag uit** (**R**). The recipient can choose **Accepteren** (**Enter**) or **Weigeren** (**Esc**). A challenge expires after 12 seconds and can start a duel only while both players are still nearby and available. Hammer bonks in the adventure remain harmless.
- The two duelists hop away in a cartoon puff and start apart in a temporary arena with identical wooden hammers. Other players continue adventuring. A decorative **Duel bezig** gate marks the departure spot for observers and late joiners; duelists no longer occupy or affect the adventure map while away.
- **Actie** (**E**) bonks at short range and cannot hit through walls. A hit dazes the player for three seconds without costing hearts or causing knockback. They cannot move, swing, or build while dazed. Hits do not extend the daze, and recovery gives one second of protection from another daze.
- **Zet** (**F**) places a free, unbreakable wall on a valid tile in front of the player without opening a build menu. Walls cannot overlap players or obstacles, and placements are at least 1.1 seconds apart.
- After each successful placement, a player who can reach at most four tiles, including their own, is **Gevangen!** and loses, even if they trapped themselves. Trapping both players at once or reaching the 60-second limit is a draw. Leaving or disconnecting cancels the duel.
- A win adds five coins directly to the winner’s saved balance in that adventure world, once per win. Draws and cancellations pay nothing. Players who are still connected return to their departure spots or the nearest safe, free tiles. The gate folds away and arena walls and daze effects are discarded. Other adventure progress is unchanged.

### Interface

- The main menu uses the world’s pixel art and offers **Nieuw spel starten**, **Meedoen met een code**, and **Laatste spel hervatten** when a last game is available.
- The editable **Bijnaam** field and five shirt swatches sit directly below the title. From left to right the colors are blue, green, orange, purple, and yellow. The initial English color-and-animal nickname and shirt color are independently randomized. Names accept up to 16 characters after trimming outer spaces: letters, digits, spaces, and hyphens, with at least one letter or digit. Clearing the field restores the suggestion; an invalid edit restores the last valid nickname with an explanation and does not block entry.
- Appearance changes are saved automatically in the current browser profile and apply the next time the player enters a world. No setup screen, account, or save button is required, and appearance does not affect invitations or progress.
- The game code and home icon sit together at the top right on desktop and tablet. Selecting the code copies the invite link in the browser or the formatted code in the native build and briefly displays the result below the controls. The home icon returns to the main menu and has the accessible name **Naar menu**.
- The HUD shows current hearts, materials, coins, the equipped hammer and the action that will happen on pressing **Actie**.
- The interface is in Dutch. Generated nickname suggestions are in English.
- A current-objective display and the Slime King boss are not yet released — see [V0.1 backlog](backlog/0088-first-playable-adventure.md).

## Business Rules

- Collecting and building/removal both follow the rules above exactly; a rejected action never partially consumes materials or partially modifies the world.
- Protected cells (player spawn, boss clearing entrance, shop doors and exit areas) can never be built on, so the paths to and from them can never be sealed.

## Non-functional Requirements

- **Performance:** 60 FPS on the development computer; minimum 30 FPS in-browser on the target tablet; initial download under 25 MB (gzipped over GitHub Pages); map at least 64 × 64 tiles; at least 1,000 modified/built tiles. Measure on a real tablet, not only a desktop browser.
- **Privacy:** no accounts, no analytics, no advertising, no tracking, no personal data.
- **Licensing:** every imported asset must carry a license permitting public redistribution, recorded with source, creator and license in [ASSET-REGISTER.md](ASSET-REGISTER.md); required attributions appear in the game's credits.
- **Accessibility:** no gameplay information communicated solely through color (the invalid-placement highlight also shows a cross); touch targets large enough for a child's fingers.

## Miscellaneous

Battle Builders was designed by Aron, Samuel and Ole. It is both a game and an educational project: it is deliberately kept visually editable and understandable in the Godot Editor so the designers can open any object, change how it works, and see what happens. Gameplay values are exposed in the Inspector rather than buried in code, game objects are reusable scenes, and levels are edited visually instead of generated.
