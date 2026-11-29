# Quality Assurance

Functional acceptance criteria, technical testing approach and performance targets.

[← Documentation index](README.md)

---

## **32. Functional acceptance criteria**

These criteria determine whether the first playable version is ready.

| System           | Acceptance criterion                                                                             |
| ---------------- | ------------------------------------------------------------------------------------------------ |
| Movement         | Player moves smoothly in eight directions without passing through solid objects.                 |
| Camera           | Camera follows the player and stays within the map boundaries.                                   |
| Gathering        | Eligible objects provide the correct resources when harvested.                                   |
| Inventory        | Resources stack correctly and never become negative.                                             |
| Building         | A player can place a wall on valid terrain when sufficient materials are available.              |
| Invalid building | Invalid placement does not consume materials.                                                    |
| Collision        | Newly constructed walls immediately become physical obstacles once the tile update is processed. |
| Dismantling      | Removing a wall clears its collision and returns the configured materials.                       |
| Digging          | Diggable terrain can be removed and its resources collected.                                     |
| Enemy navigation | Enemies navigate around newly constructed walls where a path exists.                             |
| Combat           | Attacks damage eligible targets according to configured statistics.                              |
| Defeat           | The player can respawn and continue playing.                                                     |
| Boss             | The Slime King performs its configured attacks and can be defeated.                              |
| Progression      | Defeating the boss registers completion exactly once.                                            |
| Persistence      | Saving and reloading preserves inventory, progress and world modifications.                      |
| Interface        | The HUD correctly reflects changes in health, resources and coins.                               |

## **33. Technical testing**

Automated tests should focus on deterministic game rules rather than visual presentation.

| Test area    | Examples                                                                |
| ------------ | ----------------------------------------------------------------------- |
| Inventory    | Add, remove, stack, capacity, insufficient resources                    |
| Economy      | Purchases, sales, insufficient coins, duplicate rewards                 |
| Construction | Valid placement, blocked cells, permissions, resource deduction         |
| Digging      | Valid terrain, protected terrain, resource rewards                      |
| Combat       | Damage, cooldowns, healing, defeat                                      |
| Progression  | Unlock prerequisites, repeated boss completion                          |
| Saving       | Round-trip serialization, invalid data, missing fields, backup recovery |
| Multiplayer  | Duplicate requests, unauthorized placement, simultaneous collection     |

Use Godot headless execution for suitable automated tests. Introduce a dedicated testing framework only when the project requires one.

Manual playtesting remains essential for movement, combat, animations, construction usability and enjoyment.

## **34. Performance targets**

Initial performance targets:

| Metric                           | Target                                               |
| -------------------------------- | ---------------------------------------------------- |
| Frame rate                       | 60 FPS on the reference development computer         |
| Minimum playable frame rate      | 30 FPS, including in the browser on the reference tablet |
| Initial web download size        | Target under 25 MB, so the game starts quickly on a tablet |
| Active enemies in initial region | Up to 20                                             |
| Map size                         | At least 64 × 64 tiles                               |
| Player-built structures          | At least 1,000 modified or constructed tiles         |
| Save/load                        | No noticeable interruption during ordinary autosaves |
| Region loading                   | Target under 3 seconds on the reference computer     |

These are engineering targets, not verified benchmarks. They must be measured after implementation.

A 2D tile-based game should be manageable on modest hardware, provided that individual tiles do not each become unnecessarily complex objects and enemy pathfinding is not recalculated every frame.

The web export is slower than a native build, and tablets are weaker than the development computer. Measure performance on the actual tablet, not only in a desktop browser.
