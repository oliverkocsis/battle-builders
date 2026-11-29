# V0.1 Build Brief – First Playable Version

**This is the active work order.** Everything needed to build V0.1 is in this document. The other files in `docs/` are background reference for the complete game — do not implement from them.

**Goal:** a playable Battle Builders adventure running in a tablet browser at a public GitHub Pages URL.

**Definition of success:** a child opens the URL on a tablet, collects wood and stone by touch, builds walls, digs terrain, fights slimes, defeats the Slime King, and their progress is still there when they reopen the page.

---

## 1. Non-negotiable constraints

These shape every task. Violating one means rework.

| Constraint | Requirement |
| ---------- | ----------- |
| Engine | Godot 4, latest stable. Pick one version, record it in the README, do not upgrade mid-build. |
| Language | GDScript. |
| Renderer | **Compatibility** renderer. Required for WebGL 2 in tablet browsers. |
| Export | Godot **Web (HTML5)**, **non-threaded / single-threaded**. GitHub Pages cannot serve the COOP/COEP headers that a threaded build requires. |
| Hosting | Public GitHub repository, published to GitHub Pages by a GitHub Actions workflow. |
| Primary input | **Touch.** The tablet is the target device. Keyboard-and-mouse must also work for development. |
| Input wiring | Named `InputMap` actions only. Never hardcode keys. Touch and keyboard map to the same actions. |
| Assets | Licensed for public redistribution. Record source, creator and license for every asset in `docs/ASSET-REGISTER.md`. |
| Networking | None. No analytics, no tracking, no accounts, no personal data. |

---

## 2. Scope

### In scope

| Feature | Requirement |
| ------- | ----------- |
| World | One small hand-designed village map, at least 64 × 64 tiles |
| Character | One playable character |
| Movement | Eight-directional, free movement |
| Camera | Smooth top-down camera following the player |
| Resources | Wood, stone and soil |
| Tools | Axe, pickaxe and shovel |
| Weapon | Wooden hammer |
| Building | Wooden walls, stone walls and floors |
| Digging | Remove selected terrain and collect the material |
| Enemy | Slime |
| Boss | Slime King |
| Inventory | Basic material storage and a six-slot quick-access toolbar |
| Interface | Health, resources and current objective |
| Victory | Defeat the Slime King |
| Defeat | Respawn and retry |
| Saving | Local inventory, terrain and progress |
| Touch controls | Full play by touch on a tablet |
| Deployment | Live, playable GitHub Pages URL |

### Explicitly out of scope

Do not build these, even if they seem easy or adjacent:

- Multiplayer, networking of any kind, online accounts
- Vehicles and machines
- Multiple adventure regions
- Character customization
- Advanced crafting, complex economy
- Procedurally generated worlds
- Underground floors — digging modifies terrain on the current map only
- Large permanent bases
- Special abilities
- Advanced lighting and animation
- Native desktop and app-store builds

---

## 3. Balancing values

All of these must be `@export` variables, editable in the Godot Inspector. They are starting points for playtesting, not final values.

### Player

| Attribute | Value |
| --------- | ----- |
| Maximum health | 100 |
| Movement speed | 150 px/sec |
| Sprint speed | 225 px/sec |
| Maximum stamina | 100 |
| Sprint stamina consumption | 20/sec |
| Stamina recovery | 15/sec |
| Dodge cooldown | 3 sec |
| Interaction range | 64 px |
| Construction range | 96 px |
| Inventory slots | 24 |
| Starting coins | 0 |

### Wooden hammer

| Property | Value |
| -------- | ----- |
| Damage | 15 |
| Cooldown | 0.6 sec |
| Behavior | Short-range melee |

### Slime

Moves slowly toward the player. The player should be able to walk around it and attack. It must navigate around player-built walls.

### Slime King

| Property | Value |
| -------- | ----- |
| Health | 300 |
| Movement speed | 65 px/sec |
| Basic attack damage | 15 |
| Ground attack damage | 25 |
| Ground attack warning | 1.2 sec |
| Basic attack cooldown | 2 sec |
| Summoned slimes | 2 per summoning event |
| Victory reward | 150 coins |

Two simple attacks plus the ability to summon smaller slimes. The ground attack must show a visible warning before it lands. More sophisticated behavior comes after playtesting.

### Construction costs

| Construction | Cost |
| ------------ | ---- |
| Wooden floor | 1 wood |
| Wooden wall | 2 wood |
| Stone wall | 3 stone |

### Inventory rules

- Materials stack up to 99 per slot.
- Tools and weapons occupy individual slots.
- Collecting is deliberate, never automatic: the player stands next to a tree, rock or other collectable object and presses Interact. Each press gives material; the object disappears when it is empty. *(Changed 2026-11-29 at the project owner's request; previously "collected automatically when the player walks near them".)*
- A full inventory prevents collection and shows a clear message.
- Coins are tracked separately and do not occupy inventory space.

### Construction rules

- Requires sufficient materials.
- Cannot overlap characters or existing incompatible objects.
- Must be within the player's construction range.
- Protected cells — player spawn, boss arena entrance — cannot be blocked.
- Walls block movement and eligible projectiles.
- Player-built constructions can be dismantled to recover materials.
- The player must not be able to trap themselves permanently.
- Building happens next to the player, never at a distance, and needs no mouse or screen taps. **Bouw** (Q) opens a list of the blocks plus "nothing"; on a keyboard left/right picks and Bouw closes the list (walking up or down, or Zet, also closes it), on a tablet the player taps a card. The player stands still while the list is open. The player walks to the spot and faces it (left, right, up or down); the tile in front is highlighted. **Zet** (F) puts the chosen block down there. **Pak** (E, the collect button) on a block the player built takes it down and refunds it; there is no separate take-down choice. *(Changed 2026-11-29 at the project owner's request; previously "tap on the world / left mouse button to place building", which was too hard to control. Bouw changed from "press to step to the next block" to the list later the same day.)*

### Defeat

Respawn at the village spawn point. Collected materials and progression are retained. An uncompleted boss battle restarts. There is no permanent death.

---

## 4. Level layout

One map. The player may explore in any order. The boss area is reachable from the start, but the layout should encourage gathering first.

```
┌───────────────────────────────────────────┐
│                                           │
│   FOREST                    ROCKY AREA    │
│   Trees                     Stone         │
│   Wood                      Soil          │
│                                           │
│          ┌──────────────┐                 │
│          │ STARTING     │                 │
│          │ VILLAGE      │                 │
│          │              │                 │
│          │ Player spawn │                 │
│          └──────────────┘                 │
│                                           │
│   Treasure                  Slimes        │
│   chest                                   │
│                                           │
│              BOSS CLEARING                │
│                                           │
│               Slime King                  │
│                                           │
└───────────────────────────────────────────┘
```

The map must remain editable visually in the Godot Editor. Do not generate it from code.

---

## 5. Controls

Both schemes drive the same named `InputMap` actions. Detect the input method and show on-screen controls only on touch devices.

*(Changed 2026-11-29 at the project owner's request: the game is played with the keyboard on desktop and the joystick plus buttons on a tablet — no mouse and no tapping on the world. For V0.1 so far the controls are move, **Pak** (collect / take down), **Bouw** (choose block) and **Zet** (place), with the three buttons in a quarter circle at the bottom right of the tablet screen (the corner spot is kept for the large attack button). On desktop a key-help card at the bottom right lists the keys, read from the Input Map. The building keys are E/Q/F, next to W A S D, so one hand moves and acts; Space and Shift stay for dodge and sprint. Combat controls are added with combat. The tables below still list the long-term controls; where they mention the mouse or tapping the world, that is superseded for now.)*

### Touch (primary — tablet)

| Input | Action |
| ----- | ------ |
| Left on-screen joystick | Move |
| Tap on the world | Aim and use selected weapon or tool (not building — see construction rules) |
| Bottom-right buttons **Pak / Bouw / Zet** | Collect or take down / open the block list (tap a card to choose) / place block |
| Right on-screen action buttons | Attack, dodge (added with combat) |
| Toolbar buttons | Select quick-access item |
| On-screen menu buttons | Construction menu, inventory, pause |
| Two-finger tap | Secondary action |

Touch targets must be large enough for a child's fingers.

### Keyboard and mouse (development)

| Input | Action |
| ----- | ------ |
| W/A/S/D, arrow keys | Move |
| Mouse | Aim or select world location |
| Left mouse button | Use weapon or tool |
| Right mouse button | Cancel building / secondary action |
| Shift | Sprint |
| Space | Dodge |
| E | Interact / Pak: collect, or take down a block you built in front of the player |
| 1–6 | Select quick-access item |
| Q | Bouw: open or close the block list (A/D or arrows pick while it is open) |
| F | Zet: place the chosen block in front of the player |
| R | Rotate selected construction |
| I | Inventory |
| Escape | Pause |

---

## 6. Saving

- Save to Godot's `user://` directory as versioned JSON, including a schema version.
- On web this is browser IndexedDB: per-browser, per-device, lost if browser data is cleared.
- Call `JavaScriptBridge.force_fs_sync()` after every write, or saves silently do not persist.
- Write to a temporary file, then replace the current save. Keep the previous save as a backup.
- Persist: inventory, coins, modified and constructed terrain, player position, boss defeated state.
- Autosave after significant transactions and periodically during play.
- Save files contain data only, never executable script.

---

## 7. Task backlog

Build in dependency order. Keep the game playable after every task.

| ID | Task | Expected result | Depends on |
| --- | ---- | --------------- | ---------- |
| BB-001 | Initialize Godot project | Working project and public repository | None |
| BB-001a | Configure web export | Game runs in a desktop and tablet browser | BB-001 |
| BB-001b | Set up GitHub Pages deployment | Pushing to main publishes a playable URL | BB-001a |
| BB-001d | Start the asset register | `docs/ASSET-REGISTER.md` exists and is updated with every asset import | BB-001 |
| BB-002 | Create initial tile set | Grass, soil, stone and paths | BB-001 |
| BB-003 | Create test world | Small editable map | BB-002 |
| BB-004 | Implement player movement | Character moves in eight directions | BB-003 |
| BB-001c | Implement touch controls | Game fully playable on a tablet by touch | BB-004 |
| BB-005 | Implement camera | Camera follows player | BB-004 |
| BB-006 | Implement collisions | Player cannot walk through walls and rocks | BB-004 |
| BB-007 | Import and animate character | Idle and walking animations | BB-004 |
| BB-008 | Create resource definitions | Wood, stone and soil | BB-001 |
| BB-009 | Implement resource objects | Trees and rocks provide materials | BB-008 |
| BB-010 | Implement inventory | Collect and store materials | BB-009 |
| BB-011 | Create resource HUD | Display collected materials | BB-010 |
| BB-012 | Implement targeting | Highlight the selected world cell | BB-004 |
| BB-013 | Implement building preview | Preview valid and invalid placements | BB-012 |
| BB-014 | Implement wall placement | Consume materials and place walls | BB-010, BB-013 |
| BB-015 | Implement building removal | Remove existing walls | BB-014 |
| BB-016 | Implement digging | Remove diggable terrain and collect materials | BB-012, BB-010 |
| BB-017 | Implement quick-access toolbar | Select tools and building materials | BB-010 |
| BB-018 | Implement health | Damage, healing and defeat | BB-004 |
| BB-019 | Implement basic attacks | Player can use a hammer | BB-018 |
| BB-020 | Create slime enemy | Enemy detects and attacks player | BB-018 |
| BB-021 | Implement dynamic pathfinding | Slime navigates around constructed walls | BB-014, BB-020 |
| BB-022 | Implement monster rewards | Defeated enemies provide coins or materials | BB-020 |
| BB-023 | Implement treasure chests | Open chests and receive rewards | BB-010 |
| BB-024 | Create Slime King | Basic boss with multiple attacks | BB-020 |
| BB-025 | Implement victory condition | Defeat boss and complete level | BB-024 |
| BB-026 | Implement respawning | Retry after defeat | BB-018 |
| BB-027 | Implement save and load | Preserve inventory, world and progression | BB-025 |
| BB-028 | Create main menu | Start and continue | BB-027 |
| BB-029 | Add sounds and effects | Provide gameplay feedback | Core mechanics |
| BB-030 | Playtest and balance on the tablet | First complete playable adventure | All previous |

**BB-021 is the riskiest task.** Enemies pathfinding around walls the player builds mid-fight is the central idea of Battle Builders. Prove it early — if it does not work, the design needs to change, and that is better learned at BB-021 than at BB-030.

---

## 8. Definition of done

### Per task

- The functionality works.
- Existing functionality is not knowingly broken.
- The implementation is understandable and visually inspectable in the Godot Editor.
- Important configuration values are `@export`ed and editable in the Inspector.
- Known limitations are documented.
- The web build still runs in a browser.
- Behavior that was not verified is stated plainly as unverified.

### V0.1 release

- [ ] The GitHub Pages URL loads on a tablet browser.
- [ ] The game is completable start-to-finish using touch only.
- [ ] The player can collect wood, stone and soil.
- [ ] The player can build wooden walls, stone walls and floors, and dismantle them.
- [ ] The player can dig terrain and receive the material.
- [ ] Slimes pursue the player and path around player-built walls.
- [ ] The Slime King can be defeated, with a visible warning before its ground attack.
- [ ] Defeat respawns the player with progression retained.
- [ ] Progress survives closing and reopening the browser tab.
- [ ] 30 FPS minimum on the actual target tablet.
- [ ] Initial download under 25 MB.
- [ ] The world is still editable in the Godot Editor.
- [ ] `docs/ASSET-REGISTER.md` lists source, creator and license for every asset, and required attributions appear in the credits.
- [ ] README explains how to open, run and export the project.

---

## 9. Performance targets

| Metric | Target |
| ------ | ------ |
| Frame rate | 60 FPS on the development computer |
| Minimum playable | 30 FPS in the browser on the target tablet |
| Initial download size | Under 25 MB |
| Active enemies | Up to 20 |
| Map size | At least 64 × 64 tiles |
| Modified/built tiles | At least 1,000 |
| Save/load | No noticeable interruption during autosave |

Measure on the real tablet, not a desktop browser. The web export is slower than native and tablets are weaker than the development machine.

---

## 10. How to work

This is an educational project. The game was designed by Aron, Samuel and Ole, who are children and who will read the code, change values in the Inspector, and rearrange the world in the editor.

- Implement **one task at a time**. Stop after each. Do not chain tasks automatically.
- Keep the project playable after every task.
- Prefer straightforward, readable GDScript over clever code.
- Each major game object is a reusable scene.
- Keep gameplay logic independent of artwork.
- Do not hide content inside code that could live in the editor.
- Never commit secrets, credentials or generated caches. The repository is public.

Full working agreement, including the explain-before and explain-after cycle in Dutch: **[AI-Assisted Development and Learning](07-ai-development-and-learning.md)** and `AGENTS.md` in the project root.

---

## 11. Starting prompt

Use this to begin BB-001 through BB-006.

> Initialize the Battle Builders game project using Godot 4 and GDScript.
>
> Read `AGENTS.md` and `docs/V01-BUILD-BRIEF.md` before making changes.
>
> Battle Builders is a child-friendly top-down 2D action-adventure game combining exploration, construction, digging and combat. It is an educational project: the game must remain visually editable and understandable through the Godot Editor.
>
> **Current objective**
>
> Implement only the initial technical prototype.
>
> **Requirements**
>
> - Configure the project for 2D gameplay targeting a tablet web browser.
> - Use the Compatibility renderer.
> - Configure a Godot Web (HTML5) export, non-threaded, suitable for GitHub Pages.
> - Add a GitHub Actions workflow that exports the web build and publishes it to GitHub Pages on push to the main branch.
> - Create a small tile-based world with grass, soil, trees, rocks and paths using `TileMapLayer`.
> - Create a reusable player scene using `CharacterBody2D`.
> - Implement eight-directional movement.
> - Create a `Camera2D` that follows the player.
> - Implement collisions with solid environmental objects.
> - Expose player movement speed through the Godot Inspector.
> - Configure all controls through Godot's `InputMap`, with both keyboard and touch actions defined.
> - Use simple placeholder graphics where necessary.
> - Include a README explaining how to open, run and export the project.
> - Preserve the ability to edit the world visually in Godot.
>
> **Out of scope**
>
> Do not implement inventory, combat, enemies, construction, digging, crafting, vehicles, machines, multiplayer or progression yet. Touch controls come in BB-001c, after movement works.
>
> **Acceptance criteria**
>
> - The project opens successfully in Godot.
> - The game runs without known script errors.
> - The web export loads and runs in a browser.
> - The GitHub Pages URL is live and playable.
> - The player can move freely around the map.
> - Solid objects block movement.
> - The camera follows the player.
> - Movement speed can be modified through the Inspector.
> - Environmental objects can be repositioned visually in the Godot Editor.
>
> **After implementation**
>
> Explain in simple Dutch: what you created; what nodes and scenes are; how player movement works; how collisions work; how to change the player's speed and appearance; how to edit the game world; and three interesting things the game designer can experiment with.
>
> Report any behavior you could not verify.
>
> Stop after this milestone. Do not continue to the next task automatically.

---

## 12. Known risks for V0.1

| Risk | Mitigation |
| ---- | ---------- |
| Scope creep beyond this brief | The out-of-scope list is binding. Raise additions, do not absorb them. |
| Dynamic enemy pathfinding around built walls | Prove at BB-021, not at the end. It is the core idea. |
| Player builds a trap they cannot escape | Validate placement, protect critical cells, test unreachable destinations. |
| Web save loss surprising the player | `force_fs_sync()` after every write; test a full close-and-reopen cycle. |
| Tablet performance below target | Measure on the real device from BB-001a onward, not only at BB-030. |
| Touch controls bolted on late | BB-001c sits immediately after movement, deliberately. |
| AI-generated code becoming too complicated | Readable scripts, focused tasks, visual inspectability. |
| Asset licensing in a public repo | Check redistribution rights before importing anything. |
