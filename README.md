# Battle Builders

*Bouw je eigen wereld, ontdek nieuwe gebieden, vecht samen met vrienden en versla gigantische monsters.*

A child-friendly top-down 2D action-adventure game that combines the building freedom of Minecraft with the combat and unlocking of Brawl Stars. Explore, gather, build, dig and fight — and reshape the battlefield while the fight is happening.

Built with **Godot 4** and **GDScript**, and played in a **tablet browser**.

> **Status:** in development. The V0.1 foundation — world, player movement, camera, collisions, touch controls, web export and GitHub Pages deployment — is built, you can collect wood and stone into a backpack, and you can build walls, floors and bridges. Shared worlds remember their buildings and resources, and your browser remembers your backpack for each world. Combat, the Slime King and broader progression saves are still in development. See the [Backlog](docs/backlog/) for what's left.

---

## About this project

Battle Builders was designed by **Aron, Samuel and Ole**. It is both a game and an educational project: the game is built with AI assistance, but it is deliberately kept visually editable and understandable in the Godot Editor so they can open any object, change how it works, and see what happens.

That goal shapes the whole codebase. Gameplay values are exposed in the Inspector rather than buried in code, game objects are reusable scenes, and levels are edited visually instead of generated.

---

## Play

The game is playable in any modern browser — no installation, no account:

**https://oliverkocsis.github.io/battle-builders/**

It is designed for tablets, and also works with a keyboard on a computer.

Choose your nickname and shirt color below the main-menu title. Your browser
remembers both across worlds, and other players see them on your avatar.

Choose **Nieuw spel starten** to create a world or **Meedoen met een code** to
join one. While playing, select the code in the top-right corner to copy your
invite link, or select the home icon beside it to return to the menu. Up to four
players can play in a world. Choose **Laatste spel hervatten** to return on the
same browser. Returning to the same world restores your backpack, coins, and hammers in that
browser profile. The invite works elsewhere, but does not carry your progress. Shared
worlds expire after 30 days with nobody connected.

Right now you can walk around the village, the forest, the rocky area and the
boss clearing, collect wood and stone, and build with them. Chase off slimes to
earn coins for better hammers. Use the keyboard on a computer or the joystick
and buttons on a tablet.

| | Keyboard | Tablet |
| --- | --- | --- |
| Walk | W A S D or arrow keys | Joystick, bottom left |
| **Actie** — act on the highlighted target | E | Actie, bottom right |
| **Bouw** — open the list of things to build | Q, then A / D to pick, Q to close | Bouw, then tap a card |
| **Zet** — put the chosen block on the tile in front of you | F | Zet, bottom right |

Face a tree, rock, coin, slime, or shop door and check the **Actie** prompt
before pressing. To build, press
**Bouw**: a list opens at the top of the screen. Pick a block with A and D (or
the arrow keys), or tap it on a tablet, and close the list with **Bouw**. Walk
to the spot and turn to face it: the tile in front of you lights up, green if you can
build there and red with a cross if you can't. Press **Zet**. To take a block
down again, face it and press **Actie**; you get all the materials back. You
can't build on the village spawn, the boss clearing entrance, or shop exits.

Idle slimes are harmless until you hit them. When **SPRONG!** appears, move
out of the landing circle or put a wall in the way. Pick up the coins after
chasing a slime off. Three encounters pay for the stone hammer at any shop.
Open one by facing its door and pressing **Actie**.

To play **Trap Your Friend**, walk near a friend and choose **Daag uit** (**R**).
They can accept with **Accepteren** (**Enter**) or decline with **Weigeren**
(**Esc**). In the arena, use **Actie** (**E**) to daze your opponent and
**Zet** (**F**) to close off a pocket with unbreakable walls. A win saves five
coins in your adventure world. Other players can keep exploring while you duel.

On a computer, a card at the bottom right shows which key does what. The
game's text is in Dutch.

---

## Documentation

| Document | Contents |
| -------- | -------- |
| [Agent instructions](AGENTS.md) | Roles, workflow and definition of done for AI-assisted development. |
| [Product specification](docs/PRODUCT.md) | The authoritative V0.1 product spec: problem, scope, features, business rules. |
| [Development documentation](docs/DEVELOPMENT.md) | Technology stack, architecture, components, testing, deployment. |
| [Backlog](docs/backlog/) | Planned work in priority order, starting with V0.1. |
| [Product vision](docs/PRODUCT-VISION.md) | The designers’ original pitch and long-term plans. |
| [Changelog](docs/changelog/) | Change request records, active and released. |
| [Asset Register](docs/ASSET-REGISTER.md) | Source, creator and license of every imported asset. |

If you are implementing something, read the [product specification](docs/PRODUCT.md) and the [active change requests](docs/changelog/unreleased/).

---

## Development

### Requirements

- **[Godot 4.7.2](https://godotengine.org/download)** — the version this project is built and tested with. Do not upgrade mid-project; the build brief asks for one engine version throughout.
- Godot **export templates** for 4.7.2, for the Web (HTML5) target
- Git
- Python 3 with [Pillow](https://pypi.org/project/pillow/), only if you want to regenerate the placeholder artwork

### Running locally

1. Clone the repository.
2. Open the project in the Godot Editor to import the assets.
3. Start the local relay and run a native client in separate terminals.

```sh
godot --headless --path . --script scenes/server/relay_server.gd -- --world-directory=/tmp/battle-builders-local-worlds
godot --path . -- --relay-url=ws://127.0.0.1:9000
```

Move with **W/A/S/D** or the arrow keys and hold **Shift** to sprint. **E**
collects (or takes down a block you built), **Q** opens the list of things to
build (A/D to pick) and **F** puts it down in front of the player. E, Q and F
sit right next to W A S D, so one hand does everything.

The on-screen touch controls only appear on a device with a touch screen. To
see them on a computer, select the `TouchControls` node in `game.tscn` and set
**Start Mode** to **Always Show** in the Inspector.

### Running the tests

A headless smoke test checks that the player moves, that solid tiles and trees
block movement, that the camera follows, that the input actions exist, that the
backpack stacks and pays out materials correctly, that collecting only
happens when Actie is pressed, and that building follows every rule —
range, cost, protected spawn, no walls on trees or players, walls block
movement, taking down refunds, and a player walled in can always get out:

```sh
godot --headless --path . --script tests/smoke_test.gd
```

The multiplayer test starts its own local relay and checks room isolation,
joining, reconnecting, and saved worlds.

```sh
godot --headless --path . --script tests/account_free_games_test.gd
```

Both tests print a line per check and exit non-zero if any fail. The deployment
workflow runs them on every push to `main`.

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

Start the local relay as above, then open `http://127.0.0.1:8000`.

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

### AI-generated content

This project is developed with AI assistance — code, and visual assets such as
textures and sprites, are created with the help of AI tools and then reviewed
and edited by hand. Some placeholder or generated art may resemble existing
games, characters or media; any such resemblance is unintentional, not a
reference or homage, and not sanctioned by or affiliated with the original
rightsholders. If you believe a specific asset is too close to existing
copyrighted or trademarked work, open an issue and it will be replaced.

---

## Privacy

Battle Builders collects nothing. No accounts, no analytics, no advertising, no tracking, no personal data. Saved games live in the player's own browser storage and are never transmitted anywhere.
