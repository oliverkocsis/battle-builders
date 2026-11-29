# Development Roadmap

Version strategy from V0.1 to V1.0, the first playable version's scope, the initial development backlog and the subsequent development phases.

> For building V0.1 right now, use **[V0.1 Build Brief](V01-BUILD-BRIEF.md)** instead — it is self-contained.

[← Documentation index](README.md)

---

## **28. Development strategy**

The full game described above is ambitious, even with AI-assisted development. It combines a sandbox construction game, action RPG, vehicle designer and multiplayer game.

Development should therefore proceed through increasingly sophisticated playable versions. Each version must remain functional and enjoyable before the next major system is introduced.

| Version | Objective                | Expected experience                                             |
| ------- | ------------------------ | --------------------------------------------------------------- |
| V0.1    | Technical prototype      | Move around and interact with a small world.                    |
| V0.2    | Sandbox prototype        | Collect materials, dig and build freely.                        |
| V0.3    | Combat prototype         | Fight monsters and use construction for protection.             |
| V0.4    | First complete adventure | Explore, collect resources and defeat the first boss.           |
| V0.5    | Personal base            | Build, store resources, craft and purchase equipment.           |
| V0.6    | Campaign                 | Explore multiple regions and unlock new content.                |
| V0.7    | Machines and vehicles    | Design, construct and operate modular equipment.                |
| V0.8    | Cooperative multiplayer  | Explore and defeat monsters together.                           |
| V0.9    | Competitive multiplayer  | Fight other players in construction-enabled arenas.             |
| V1.0    | Complete game            | Five regions, permanent base, bosses, vehicles and multiplayer. |

These versions are development milestones, not delivery commitments.

## **29. First playable version**

The first playable version should demonstrate what makes Battle Builders different from other games.

### **29.1 Scope**

The player enters a small village surrounded by trees, rocks and monsters.

They collect wood and stone, build protective walls, discover treasure and eventually defeat the Slime King.

| Feature   | Included                                      |
| --------- | --------------------------------------------- |
| World     | One small village map                         |
| Character | One playable character                        |
| Movement  | Eight-directional movement                    |
| Camera    | Smooth top-down camera                        |
| Resources | Wood, stone and soil                          |
| Tools     | Axe, pickaxe and shovel                       |
| Weapon    | Wooden hammer                                 |
| Building  | Wooden walls, stone walls and floors          |
| Digging   | Remove selected terrain and collect materials |
| Enemy     | Slime                                         |
| Boss      | Slime King                                    |
| Inventory | Basic material storage and toolbar            |
| Interface | Health, resources and current objective       |
| Victory   | Defeat the Slime King                         |
| Defeat    | Respawn and retry                             |
| Saving    | Local inventory, terrain and progress         |

### **29.2 Explicitly excluded**

The following features must not be included in the first playable version:

- Multiplayer.
- Vehicles and machines.
- Multiple adventure regions.
- Character customization.
- Advanced crafting.
- Complex economy.
- Procedurally generated worlds.
- Underground floors.
- Large permanent bases.
- Special abilities.
- Advanced lighting and animation.
- Online accounts.
- Native desktop and app-store builds.

The initial digging implementation modifies terrain on the current map. Underground exploration will follow once that mechanic works reliably.

### **29.3 First level layout**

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

The player is free to explore the map in any order. The boss area is accessible from the beginning, but the player is encouraged to collect resources and prepare first.

### **29.4 First boss configuration**

| Property              | Initial value         |
| --------------------- | --------------------- |
| Health                | 300                   |
| Movement speed        | 65 pixels/second      |
| Basic attack damage   | 15                    |
| Ground attack damage  | 25                    |
| Ground attack warning | 1.2 seconds           |
| Basic attack cooldown | 2 seconds             |
| Summoned slimes       | 2 per summoning event |
| Victory reward        | 150 coins             |

These parameters should be configurable through the Inspector.

The Slime King should have two simple attacks and the ability to summon smaller slimes. More sophisticated behavior can be introduced after playtesting.

## **30. Initial development backlog**

Each task should be small enough to implement, understand, test and modify independently.

| ID     | Development task               | Expected result                               | Dependency         |
| ------ | ------------------------------ | --------------------------------------------- | ------------------ |
| BB-001 | Initialize Godot project       | Working project and repository                | None               |
| BB-001a| Configure web export           | Game runs in a desktop and tablet browser     | BB-001             |
| BB-001b| Set up GitHub Pages deployment | Pushing to the main branch publishes a playable URL | BB-001a      |
| BB-001c| Implement touch controls       | Game fully playable on a tablet by touch      | BB-004             |
| BB-002 | Create initial tile set        | Grass, soil, stone and paths                  | BB-001             |
| BB-003 | Create test world              | Small editable map                            | BB-002             |
| BB-004 | Implement player movement      | Character moves in eight directions           | BB-003             |
| BB-005 | Implement camera               | Camera follows player                         | BB-004             |
| BB-006 | Implement collisions           | Player cannot walk through walls and rocks    | BB-004             |
| BB-007 | Import and animate character   | Idle and walking animations                   | BB-004             |
| BB-008 | Create resource definitions    | Wood, stone and soil                          | BB-001             |
| BB-009 | Implement resource objects     | Trees and rocks provide materials             | BB-008             |
| BB-010 | Implement inventory            | Collect and store materials                   | BB-009             |
| BB-011 | Create resource HUD            | Display collected materials                   | BB-010             |
| BB-012 | Implement targeting            | Highlight the selected world cell             | BB-004             |
| BB-013 | Implement building preview     | Preview valid and invalid placements          | BB-012             |
| BB-014 | Implement wall placement       | Consume materials and place walls             | BB-010, BB-013     |
| BB-015 | Implement building removal     | Remove existing walls                         | BB-014             |
| BB-016 | Implement digging              | Remove diggable terrain and collect materials | BB-012, BB-010     |
| BB-017 | Implement quick-access toolbar | Select tools and building materials           | BB-010             |
| BB-018 | Implement health               | Damage, healing and defeat                    | BB-004             |
| BB-019 | Implement basic attacks        | Player can use a hammer                       | BB-018             |
| BB-020 | Create slime enemy             | Enemy detects and attacks player              | BB-018             |
| BB-021 | Implement dynamic pathfinding  | Slime navigates around constructed walls      | BB-014, BB-020     |
| BB-022 | Implement monster rewards      | Defeated enemies provide coins or materials   | BB-020             |
| BB-023 | Implement treasure chests      | Open chests and receive rewards               | BB-010             |
| BB-024 | Create Slime King              | Basic boss with multiple attacks              | BB-020             |
| BB-025 | Implement victory condition    | Defeat boss and complete level                | BB-024             |
| BB-026 | Implement respawning           | Retry after defeat                            | BB-018             |
| BB-027 | Implement save and load        | Preserve inventory, world and progression     | BB-025             |
| BB-028 | Create main menu               | Start, continue and exit                      | BB-027             |
| BB-029 | Add sounds and effects         | Provide gameplay feedback                     | Core mechanics     |
| BB-030 | Playtest and balance           | First complete playable adventure             | All previous tasks |

This backlog covers the first complete adventure, not the entire game.

## **31. Subsequent development phases**

### **Phase 2 – Personal base**

Introduce the permanent home location and meaningful progression between adventures.

| Feature                 | Development objective                  |
| ----------------------- | -------------------------------------- |
| Separate base map       | Create a permanent construction area   |
| Region transitions      | Travel between base and adventure maps |
| Storage containers      | Move resources between inventories     |
| Crafting                | Create equipment from recipes          |
| Shop                    | Purchase and sell items using coins    |
| Equipment               | Select and upgrade tools and weapons   |
| Persistent construction | Save and restore buildings             |
| Underground floors      | Construct stairs and excavate tunnels  |

### **Phase 3 – Campaign and additional content**

Introduce the remaining adventure regions.

| Feature            | Development objective                                       |
| ------------------ | ----------------------------------------------------------- |
| World map          | Display unlocked and locked regions                         |
| Region progression | Unlock new areas by defeating bosses                        |
| New materials      | Introduce iron, mechanical parts and crystals               |
| Enemy variety      | Introduce different combat behaviors                        |
| Boss framework     | Support reusable multi-stage boss logic                     |
| Additional bosses  | Implement the Tree Monster, Scrap Robot and Crystal Monster |
| Stone Bear         | Implement the final campaign boss                           |
| Additional recipes | Expand construction and equipment possibilities             |

### **Phase 4 – Machines and vehicles**

Introduce modular design and mechanical equipment.

| Feature             | Development objective                         |
| ------------------- | --------------------------------------------- |
| Vehicle controller  | Enter, drive and exit vehicles                |
| Vehicle inventory   | Carry additional resources                    |
| Vehicle definitions | Create configurable vehicle types             |
| Garage              | Assemble compatible components                |
| Workshop            | Construct machines                            |
| Machine operation   | Consume inputs and produce outputs            |
| Automatic mining    | Gather materials using machines               |
| Customization       | Change components, appearance and performance |

### **Phase 5 – Cooperative multiplayer**

Begin with two players on a local network.

| Feature                | Development objective                      |
| ---------------------- | ------------------------------------------ |
| Session management     | Host and join a private game               |
| Player synchronization | See other players move and interact        |
| Shared terrain         | Synchronize building and digging           |
| Shared combat          | Synchronize enemies, attacks and health    |
| Resource transactions  | Prevent duplicate collection               |
| Cooperative bosses     | Scale boss difficulty                      |
| Revival                | Allow teammates to revive defeated players |
| Personal rewards       | Save each player's earned progression      |
| Permissions            | Control who can modify personal bases      |

### **Phase 6 – Competitive multiplayer**

Introduce dedicated battle arenas.

| Feature                  | Development objective                       |
| ------------------------ | ------------------------------------------- |
| Arena loading            | Start independent temporary maps            |
| Team management          | Assign players to teams                     |
| Match state              | Waiting, active, finished and results       |
| Equal starting equipment | Ensure fair competition                     |
| Arena construction       | Build and dig during matches                |
| Game modes               | Implement Battle Builders and Treasure Hunt |
| Match rewards            | Award coins and cosmetic rewards            |
| Arena reset              | Restore the original environment            |

Public matchmaking is outside this phase.
