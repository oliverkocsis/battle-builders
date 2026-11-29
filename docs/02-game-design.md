# Game Design Specification

Design principles, resolved design decisions, gameplay loops, and the full rule set for the world, character, resources, building, combat, base, machines, economy, progression and multiplayer. This is the design reference for the **complete** game — most of it is beyond the first playable version.

[← Documentation index](README.md)

---

## **4. Design principles**

These principles guide all future design and development decisions.

| Principle              | Requirement                                                                        |
| ---------------------- | ---------------------------------------------------------------------------------- |
| Creative freedom       | Players can change the world by building, digging and destroying eligible objects. |
| Meaningful exploration | Exploring should regularly lead to useful discoveries, surprises or rewards.       |
| Creative combat        | Players can overcome enemies using construction, terrain, equipment and teamwork.  |
| Continuous progression | Playing regularly unlocks new content, materials and abilities.                    |
| Cooperative gameplay   | Friends can explore, build and fight powerful monsters together.                   |
| Fair competition       | Players cannot purchase advantages using real money.                               |
| Child-friendly         | No blood, graphic violence, inappropriate language or mature themes.               |
| Experimentation        | Players can solve challenges in different ways using the available game mechanics. |
| Accessibility          | Basic controls and mechanics should be understandable without extensive tutorials. |

The distinctive feature of Battle Builders is **combat in a world that players can actively modify**. Building and digging should provide tactical advantages during adventures and battles, rather than being purely decorative activities.

## **5. Final design decisions**

The following decisions resolve the remaining ambiguities in the original concept.

| Design decision         | Selected approach                                                | Reason                                                                       |
| ----------------------- | ---------------------------------------------------------------- | ---------------------------------------------------------------------------- |
| Camera                  | Top-down, three-quarter perspective                              | Matches Brawl Stars while keeping 2D development manageable.                 |
| World geometry          | Square tile grid                                                 | Makes building, digging and destruction straightforward.                     |
| Movement                | Free eight-directional movement                                  | More natural than moving between individual grid cells.                      |
| World structure         | Permanent personal base with separate adventure regions          | Allows exploration without requiring one enormous open world.                |
| World generation        | Hand-designed maps initially                                     | Easier to design, test and visually edit in Godot.                           |
| Underground exploration | Separate underground floors connected by entrances and stairs    | Enables digging while maintaining the top-down perspective.                  |
| Primary gameplay        | Explore, collect, build, fight and upgrade                       | Preserves the combination of activities the designers want.                      |
| Construction            | Tile-based building combined with placeable objects              | Supports both simple walls and complex machines.                             |
| Combat                  | Real-time action combat                                          | Matches the Brawl Stars inspiration.                                         |
| Multiplayer             | Single-player first, followed by cooperative multiplayer and PvP | Limits initial technical complexity without abandoning the multiplayer goal. |
| Progression             | Boss-based regional unlocking                                    | Directly follows the designers' answer.                                          |
| Economy                 | Earnable coins and collectible materials                         | Creates progression without real-money purchases.                            |
| Failure                 | Respawn at a safe location                                       | Avoids excessive frustration and permanent losses.                           |
| Visual style            | Colorful, rounded cartoon graphics                               | Matches the designers' character preference and intended audience.           |
| Art implementation      | Existing assets initially, custom graphics later                 | Allows development before the artwork is finalized.                          |
| Platform                | Web browser first, hosted on GitHub Pages                        | Playable instantly on a tablet or any computer without installation.         |
| Input                   | Touch controls and keyboard-and-mouse, both supported            | Tablet play requires touch; desktop input keeps development and testing easy.|

These are proposed design decisions that can be changed through playtesting. In particular, the underground mechanics, construction rules and combat balance should be validated early.

## **6. Core gameplay loops**

Battle Builders contains four interconnected gameplay loops.

### **6.1 Adventure loop**

The main gameplay loop:

```
Prepare at base
       ↓
Choose an adventure region
       ↓
Explore and collect resources
       ↓
Build, dig and fight monsters
       ↓
Discover treasures or defeat a boss
       ↓
Return to base
       ↓
Buy, build and improve equipment
       ↓
Start a new adventure
```

An adventure should typically last between 10 and 20 minutes in the developed game. Shorter expeditions are also possible.

### **6.2 Building loop**

```
Collect materials
       ↓
Choose what to build
       ↓
Place blocks and objects
       ↓
Experiment with the construction
       ↓
Improve or expand it
```

Players should be able to spend time building without being forced to fight monsters.

### **6.3 Progression loop**

```
Explore a region
       ↓
Find new materials and equipment
       ↓
Prepare for the boss
       ↓
Defeat the boss
       ↓
Unlock the next region
       ↓
Discover new gameplay possibilities
```

Each new region should introduce at least one meaningful gameplay mechanic, rather than simply increasing enemy health and damage.

### **6.4 Competitive loop**

```
Choose an arena
       ↓
Select equipment
       ↓
Compete against other players
       ↓
Build and modify the battlefield
       ↓
Complete the match
       ↓
Earn rewards
```

Competitive gameplay is separate from the main adventure progression. Players do not need to defeat other players to unlock adventure regions.

## **7. Game world**

### **7.1 World structure**

The game consists of three types of locations.

| Location type    | Purpose                                                  | Persistence            |
| ---------------- | -------------------------------------------------------- | ---------------------- |
| Personal base    | Building, storage, crafting, shopping and vehicle design | Permanent              |
| Adventure region | Exploration, resource gathering, quests and boss fights  | Mostly permanent       |
| Battle arena     | Competitive matches and special challenges               | Reset after each match |

The personal base acts as the player's home and the central location from which adventures begin.

A world map allows players to travel between unlocked regions.

```
                 PERSONAL BASE
                       |
                  WORLD MAP
                       |
             Level 1: Green Village
                       |
               Level 2: Wild Forest
                       |
              Level 3: Abandoned City
                       |
               Level 4: Deep Caves
                       |
             Level 5: Stone Mountains

        BATTLE ARENAS (separate game mode)
```

### **7.2 World grid**

Each region consists of square tiles.

Initial technical settings:

| Property               | Initial value                 |
| ---------------------- | ----------------------------- |
| Tile size              | 32 × 32 pixels                |
| Personal base          | 48 × 48 tiles                 |
| First adventure region | 64 × 64 tiles                 |
| Subsequent regions     | 64 × 64 to 128 × 128 tiles    |
| Underground floors     | Separate tile maps            |
| Movement               | Continuous, eight-directional |
| Construction           | Snapped to the tile grid      |

These dimensions are starting values, not fixed limits.

### **7.3 World layers**

Each map contains several independent layers.

| Layer        | Contents                                    |
| ------------ | ------------------------------------------- |
| Ground       | Grass, soil, roads, sand, stone             |
| Terrain      | Trees, rocks, hills, natural obstacles      |
| Construction | Walls, floors, fences and structures        |
| Objects      | Chests, machines, furniture, vehicles       |
| Characters   | Players, monsters and friendly NPCs         |
| Effects      | Dust, projectiles, particles and animations |

Separating these layers allows the player to modify buildings and terrain without affecting unrelated elements.

### **7.4 Digging and underground exploration**

Digging needs special consideration because the game uses a top-down perspective rather than Terraria's side-view perspective.

The game supports three types of digging:

| Type                  | Behavior                                                                                   |
| --------------------- | ------------------------------------------------------------------------------------------ |
| Excavation            | Remove soil, rocks and other diggable terrain to uncover materials or buried objects.      |
| Tunnel construction   | Enter an underground floor and excavate passages horizontally through the tile grid.       |
| Underground entrances | Build or discover stairs, ladders and shafts connecting the surface to underground floors. |

The player sees only the current floor. When entering a tunnel, the game transitions to the underground map.

For example, the player can build a house on the surface, construct stairs inside it, and excavate a secret underground base below.

This preserves the digging experience without introducing technically complex 3D terrain.

### **7.5 World persistence**

Changes to the personal base and adventure regions are saved.

- Player-built structures remain in place.
- Excavated tunnels remain open.
- Opened treasure chests cannot be collected repeatedly.
- Defeated ordinary monsters and selected natural resources can regenerate between expeditions.
- Bosses can be challenged again without removing previously unlocked progress.
- Battle arenas reset after every match.

Critical entrances, spawn areas and progression-related objects cannot be permanently destroyed.

## **8. Player character**

### **8.1 Appearance**

The player is a friendly, cartoon-style human character.

Visual characteristics:

- Rounded shapes and exaggerated proportions.
- Large, expressive facial features.
- Simple, colorful clothing.
- Recognizable silhouette.
- Playful movement and combat animations.
- Original character artwork rather than copied Peppa Pig assets.

### **8.2 Character customization**

Players can unlock and modify:

- Hairstyles and facial features.
- Clothing and colors.
- Hats and accessories.
- Backpacks.
- Equipment.
- Cosmetic effects.

Cosmetic items do not provide competitive advantages.

### **8.3 Movement and abilities**

| Ability         | Description                                       |
| --------------- | ------------------------------------------------- |
| Walk            | Move freely in eight directions.                  |
| Sprint          | Move faster for a limited duration.               |
| Dodge           | Quickly move a short distance to avoid an attack. |
| Attack          | Use the currently selected weapon.                |
| Dig             | Remove suitable terrain using a tool.             |
| Build           | Place blocks and constructed objects.             |
| Interact        | Open chests, doors, shops and machines.           |
| Collect         | Pick up nearby materials and items.               |
| Drive           | Enter, control and exit vehicles.                 |
| Special ability | Activate an equipped special power.               |

The first prototype requires only movement, attacking, collecting, digging and building.

### **8.4 Initial character attributes**

These values are provisional balancing parameters and should be editable through the Godot Inspector.

| Attribute                  | Initial value     |
| -------------------------- | ----------------- |
| Maximum health             | 100               |
| Movement speed             | 150 pixels/second |
| Sprint speed               | 225 pixels/second |
| Maximum stamina            | 100               |
| Sprint stamina consumption | 20/second         |
| Stamina recovery           | 15/second         |
| Dodge cooldown             | 3 seconds         |
| Basic attack damage        | 15                |
| Attack cooldown            | 0.6 seconds       |
| Interaction range          | 64 pixels         |
| Construction range         | 96 pixels         |
| Inventory slots            | 24                |
| Starting coins             | 0                 |

Hunger, thirst and realistic survival mechanics are excluded. They would distract from exploration, creativity and combat.

## **9. Resources and inventory**

### **9.1 Materials**

Materials are used to construct buildings, craft equipment and assemble machines.

| Material             | Source                                   | Main purpose                        |
| -------------------- | ---------------------------------------- | ----------------------------------- |
| Wood                 | Trees and wooden objects                 | Basic buildings and tools           |
| Stone                | Rocks and underground terrain            | Walls, tools and defenses           |
| Soil                 | Digging                                  | Terrain modification                |
| Iron                 | Underground deposits and scrap           | Advanced equipment and machines     |
| Mechanical parts     | Robots, vehicles and abandoned machinery | Machines and vehicles               |
| Crystals             | Deep caves and rare deposits             | Special equipment and abilities     |
| Stone bear fragments | Stone bear boss                          | Legendary equipment and decorations |

Wood, stone and soil are available from the beginning. Additional resources become available as new regions are unlocked.

### **9.2 Inventory rules**

- Materials stack up to 99 units per slot.
- Tools, weapons and unique equipment occupy individual slots.
- Resources are collected deliberately: the player stands next to a collectable object and presses Interact. Nothing is picked up just by walking past.
- Full inventories prevent additional collection and display a clear message.
- Players can transfer items to storage containers at their base.
- Coins are tracked separately and do not occupy inventory space.
- The player has a six-slot quick-access toolbar.

### **9.3 Equipment**

| Category            | Examples                                    |
| ------------------- | ------------------------------------------- |
| Gathering tools     | Axe, pickaxe, shovel, drill                 |
| Weapons             | Hammer, energy blaster, snowball launcher   |
| Defensive equipment | Shields and protective clothing             |
| Utility items       | Healing kits, temporary speed boosts        |
| Special abilities   | Shockwave, protective bubble, rapid digging |
| Construction items  | Walls, floors, doors, traps                 |

Combat equipment should feel playful and fictional rather than realistic or graphic.

## **10. Building system**

Building is a central mechanic available in the base, adventure regions and battle arenas.

### **10.1 Construction process**

1. Select building mode.
2. Choose a material or construction object.
3. Preview its placement on the grid.
4. Rotate it if applicable.
5. Confirm placement.
6. Deduct the required materials.
7. Update the world, collision and enemy navigation.

The placement preview is green when construction is allowed and red when it is not.

### **10.2 Initial construction catalog**

| Construction   | Cost               | Purpose                            |
| -------------- | ------------------ | ---------------------------------- |
| Wooden floor   | 1 wood             | Create paths and floors            |
| Wooden wall    | 2 wood             | Block movement and attacks         |
| Stone wall     | 3 stone            | Stronger defensive wall            |
| Door           | 4 wood             | Provide access through walls       |
| Bridge segment | 3 wood             | Cross small water obstacles        |
| Storage chest  | 6 wood             | Store resources                    |
| Workbench      | 8 wood + 4 stone   | Craft equipment                    |
| Stairs         | 6 wood + 4 stone   | Connect underground floors         |
| Trap           | 4 wood + 2 stone   | Temporarily damage or slow enemies |
| Garage         | 20 wood + 10 stone | Construct and modify vehicles      |

### **10.3 Construction rules**

Players can build and dig throughout the world, including during combat, subject to the following rules:

- Construction requires sufficient materials.
- Blocks cannot overlap characters or existing incompatible objects.
- Objects must be placed within the player's construction range.
- Critical entrances, protected spawn points and boss-related objects cannot be blocked.
- Walls block movement and eligible projectiles.
- Buildings have their own health and can take damage.
- Player-owned constructions can be dismantled to recover materials.
- Construction cannot permanently trap another player.
- The personal base is protected from unauthorized destruction by other players.

In battle arenas, construction resources are limited and provided equally to competing players.

### **10.4 Structural simulation**

The game will not simulate realistic structural mechanics.

Buildings do not collapse based on weight, gravity or structural calculations. Blocks and constructed objects simply occupy valid cells and have configurable health.

This keeps construction predictable and manageable for a 2D game.

## **11. Combat system**

### **11.1 Combat mechanics**

Combat is real-time, with movement and aiming controlled independently.

Players can move in one direction while attacking in another, similar to Brawl Stars.

There are four ways to overcome enemies:

| Combat method             | Description                                          |
| ------------------------- | ---------------------------------------------------- |
| Direct attacks            | Use melee or ranged equipment.                       |
| Defensive construction    | Build walls, barriers and protective structures.     |
| Environmental interaction | Dig passages, remove obstacles and use the terrain.  |
| Special abilities         | Activate powers with specific effects and cooldowns. |

Construction should be fast enough to use during battles. The player should not need to open a complicated menu to place a defensive wall.

### **11.2 Damage and health**

- Attacks reduce the target's health.
- Characters briefly flash when taking damage.
- Health bars indicate remaining health.
- Monsters disappear in a playful animation when defeated.
- Damage numbers can appear above targets.
- No blood, gore or realistic injury effects.
- Friendly fire is disabled in cooperative gameplay.

### **11.3 Initial weapons**

| Weapon           | Damage | Cooldown | Behavior                  |
| ---------------- | ------ | -------- | ------------------------- |
| Wooden hammer    | 15     | 0.6 sec  | Short-range attack        |
| Stone hammer     | 25     | 0.8 sec  | Stronger melee attack     |
| Energy blaster   | 12     | 0.4 sec  | Ranged projectile         |
| Crystal launcher | 35     | 1.5 sec  | Slow, powerful projectile |

The initial prototype requires only the wooden hammer. The other weapons are future content.

### **11.4 Ordinary monsters**

Each monster should have a recognizable behavior that encourages a different strategy.

| Monster          | Behavior                                    | How to defeat it                           |
| ---------------- | ------------------------------------------- | ------------------------------------------ |
| Slime            | Moves slowly toward the player              | Move around it and attack                  |
| Rockling         | Small stone creature with strong protection | Use repeated attacks or stronger equipment |
| Wild mushroom    | Launches slow projectiles                   | Dodge attacks and approach                 |
| Cave crawler     | Moves quickly through tunnels               | Build barriers or use traps                |
| Scrap robot      | Fires energy projectiles                    | Use walls for cover                        |
| Crystal creature | Temporarily protects itself with a shield   | Wait for the shield to disappear           |

Enemies should interact with constructed obstacles. Some will navigate around them, while others can damage destructible walls.

### **11.5 Boss battles**

Every region has one major boss.

Boss battles should combine:

- Recognizable attack patterns.
- Opportunities to avoid incoming attacks.
- Weaknesses the player can discover.
- Opportunities to use construction and terrain.
- Multiple stages as the boss loses health.
- A meaningful reward upon completion.

Major attacks should have visible warnings, giving players time to react.

### **11.6 The Stone Bear**

The Stone Bear is the game's signature boss and the final boss of the initial five-region campaign.

**Appearance:** A giant bear made from rounded rocks, with glowing crystals between its stone body parts. It should look powerful and slightly funny rather than frightening.

| Ability          | Behavior                           | Possible player response                       |
| ---------------- | ---------------------------------- | ---------------------------------------------- |
| Ground stomp     | Creates a circular shockwave       | Move outside the marked area                   |
| Stone charge     | Runs toward a selected target      | Dodge or redirect its movement                 |
| Rock throw       | Throws large stones toward players | Move or construct protective walls             |
| Summon rocklings | Creates small stone monsters       | Fight together and use traps                   |
| Crystal shield   | Temporarily blocks damage          | Wait for an opening or destroy nearby crystals |

Proposed battle stages:

| Stage | Remaining health | Behavior                                     |
| ----- | ---------------- | -------------------------------------------- |
| 1     | 100–70%          | Basic attacks and slow movement              |
| 2     | 70–30%           | Faster attacks and summoned rocklings        |
| 3     | 30–0%            | More frequent attacks and crystal protection |

Players can defeat the bear through direct combat, teamwork or clever use of the construction mechanics.

The fight should not require one exact solution.

### **11.7 Player defeat**

When a player's health reaches zero:

- In single-player, the player respawns at their base or the region's latest activated checkpoint.
- In cooperative play, the player becomes temporarily inactive and can be revived by a teammate.
- If the entire team is defeated, the expedition ends and players return to base.
- Previously collected materials, purchased equipment and permanent progression are retained.
- Uncompleted boss battles restart.

There is no permanent character death.

## **12. Personal base**

The personal base is the player's permanent creative space.

It combines building, inventory management, crafting, purchasing equipment and preparation for adventures.

### **12.1 Base development**

The player starts with an empty plot containing a small shelter and basic storage.

Over time, the player can construct:

| Facility          | Purpose                                       |
| ----------------- | --------------------------------------------- |
| House             | Personal living space and decorations         |
| Warehouse         | Material and item storage                     |
| Workbench         | Tools and basic equipment                     |
| Workshop          | Machines and advanced equipment               |
| Garage            | Vehicle construction and customization        |
| Training area     | Test weapons and special abilities            |
| Watchtower        | Decorative and defensive construction         |
| Underground rooms | Additional building space and secret passages |
| Trophy room       | Display boss rewards and rare discoveries     |

Players may arrange these facilities however they like.

The base can become a house, a castle, a large workshop or an underground fortress.

### **12.2 Base rules**

- Construction remains saved between sessions.
- Players can rearrange or remove their constructions.
- The base is a safe environment by default.
- Players can invite friends to visit.
- The owner controls whether visitors can build or remove objects.
- Optional defensive challenges can be introduced later, but surprise monster attacks should not destroy players' creations.

## **13. Machines and vehicles**

The ability to design machines and vehicles comes directly from the designers' answers and should become a substantial feature of the game.

However, unrestricted physical engineering simulation would add considerable complexity. The selected approach is modular assembly using interchangeable parts.

### **13.1 Machine design**

Players construct machines by combining compatible components.

| Component         | Purpose                              |
| ----------------- | ------------------------------------ |
| Frame             | Provides the machine's structure     |
| Motor             | Provides movement or operating power |
| Energy source     | Powers the machine                   |
| Tool              | Performs a specific activity         |
| Storage container | Stores collected materials           |
| Controller        | Determines basic machine behavior    |

Possible machines:

- Automatic mining drill.
- Resource collector.
- Material processing machine.
- Defensive turret.
- Material transportation machine.

Machines can automate activities but should require materials, energy and sensible placement.

### **13.2 Vehicle design**

Players assemble vehicles inside their garage.

| Component          | Examples                                      |
| ------------------ | --------------------------------------------- |
| Chassis            | Small, medium, heavy                          |
| Engine             | Standard, fast, powerful                      |
| Wheels             | Road, off-road, heavy-duty                    |
| Body               | Car, truck, buggy                             |
| Utility attachment | Drill, storage compartment, protective shield |
| Decoration         | Colors, patterns, accessories                 |

Component choices affect vehicle statistics.

| Attribute          | Effect                                    |
| ------------------ | ----------------------------------------- |
| Speed              | Maximum driving speed                     |
| Acceleration       | How quickly the vehicle gains speed       |
| Durability         | How much damage it can withstand          |
| Storage            | How many additional items it can carry    |
| Terrain capability | Which terrain types it can cross          |
| Utility            | Special activity performed by the vehicle |

For example, a player can design a fast exploration buggy or a slower mining truck with a drill and large storage compartment.

### **13.3 Implementation approach**

Initially, vehicles are predefined types with configurable properties.

Modular assembly is introduced later by selecting components through a garage interface. Free-form construction with realistic suspension, mechanical connections and physics is outside the initial scope.

This still allows meaningful vehicle design while keeping the mechanics understandable for the designers.

## **14. Game economy**

Battle Builders uses two types of economic resources:

- **Materials:** Used for crafting, building and machine construction.
- **Coins:** Used for purchasing equipment, unlocking recipes and buying decorative items.

There is no premium currency.

### **14.1 Earning coins**

| Activity                         | Proposed reward     |
| -------------------------------- | ------------------- |
| Defeat a small monster           | 2–5 coins           |
| Discover a common treasure chest | 15–30 coins         |
| Discover a rare treasure chest   | 50–100 coins        |
| Complete a simple mission        | 20–50 coins         |
| Complete a difficult mission     | 75–150 coins        |
| Defeat a regional boss           | 150–500 coins       |
| Sell surplus materials           | Depends on material |
| Complete an arena match          | 20–80 coins         |

### **14.2 Spending coins**

| Purchase                 | Proposed price |
| ------------------------ | -------------- |
| Basic tool upgrade       | 50 coins       |
| New clothing item        | 75 coins       |
| Advanced weapon          | 150 coins      |
| New character appearance | 200 coins      |
| Basic vehicle            | 300 coins      |
| Machine blueprint        | 400 coins      |
| Advanced vehicle         | 750 coins      |
| Rare decorative item     | 1,000 coins    |

All prices are preliminary.

### **14.3 Fair economy rules**

- No real-money purchases.
- No advertisements.
- No paid advantages.
- No paid loot boxes.
- No requirement to log in every day.
- No artificial waiting periods that players can pay to skip.
- Repeated play should remain enjoyable without excessive grinding.

Progression should primarily come from playing and discovering things, rather than accumulating currency through repetitive tasks.

## **15. Progression and content unlocking**

The campaign contains five regions. Each introduces new content and gameplay possibilities.

| Region          | New mechanic                                   | Boss            | Unlocks                                           |
| --------------- | ---------------------------------------------- | --------------- | ------------------------------------------------- |
| Green Village   | Basic movement, gathering, building and combat | Slime King      | New tools and wooden constructions                |
| Wild Forest     | Exploration, traps and tougher enemies         | Walking Tree    | Advanced construction and stone equipment         |
| Abandoned City  | Vehicles, metal resources and machines         | Scrap Robot     | Garage, vehicle construction and mechanical parts |
| Deep Caves      | Underground exploration and rare resources     | Crystal Monster | Crystals and special abilities                    |
| Stone Mountains | Combined combat, construction and teamwork     | Stone Bear      | Legendary items and endgame challenges            |

### **15.1 Unlocking rules**

A region is unlocked by defeating the boss of the preceding region.

- Purchasing items cannot bypass a boss.
- Competitive victories are not required.
- Players can revisit previously unlocked regions.
- New regions unlock additional materials and recipes.
- Existing equipment remains useful but can be improved.
- Players can complete the entire campaign individually or cooperatively.

### **15.2 Endgame**

After defeating the Stone Bear, players can continue with:

- Expanding their personal base.
- Designing advanced machines and vehicles.
- Discovering rare materials.
- Replaying bosses with optional increased difficulty.
- Completing special construction challenges.
- Competing in battle arenas.
- Exploring future additional regions.

New regions and bosses can be added without redesigning the main progression system.

## **16. Multiplayer**

Multiplayer is an important part of the final vision but will not be implemented in the first prototype.

### **16.1 Cooperative adventures**

| Property        | Requirement                                                       |
| --------------- | ----------------------------------------------------------------- |
| Players         | 2–4                                                               |
| Objective       | Explore, build and defeat monsters together                       |
| Construction    | Shared within the adventure session                               |
| Friendly fire   | Disabled                                                          |
| Rewards         | Each participating player receives rewards                        |
| Boss difficulty | Scales with the number of players                                 |
| Player revival  | Teammates can revive defeated players                             |
| Progression     | Players unlock eligible regions after defeating the required boss |

Players can visit a friend's unlocked regions, but defeating a later boss does not bypass missing prerequisites in their personal campaign.

### **16.2 Competitive arenas**

Possible game modes:

| Mode            | Objective                                                       |
| --------------- | --------------------------------------------------------------- |
| Battle Builders | Build defenses and defeat the opposing team.                    |
| Treasure Hunt   | Collect more treasure than the opposing team.                   |
| Base Defense    | Protect your team's base while attacking the other team's base. |
| Monster Rush    | Compete to defeat the most monsters within a time limit.        |

Initial competitive rules:

- Two teams of up to three players.
- Separate arenas from the permanent adventure world.
- Equal starting construction resources.
- Standardized equipment statistics for fair matches.
- Temporary structures reset after each match.
- No permanent losses from defeat.
- No attacks against another player's personal base.

### **16.3 Child safety and social features**

The initial multiplayer release should be designed for playing with known friends and family.

- Private, invitation-based sessions.
- No public matchmaking initially.
- No open text or voice chat.
- No sharing of personal information.
- No public player profiles.
- No account registration required for local-network play.
- Hosts can remove unwanted participants.

Public online multiplayer would require a separate security, privacy and moderation design before release.
