# Battle Builders

*Bouw je eigen wereld, ontdek nieuwe gebieden, vecht samen met vrienden en versla gigantische monsters.*

A child-friendly top-down 2D action-adventure game that combines the building freedom of Minecraft with the combat and unlocking of Brawl Stars. Explore, gather, build, dig and fight — and reshape the battlefield while the fight is happening.

Built with **Godot 4** and **GDScript**, and played in a **tablet browser**.

> **Status:** in development. The V0.1 foundation — world, player movement, camera, collisions, touch controls, web export and GitHub Pages deployment — is built, you can collect wood and stone into a backpack, and you can build wooden walls, stone walls and wooden floors and take them down again. Digging, combat, the Slime King and saving are next. See the [V0.1 Build Brief](docs/V01-BUILD-BRIEF.md) for the backlog.

---

## About this project

Battle Builders was designed by **Aron, Samuel and Ole**. It is both a game and an educational project: the game is built with AI assistance, but it is deliberately kept visually editable and understandable in the Godot Editor so they can open any object, change how it works, and see what happens.

That goal shapes the whole codebase. Gameplay values are exposed in the Inspector rather than buried in code, game objects are reusable scenes, and levels are edited visually instead of generated.

---

## Play

The game is playable in any modern browser — no installation, no account:

**https://oliverkocsis.github.io/battle-builders/**

It is designed for tablets, and also works with keyboard and mouse on a computer.

Right now you can walk around the village, the forest, the rocky area and the boss clearing, and collect wood from trees and stone from rocks. Walk up to one — it lights up — and press **Interact**.

Press **Build** in the top-right corner to build with what you collected. Pick a wooden wall, a stone wall or a wooden floor, then tap (or click) a tile near the player: green means you can build there, red with a cross means you can't. **Take down** removes something you built and gives all the materials back. You can't build on the village spawn point or at the entrance to the boss clearing. Monsters to fight are still being added.

On a tablet, drag anywhere in the bottom-left corner to walk — the joystick
appears under your thumb. The **Pak** button collects from the tree or rock
that is lit up. While building, tap a tile to build on it; the square in front
of the player shows what you are aiming at. **Stop**, or a two-finger tap,
stops building. **Sla** and **Rol** are wired up for combat, which comes next.

---

## Documentation

| Document | Contents |
| -------- | -------- |
| **[V0.1 Build Brief](docs/V01-BUILD-BRIEF.md)** | **The active work order.** Scope, balancing values, backlog, definition of done. Self-contained. |
| [Documentation index](docs/README.md) | All design and technical documentation. |
| [Het gameconcept](docs/01-concept.md) | The concept in Dutch, for the game designer. |
| [AGENTS.md](AGENTS.md) | Working agreement for the AI developer. |

If you are implementing something, read the **V0.1 Build Brief**. The other documents describe the complete long-term game — multiplayer, vehicles, machines, multiple regions — almost none of which belongs in the first version.

---

## Development

### Requirements

- **[Godot 4.7.2](https://godotengine.org/download)** — the version this project is built and tested with. Do not upgrade mid-project; the build brief asks for one engine version throughout.
- Godot **export templates** for 4.7.2, for the Web (HTML5) target
- Git
- Python 3 with [Pillow](https://pypi.org/project/pillow/), only if you want to regenerate the placeholder artwork

### Running locally

1. Clone the repository.
2. Open the project in the Godot Editor.
3. Press **F5** to run.

Move with **W/A/S/D** or the arrow keys, hold **Shift** to sprint, and press
**E** to collect from the tree or rock that is lit up. Press **B** to start or
stop building, aim with the mouse, **left-click** to build and **right-click**
to stop.

The on-screen touch controls only appear on a device with a touch screen. To
see them on a computer, select the `TouchControls` node in `game.tscn` and set
**Start Mode** to **Always Show** in the Inspector.

### Running the tests

A headless smoke test checks that the player moves, that solid tiles and trees
block movement, that the camera follows, that the input actions exist, that the
backpack stacks and pays out materials correctly, that collecting only
happens when Interact is pressed, and that building follows every rule —
range, cost, protected spawn, no walls on trees or players, walls block
movement, taking down refunds, and a player walled in can always get out:

```sh
godot --headless --path . --script tests/smoke_test.gd
```

It prints a line per check and exits non-zero if any fail. The deployment
workflow runs it on every push.

### Web export

The game ships as a Godot Web (HTML5) export. **Web is the only target for
now** — desktop and app-store builds come later, so do not add export presets
for them yet.

- Use the **Compatibility** renderer (required for WebGL 2 in tablet browsers). This is already set in the project settings.
- Keep the export **non-threaded** — GitHub Pages cannot serve the `Cross-Origin-Opener-Policy` and `Cross-Origin-Embedder-Policy` headers a threaded build requires. The `Web` preset in `export_presets.cfg` has `thread_support` off.
- Leave **VRAM texture compression off**. Turning it on makes the export fail unless every texture is reimported for ETC2/ASTC.
- Deployment is handled by GitHub Actions on push to the main branch. Do not commit build output to the source branch.

To export by hand:

```sh
mkdir -p build/web
godot --headless --path . --export-release "Web" build/web/index.html
```

The build cannot be opened as a local file — browsers block the WebAssembly
it needs. Serve it over HTTP instead:

```sh
cd build/web && python3 -m http.server 8000
```

Then open `http://localhost:8000`.

The raw export is about 38 MB, nearly all of it the Godot engine's `.wasm`.
GitHub Pages serves it gzipped, so the real download is roughly **10 MB** —
within the 25 MB budget in the build brief.

Test on a real tablet, not only in a desktop browser. The web export is slower than a native build.

### Conventions

- Named `InputMap` actions, never hardcoded keys — touch and keyboard map to the same actions. The on-screen joystick and buttons press those same actions, so gameplay code never needs to know which input is in use.
- Gameplay values exposed through the Inspector so the designer can change them.
- Each major game object is a reusable scene.
- Gameplay logic stays independent of artwork.
- One task at a time, and the game stays playable after each one.

---

## Credits

**Game design:** Aron, Samuel and Ole — the world, the monsters, the rules and the ideas.

**Development:** Oliver Kocsis, with AI assistance.

Imported artwork and sound are credited in the [Asset Register](docs/ASSET-REGISTER.md) and in the game's credits screen.

## Contributing

This is a family learning project rather than a product, so development follows the roadmap in `docs/` closely and the scope of each version is kept deliberately tight.

If you want to build on it, forking is very welcome — that is what the MIT license is for.

---

## License

### Code

Licensed under the [MIT License](LICENSE) — © 2026 Oliver Kocsis, Aron, Samuel and Ole.

### Game assets

**The MIT license covers the source code only.** Imported graphics, sounds and fonts keep the licenses of their original creators.

Every imported asset must carry a license permitting public redistribution, and is recorded with its source, creator and license in the [Asset Register](docs/ASSET-REGISTER.md). Required attributions appear in the game's credits.

If you fork this project, check the [Asset Register](docs/ASSET-REGISTER.md) before redistributing — individual assets may carry attribution or share-alike obligations that MIT does not.

---

## Privacy

Battle Builders collects nothing. No accounts, no analytics, no advertising, no tracking, no personal data. Saved games live in the player's own browser storage and are never transmitted anywhere.
