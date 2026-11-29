# Technical Specification

Technology stack, web/GitHub Pages deployment, architecture principles, main systems, project structure, scene architecture, world implementation, data models, the save system and the future multiplayer architecture.

[← Documentation index](README.md)

---

## **19. Technology stack**

| Component                      | Technology                         |
| ------------------------------ | ---------------------------------- |
| Game engine                    | Godot 4, stable release            |
| Programming                    | GDScript                           |
| Rendering                      | Godot 2D renderer                  |
| Initial renderer configuration | Compatibility renderer             |
| Development environment        | Godot Editor                       |
| Additional code editor         | VS Code or Godot's built-in editor |
| AI coding agent                | Codex                              |
| Version control                | Git                                |
| Repository                     | Public GitHub repository           |
| Data definitions               | Custom Godot Resources             |
| Local save format              | Versioned JSON                     |
| Map implementation             | TileMapLayer and TileSet           |
| Character movement             | CharacterBody2D                    |
| Hit detection                  | Area2D and collision shapes        |
| User interface                 | Control nodes and containers       |
| Enemy pathfinding              | Grid-based AStarGrid2D             |
| Touch interface                | Godot `TouchScreenButton` and on-screen virtual joystick |
| Future networking              | Godot MultiplayerAPI with WebRTC or WebSocket (web), ENet (desktop) |
| Initial builds                 | Godot Web (HTML5) export           |
| Hosting                        | GitHub Pages                       |
| Deployment                     | GitHub Actions workflow that exports the web build and publishes it to GitHub Pages |

Use a specific stable Godot version consistently across development rather than automatically upgrading the engine whenever a new version appears.

The web export must use the Compatibility renderer, because it runs on WebGL 2 and is the most reliable option across tablet browsers. GitHub Pages serves the required `Cross-Origin-Opener-Policy` and `Cross-Origin-Embedder-Policy` headers, so the export must be configured for a non-threaded (single-threaded) build.

The repository is public, which is what free GitHub Pages hosting requires. Keep the published site in a separate deployment branch or publish it from GitHub Actions rather than committing build output to the source branch. Because the repository is public, never commit secrets, personal information or licensed assets that may not be redistributed.

Godot's `TileMapLayer` supports creating and modifying grid cells at runtime, while also supporting visual map editing, collision shapes and layered environments. This makes it a suitable foundation for the building and digging mechanics.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://docs.godotengine.org\&sz=32)

Godot Engine (stable) documentation in English+2



## **20. Architecture principles**

The architecture must support both AI-assisted coding and hands-on visual development by the game designers.

### **20.1 Reusable scenes**

Each major game object should be a reusable Godot scene.

Examples:

- Player.
- Slime.
- Stone Bear.
- Tree.
- Treasure chest.
- Vehicle.
- Workbench.
- Machine.
- Individual special construction objects.

This allows them to open any object in Godot, inspect its components, change its appearance or properties and test it independently.

### **20.2 Data-driven game mechanics**

Game statistics should be stored in resources or exposed through the Inspector rather than embedded throughout the code.

For example:

```
@export var max_health: int = 100
@export var movement_speed: float = 150.0
@export var attack_damage: int = 15
@export var attack_cooldown: float = 0.6
```

The game designers can modify these values visually and immediately observe how they affect gameplay.

This principle applies to:

- Character statistics.
- Enemy behavior.
- Building costs.
- Resource quantities.
- Weapon damage.
- Vehicle performance.
- Shop prices.
- Boss difficulty.
- Cooldowns and rewards.

### **20.3 Separation of responsibilities**

Different systems should have clear responsibilities.

For example, the player controller should not directly manage shop prices, save files, boss progression or construction costs.

Communication between systems should use straightforward method calls and Godot signals.

Avoid unnecessary architecture, generic frameworks, excessive inheritance and premature abstraction. Introduce reusable components when they solve an actual development problem.

## **21. Main systems**

| System              | Responsibility                                         |
| ------------------- | ------------------------------------------------------ |
| Player controller   | Input, movement and player actions                     |
| Health system       | Damage, healing and defeat                             |
| Combat system       | Attacks, projectiles, cooldowns and abilities          |
| Inventory system    | Items, resources, stacks and equipment                 |
| Resource gathering  | Digging, mining, harvesting and collecting             |
| Construction system | Placement, removal and validation                      |
| World system        | Regions, tile maps, underground floors and transitions |
| Enemy AI            | Detection, navigation and attacks                      |
| Boss system         | Attack patterns, battle stages and rewards             |
| Economy system      | Coins, purchases and sales                             |
| Crafting system     | Recipes, requirements and item production              |
| Progression system  | Region and content unlocking                           |
| Machine system      | Modular machine configuration and operation            |
| Vehicle system      | Assembly, movement and vehicle attributes              |
| Save system         | Persistent player and world data                       |
| Multiplayer system  | Sessions, synchronized state and player permissions    |
| UI system           | HUD, menus and user interaction                        |
| Audio system        | Music, sound effects and volume settings               |

Only implement systems when they become necessary for the current development milestone.

## **22. Proposed project structure**

```
battle-builders/
├── project.godot
├── README.md
├── AGENTS.md
├── .gitignore
│
├── docs/
│   ├── game-concept.md
│   ├── game-design.md
│   ├── technical-specification.md
│   ├── development-roadmap.md
│   ├── decisions.md
│   ├── asset-register.md
│   └── sketches/
│
├── assets/
│   ├── characters/
│   ├── monsters/
│   ├── environments/
│   ├── buildings/
│   ├── vehicles/
│   ├── items/
│   ├── effects/
│   ├── ui/
│   └── audio/
│
├── data/
│   ├── items/
│   ├── weapons/
│   ├── buildings/
│   ├── recipes/
│   ├── enemies/
│   ├── vehicles/
│   └── regions/
│
├── scenes/
│   ├── main/
│   ├── player/
│   ├── enemies/
│   ├── bosses/
│   ├── world/
│   ├── buildings/
│   ├── vehicles/
│   ├── machines/
│   ├── items/
│   └── ui/
│
├── systems/
│   ├── combat/
│   ├── inventory/
│   ├── construction/
│   ├── crafting/
│   ├── economy/
│   ├── progression/
│   ├── persistence/
│   └── multiplayer/
│
├── localization/
│   └── translations.csv
│
└── tests/
    ├── inventory/
    ├── construction/
    ├── combat/
    ├── progression/
    └── persistence/
```

This represents the intended long-term organization. Do not generate empty implementations for all these systems at the beginning.

## **23. Scene architecture**

### **23.1 Gameplay scene**

```
Game
├── World
│   ├── GroundLayer
│   ├── TerrainLayer
│   ├── ConstructionLayer
│   ├── Objects
│   ├── ResourceNodes
│   ├── Enemies
│   └── Players
│
├── WorldController
├── ConstructionController
├── SpawnController
│
└── CanvasLayer
    ├── HUD
    ├── InventoryMenu
    ├── ConstructionMenu
    └── PauseMenu
```

### **23.2 Player scene**

```
Player (CharacterBody2D)
├── AnimatedSprite2D
├── CollisionShape2D
├── Camera2D
├── InteractionArea
├── PickupArea
├── AttackOrigin
├── Health
├── Inventory
├── Equipment
└── ActionController
```

The movement controller handles movement. The health, inventory and equipment components manage their respective state.

### **23.3 Enemy scene**

```
Slime (CharacterBody2D)
├── AnimatedSprite2D
├── CollisionShape2D
├── DetectionArea
├── AttackArea
├── Health
├── HealthBar
└── EnemyAI
```

### **23.4 Example construction scene**

```
StorageChest (StaticBody2D)
├── Sprite2D
├── CollisionShape2D
├── InteractionArea
├── StorageInventory
└── Health
```

Simple construction elements, such as walls and floors, should be represented as tiles rather than separate full scenes. Interactive objects such as doors, storage chests, machines and vehicles can use individual scenes.

This prevents the world from containing thousands of unnecessarily complex scene instances.

## **24. World implementation**

### **24.1 Tile-based world**

Use separate `TileMapLayer` nodes for ground, terrain and construction.

The visual tile maps represent the world, but game state should maintain the information needed for gameplay and persistence.

Each modified cell can contain:

| Field           | Description                                               |
| --------------- | --------------------------------------------------------- |
| Position        | Grid coordinates                                          |
| Floor ID        | Surface or underground floor                              |
| Terrain type    | Grass, soil, stone, water, etc.                           |
| Construction ID | Placed structure, if applicable                           |
| Health          | Remaining durability of destructible terrain or structure |
| Owner ID        | Owner of a player-created construction                    |
| Protected       | Whether modification is prohibited                        |

Godot's tile maps can be edited directly in the editor and changed at runtime through methods such as `set_cell()` and `erase_cell()`.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://docs.godotengine.org\&sz=32)

Godot Engine (4.6) documentation in English



### **24.2 Construction transaction**

Every placement operation must:

1. Validate the selected building definition.
2. Validate target cell occupancy.
3. Validate player permissions and distance.
4. Check inventory requirements.
5. Confirm that the placement will not violate protected-area rules.
6. Apply the world-state change.
7. Deduct the required resources exactly once.
8. Update the tile map and collision.
9. Mark the affected navigation cells as changed.
10. Emit a world-change event.

Rejected placement must not consume resources or modify the world.

### **24.3 Digging transaction**

Digging follows a similar process.

- Determine the targeted cell.
- Validate whether the terrain is diggable.
- Check the tool and interaction range.
- Apply damage to the targeted terrain.
- When terrain health reaches zero, remove or replace it.
- Generate the appropriate resource reward.
- Update the navigation grid.
- Record the change for persistence.

Underground maps use the same grid coordinates as their corresponding surface region, but have independent terrain and construction state.

### **24.4 Enemy navigation**

Because players can build and destroy walls at any moment, enemies need to respond to changes in the map.

Use grid-based pathfinding for the initial implementation.

- Solid terrain and walls mark cells as blocked.
- Removing a wall makes its cell traversable.
- Enemies recalculate paths when required.
- Enemies should not recalculate every frame.
- If no route exists, enemies can attempt to attack a destructible obstacle or return to an idle state.
- Larger bosses use appropriate collision clearances and navigation rules.

Dynamic pathfinding is one of the most important technical risks in this project. It should be tested during the first few development milestones, before expanding the number of enemies.

## **25. Data models**

Use custom Godot Resource definitions to make game content visually editable in the Inspector.

| Resource type      | Key properties                                             |
| ------------------ | ---------------------------------------------------------- |
| ItemDefinition     | ID, name, icon, description, item category, stack limit    |
| WeaponDefinition   | Damage, range, cooldown, projectile, effects               |
| ToolDefinition     | Tool type, effectiveness, supported materials              |
| BuildingDefinition | Placement size, material costs, health, collision behavior |
| EnemyDefinition    | Health, movement speed, detection range, attacks, rewards  |
| RecipeDefinition   | Required materials, resulting item, unlock requirement     |
| RegionDefinition   | ID, map scene, boss, unlock prerequisite, resources        |
| VehicleDefinition  | Base attributes, compatible components, visual scene       |
| VehicleComponent   | Component type, cost, attribute modifiers                  |
| MachineDefinition  | Supported components, inputs, outputs, processing rate     |
| BossDefinition     | Health, attack stages, rewards, region unlock              |

All identifiers should be stable and independent of display names. For example, `wooden_wall` remains the identifier regardless of whether the displayed name is English or Dutch.

A weapon can be balanced by changing its resource definition without changing the combat system.

## **26. Save system**

### **26.1 Persistent information**

Save the following information:

| Domain            | Data                                                        |
| ----------------- | ----------------------------------------------------------- |
| Player            | Appearance, inventory, equipment, coins                     |
| Progression       | Defeated bosses, unlocked regions and recipes               |
| Base              | Buildings, underground tunnels, storage containers          |
| Vehicles          | Owned vehicles, components and customization                |
| Machines          | Configuration, location and inventory                       |
| Adventure regions | Modified terrain, constructed objects, discovered treasures |
| Settings          | Language, controls, graphics and audio preferences          |

### **26.2 Illustrative save format**

```
{
  "save_version": 1,
  "player": {
    "coins": 125,
    "inventory": [
      {
        "item_id": "wood",
        "quantity": 24
      },
      {
        "item_id": "stone",
        "quantity": 18
      }
    ]
  },
  "progression": {
    "unlocked_regions": [
      "green_village"
    ],
    "defeated_bosses": []
  },
  "world_changes": {
    "personal_base": [
      {
        "floor": 0,
        "x": 12,
        "y": 8,
        "operation": "place",
        "building_id": "wooden_wall"
      }
    ]
  }
}
```

This example shows the intended structure rather than the complete save schema.

### **26.3 Save behavior**

- Save automatically when returning to the base.
- Save after defeating a boss.
- Save after significant permanent transactions.
- Save periodically during gameplay.
- Allow manual saving outside active combat.
- Write saves to Godot's `user://` directory. In the web export this is browser storage (IndexedDB), so saves are per-browser and per-device, and are lost if the player clears their browser data. Call `JavaScriptBridge.force_fs_sync()` after writing so the save is flushed.
- Offer manual export and import of a save file so progress can be moved between devices.
- Write to a temporary file before replacing the current save.
- Retain the previous successful save as a backup.
- Include a schema version to support future changes.

Save files must contain game data, not executable scripts.

## **27. Multiplayer architecture**

The project should remain compatible with future multiplayer development without implementing networking prematurely.

### **27.1 Initial architecture**

The single-player game processes player actions locally through clearly defined systems.

For example:

```
Player action
      ↓
Validate action
      ↓
Apply game-state change
      ↓
Update visuals and interface
```

Later, multiplayer moves the validation and authoritative state changes to the host or server.

### **27.2 Future network architecture**

```
Player client
      ↓
Action request
      ↓
Authoritative host/server
      ↓
Validate permissions and game rules
      ↓
Update authoritative game state
      ↓
Synchronize affected clients
```

The server is responsible for:

- Health and damage.
- Inventory balances.
- Resource gathering.
- Construction placement.
- Enemy behavior.
- Boss completion.
- Currency and rewards.
- Progression.

Clients must not be trusted to award themselves items, modify protected tiles or claim that a boss has been defeated.

### **27.3 Synchronization strategy**

| Data               | Synchronization approach                     |
| ------------------ | -------------------------------------------- |
| Player movement    | Frequent position updates with interpolation |
| Attacks            | Validated action messages                    |
| Health             | Authoritative state updates                  |
| Building placement | Reliable cell or object updates              |
| Digging            | Reliable terrain modification updates        |
| Inventory          | Authoritative transactional updates          |
| Enemy behavior     | Simulated by the host                        |
| Progression        | Validated completion events                  |

The initial multiplayer milestone should support two players on the same local network using Godot's multiplayer networking capabilities. ENet provides a networking implementation suitable for native desktop clients.&#x20;

[image](https://www.google.com/s2/favicons?domain=https://docs.godotengine.org\&sz=32)

Godot Engine (stable) documentation in English



Internet play will require further work on connectivity, authentication, synchronization, validation and child safety.

### **27.4 Multiplayer limitation**

A single-player architecture cannot be assumed to become multiplayer simply by adding network messages. Mutable worlds, shared inventory actions and enemy AI create synchronization challenges.

The purpose of the initial separation between action validation and visual presentation is to reduce future rework, not eliminate it.
