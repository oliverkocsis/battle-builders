# Visual Design and User Experience

Art direction, asset sources and licensing rules, screen inventory, HUD layout, touch and keyboard controls, and accessibility requirements.

[← Documentation index](README.md)

---

## **17. Art direction**

### **17.1 Visual style**

The game should have a cheerful, accessible cartoon aesthetic inspired by the colorful environments of Brawl Stars and the recognizable construction elements of Minecraft.

| Element     | Visual direction                                      |
| ----------- | ----------------------------------------------------- |
| Perspective | Top-down, three-quarter view                          |
| Characters  | Rounded, expressive cartoon humans                    |
| Monsters    | Funny, exaggerated creatures with recognizable shapes |
| Buildings   | Modular blocks with visible material differences      |
| Environment | Bright, natural colors and simplified details         |
| Vehicles    | Small, stylized vehicles with customizable parts      |
| Lighting    | Soft shadows and simple lighting effects              |
| Combat      | Colorful flashes, particles and playful animations    |
| Interface   | Large icons, rounded panels and readable text         |

The world uses an orthogonal square grid internally. The artwork creates the impression of depth without requiring a true isometric or 3D rendering system.

### **17.2 Region appearance**

| Region          | Main colors               | Environmental features                                |
| --------------- | ------------------------- | ----------------------------------------------------- |
| Green Village   | Green, beige, light brown | Grass, small houses, paths, trees                     |
| Wild Forest     | Dark green, brown, yellow | Large trees, rivers, mushrooms                        |
| Abandoned City  | Gray, blue, orange        | Roads, damaged buildings, abandoned vehicles          |
| Deep Caves      | Purple, blue, dark gray   | Underground tunnels, rocks, glowing crystals          |
| Stone Mountains | Gray, turquoise, white    | Mountains, cliffs, stone formations, crystal deposits |

### **17.3 Initial asset requirements**

The first playable version needs only a small, consistent set of assets.

| Category        | Assets needed                                                 |
| --------------- | ------------------------------------------------------------- |
| Player          | One character with idle, walking and attack animations        |
| Ground          | Grass, dirt, stone and paths                                  |
| Natural objects | Tree, rock and bush                                           |
| Construction    | Wooden wall, stone wall, floor and door                       |
| Resources       | Wood, stone, soil and coins                                   |
| Equipment       | Hammer, axe, pickaxe and shovel                               |
| Monsters        | Slime and Slime King                                          |
| Objects         | Treasure chest, storage chest and workbench                   |
| Interface       | Buttons, item slots, health bar and resource icons            |
| Effects         | Hit flash, dust, resource collection and defeat animation     |
| Audio           | Movement, attack, construction, collection and victory sounds |

### **17.4 Asset sources**

Use one consistent asset collection wherever possible.

| Source                                                                                         | Purpose                                                  |
| ---------------------------------------------------------------------------------------------- | -------------------------------------------------------- |
| [Kenney](https://kenney.nl/assets?utm_source=chatgpt.com)                                      | Environment tiles, buildings, objects, characters and UI |
| [Ninja Adventure](https://pixel-boy.itch.io/ninja-adventure-asset-pack?utm_source=chatgpt.com) | Top-down characters, monsters and environments           |
| [OpenGameArt](https://opengameart.org/?utm_source=chatgpt.com)                                 | Additional graphics and sound effects                    |
| [itch.io](https://itch.io/game-assets/free/tag-2d?utm_source=chatgpt.com)                      | Alternative free asset collections                       |
| [Piskel](https://www.piskelapp.com/?utm_source=chatgpt.com)                                    | Create and modify pixel-art sprites                      |
| [Krita](https://krita.org/?utm_source=chatgpt.com)                                             | Create custom cartoon characters and illustrations       |

Maintain an asset register containing the source, creator and license for every imported asset. Prefer CC0 assets where practical. Because the repository and the published game are both public, every imported asset must carry a license that permits public redistribution, and required attributions must appear in the game's credits.

Graphics should remain replaceable independently of game logic.

## **18. Screens and navigation**

### **18.1 Screen inventory**

| Screen              | Function                                      |
| ------------------- | --------------------------------------------- |
| Main menu           | Start, continue, settings and exit            |
| Character selection | Choose and customize a character              |
| Gameplay            | Explore, fight, build and interact            |
| Inventory           | View, organize and equip items                |
| Construction menu   | Select building blocks and objects            |
| World map           | Choose an unlocked region                     |
| Crafting menu       | Create tools, weapons and equipment           |
| Shop                | Purchase and sell items                       |
| Workshop            | Design and construct machines                 |
| Garage              | Design and modify vehicles                    |
| Multiplayer lobby   | Create or join a private session              |
| Results screen      | Display victory, rewards and unlocked content |
| Pause menu          | Resume, settings, save and exit               |

### **18.2 Main gameplay screen**

The interface should leave as much space as possible for the game world.

Illustrative wireframe:

```
┌──────────────────────────────────────────────────────────┐
│  HEALTH █████████░ 90/100       Wood: 24   Stone: 18      │
│  STAMINA ██████░░░ 60/100       Coins: 125                 │
│                                                          │
│                                            ┌───────────┐ │
│                                            │ MINI MAP  │ │
│                                            └───────────┘ │
│                                                          │
│              Trees                                       │
│                             Monster                      │
│                                                          │
│        Wall          Player                              │
│        Wall                                              │
│                                    Treasure chest       │
│                                                          │
│                                                          │
│  Objective: Find and defeat the Slime King               │
│                                                          │
│             [1] [2] [3] [4] [5] [6]                     │
│             Hammer Pickaxe Shovel Wall Door Food         │
└──────────────────────────────────────────────────────────┘
```

The HUD contains:

- Health and stamina.
- Frequently used resource counters.
- Coins.
- Current objective.
- Selected equipment.
- Quick-access toolbar.
- Minimap in later versions.
- Contextual interaction prompts.

Do not display every inventory item or game statistic during normal gameplay.

### **18.3 Default controls**

| Input              | Action                                               |
| ------------------ | ---------------------------------------------------- |
| W / A / S / D      | Move                                                 |
| Arrow keys         | Alternative movement                                 |
| Mouse              | Aim or select world location                         |
| Left mouse button  | Use selected weapon or tool                          |
| Right mouse button | Cancel building or use secondary equipment action    |
| Shift              | Sprint                                               |
| Space              | Dodge                                                |
| E                  | Interact, open or enter/exit vehicle; take down a block you built in front of the player |
| 1–6                | Select quick-access item                             |
| Q                  | Open or close the block list ("Bouw"); A/D or arrows pick |
| F                  | Place the chosen block in front of the player ("Zet") |
| R                  | Rotate selected construction                         |
| I                  | Open inventory                                       |
| M                  | Open world map                                       |
| (to be decided)    | Activate special ability (Q is now Bouw)             |
| Escape             | Pause or close menu                                  |

Controls should be configurable. The game must use named input actions rather than hardcoded keyboard keys.

*(Changed 2026-11-29 at the project owner's request: building uses E/Q/F next to W A S D so one hand moves and acts; Q opens a block list picked with A/D or by tapping a card. A key-help card shows the keys on desktop. Q was previously planned for the special ability, which needs another key when it arrives.)*

#### **Touch controls (tablet)**

The touch interface is required for the first playable version, because the game is played in a tablet browser.

| Touch input                 | Action                                               |
| --------------------------- | ---------------------------------------------------- |
| Left on-screen joystick     | Move                                                 |
| Tap on the world            | Aim and use selected weapon or tool                  |
| Right on-screen action keys | Attack, dodge, interact and special ability          |
| Bottom-right buttons        | Pak (collect / take down), Bouw (open block list, tap a card), Zet (place block), in a quarter circle |
| Toolbar buttons             | Select quick-access item                             |
| On-screen menu buttons      | Construction menu, inventory, map and pause          |
| Two-finger tap              | Secondary equipment action                           |

Touch and keyboard-and-mouse input must map to the same named input actions. The game should detect the available input method and show the on-screen controls only on touch devices.

### **18.4 Accessibility**

- No gameplay information communicated solely through color.
- Visible warnings before powerful enemy attacks.
- Adjustable sound and music volume.
- Option to reduce screen shake and flashing effects.
- Adjustable difficulty for solo and cooperative adventures.
- Simple icons accompanied by short labels.
- Dutch and English language support.
- No essential gameplay action requires precise timing in menus.
- On-screen touch controls large enough for children's fingers and repositionable.

The initial development language is English, but all player-facing text should be translatable.
