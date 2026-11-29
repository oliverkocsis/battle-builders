# Battle Builders – Documentation

**Version:** 1.1
**Status:** Ready for initial development
**Engine:** Godot 4 · GDScript
**Genre:** 2D action-adventure, sandbox building and cooperative combat
**Audience:** Children aged 8–14 and their friends
**Initial platform:** Web browser (Godot HTML5 export on GitHub Pages), playable on tablets
**Long-term platforms:** Web, desktop, potentially native mobile

Battle Builders combines the freedom of Minecraft with the combat and unlocking of Brawl Stars: explore, gather, build, dig and fight — and reshape the battlefield while the fight is happening.

---

## Start here

| If you are... | Read |
| ------------- | ---- |
| **Building the game right now** | **[V0.1 Build Brief](V01-BUILD-BRIEF.md)** — the active work order. Self-contained. |
| The game designer (in het Nederlands) | [Het gameconcept](01-concept.md) |
| Looking for how a rule or system should work | [Game Design Specification](02-game-design.md) |
| Looking for how something is implemented | [Technical Specification](04-technical-spec.md) |

---

## All documents

| # | Document | Contents |
| - | -------- | -------- |
| — | **[V0.1 Build Brief](V01-BUILD-BRIEF.md)** | **Active work order.** Scope, balancing values, level layout, controls, backlog, definition of done, starting prompt. |
| 01 | [Het gameconcept](01-concept.md) | The concept in Dutch, for the game designer to review. |
| 02 | [Game Design Specification](02-game-design.md) | Design principles and decisions, gameplay loops, world, character, resources, building, combat, base, machines, economy, progression, multiplayer. |
| 03 | [Visual Design and User Experience](03-visual-and-ux.md) | Art direction, assets and licensing, screens, HUD, touch and keyboard controls, accessibility. |
| 04 | [Technical Specification](04-technical-spec.md) | Technology stack, web deployment, architecture, systems, project structure, scenes, world implementation, data models, saving, future multiplayer. |
| 05 | [Development Roadmap](05-roadmap.md) | V0.1 → V1.0 version strategy, full backlog, later development phases. |
| 06 | [Quality Assurance](06-quality-assurance.md) | Acceptance criteria, technical testing, performance targets. |
| 07 | [AI-Assisted Development and Learning](07-ai-development-and-learning.md) | Development roles, AGENTS.md instructions, learning cycle, definition of done. |
| 08 | [Getting Started](08-getting-started.md) | Environment preparation, first sessions, key technical risks. |
| 09 | [Final Scope and Decisions](09-scope-and-decisions.md) | Designer requirements vs. design assumptions; definition of the finished game. |
| — | [Asset Register](ASSET-REGISTER.md) | Source, creator and license of every imported asset. |

---

## Scope warning

Documents 02–09 describe the **complete** game, including multiplayer, vehicles, machines, multiple regions and a permanent base. Almost none of that belongs in V0.1.

When building, the [V0.1 Build Brief](V01-BUILD-BRIEF.md) is binding. Treat the other documents as background on where the game is heading, not as a to-do list.

---

## Project conventions

- Public GitHub repository. Never commit secrets, credentials or generated caches.
- Every imported asset needs a license permitting public redistribution, recorded in the [Asset Register](ASSET-REGISTER.md) with its source and creator.
- One Godot stable version for the whole project, recorded in the README.
- Named `InputMap` actions, never hardcoded keys.
- Gameplay values exposed through the Inspector so the game designer can change them.

The working agreement for the AI developer lives in [`AGENTS.md`](../AGENTS.md) in the project root.
