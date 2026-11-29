# Getting Started

Development environment preparation, the first development prompt, the first six development sessions and the key technical risks.

[← Documentation index](README.md)

---

## **39. Development environment preparation**

Complete these steps before implementing gameplay.

1. Install a stable version of [Godot 4](https://godotengine.org/download/?utm_source=chatgpt.com).
2. Create a new 2D project called `Battle Builders`.
3. Select the Compatibility renderer.
4. Initialize a Git repository.
5. Create a public GitHub repository.
6. Install the Godot export templates and configure a **Web (HTML5), non-threaded** export preset.
7. Enable GitHub Pages for the repository and add the publishing GitHub Actions workflow.
8. Open the local project in the AI coding agent.
9. Read the documentation in the `docs/` directory, starting with the [V0.1 Build Brief](V01-BUILD-BRIEF.md).
10. Add the `AGENTS.md` development instructions.
11. Select and download one consistent top-down graphics collection with a license that permits public redistribution.
12. Begin with BB-001.

The project can initially use simple colored shapes if the visual style has not been selected yet.

## **40. First development prompt**

> The authoritative, current version of this prompt is in the **[V0.1 Build Brief, §11](V01-BUILD-BRIEF.md#11-starting-prompt)**. Use that one. The version below is kept for reference.

Initialize the Battle Builders game project using Godot 4 and GDScript.

Read the AGENTS.md file and the game design and technical specification in the docs/ directory before making changes.

Battle Builders is a child-friendly top-down 2D action-adventure game combining exploration, construction, digging and combat.

This is an educational project. The game must remain visually editable and understandable through the Godot Editor.

**Current objective**

Implement only the initial technical prototype.

**Requirements**

- Configure the project for 2D gameplay targeting a tablet web browser.
- Use the Compatibility renderer.
- Create a small tile-based world with grass, soil, trees, rocks and paths.
- Create a reusable player scene using CharacterBody2D.
- Implement eight-directional movement using WASD and arrow keys.
- Create a Camera2D that follows the player.
- Implement collisions with solid environmental objects.
- Expose player movement speed through the Godot Inspector.
- Use simple placeholder graphics where necessary.
- Configure all controls through Godot's InputMap.
- Organize files using the agreed project structure.
- Include a README explaining how to open and run the project.
- Preserve the ability to edit the world visually in Godot.

**Out of scope**

Do not implement inventory, combat, enemies, construction, digging, crafting, vehicles, machines, multiplayer or progression yet.

**Acceptance criteria**

- The project opens successfully in Godot.
- The game runs without known script errors.
- The player can move freely around the map.
- Solid objects block movement.
- The camera follows the player.
- Movement speed can be modified through the Inspector.
- Environmental objects can be repositioned visually in the Godot Editor.

**After implementation**

Explain in simple Dutch:

1. What you have created.
2. What nodes and scenes are.
3. How player movement works.
4. How collisions work.
5. How to change the player's speed and appearance.
6. How to edit the game world.
7. Three interesting things the game designer can experiment with.

Check the implementation and report any behavior that could not be verified.

Stop after completing this milestone. Do not proceed to the next development task automatically.

## **41. The first six development sessions**

I would approach the first sessions as joint creative and technical experiments rather than formal lessons.

| Session | Build                             | What the game designers can experiment with                |
| ------- | --------------------------------- | ---------------------------------------------------------- |
| 1       | Character, camera and environment | Change movement speed and rearrange trees and rocks        |
| 2       | Resource collection               | Create resources with different quantities and appearances |
| 3       | Building                          | Construct a house, castle or maze using blocks             |
| 4       | Digging                           | Remove terrain, hide treasure and create passages          |
| 5       | Combat and monsters               | Change enemy speed, health, damage and behavior            |
| 6       | Dynamic combat environment        | Build defenses and observe how monsters react              |

The sixth session is particularly important. By that point, you should be able to test the central idea of Battle Builders: a player who can creatively modify the battlefield while fighting enemies.

## **42. Key technical risks**

| Risk                                                | Severity    | Mitigation                                                                                |
| --------------------------------------------------- | ----------- | ----------------------------------------------------------------------------------------- |
| Excessive initial scope                             | High        | Build small, complete playable versions.                                                  |
| Multiplayer synchronization of destructible terrain | High        | Establish clear world-state and transaction boundaries early; implement networking later. |
| Dynamic enemy pathfinding                           | High        | Test changing walls and terrain in the first prototype.                                   |
| Player-created traps and inaccessible areas         | Medium–high | Protect critical cells, validate placement and test unreachable destinations.             |
| Underground world complexity                        | Medium      | Use separate grid-based floors instead of continuous vertical terrain.                    |
| Vehicle design complexity                           | Medium–high | Begin with modular components rather than free-form physics simulation.                   |
| Unbalanced progression and economy                  | Medium      | Keep all parameters configurable and balance through playtesting.                         |
| Inconsistent artwork                                | Medium      | Start with one coherent asset collection.                                                 |
| AI-generated code becoming too complicated          | Medium–high | Enforce readable scripts, focused tasks and visual inspectability.                        |
| Loss of interest during development                 | High        | Keep each session playable and give the designers creative control.                            |
