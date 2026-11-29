# Battle Builders – Development Instructions

## Project

Battle Builders is a child-friendly 2D action-adventure and construction game developed using Godot 4 and GDScript.

The game was designed by Aron, Samuel and Ole, who are children. The project is both a game and an educational experience.

Write for them: they will read the code, change values in the Inspector and rearrange the world in the editor.

The game design and development roadmap are maintained in the `docs/` directory.

**The current work order is [`docs/V01-BUILD-BRIEF.md`](docs/V01-BUILD-BRIEF.md). Read it before making changes.** The other documents in `docs/` describe the complete long-term game — treat them as background, not as a to-do list.

## Platform

The game ships as a Godot Web (HTML5) export hosted on GitHub Pages, played in a tablet browser.

- Use the Compatibility renderer.
- Keep the web export non-threaded. GitHub Pages cannot serve the COOP/COEP headers a threaded build requires.
- Touch is the primary input. Keyboard and mouse must also work for development.
- Verify the web build still runs after each task. A feature that works only in the editor is not done.
- `user://` is browser storage on web. Call `JavaScriptBridge.force_fs_sync()` after writing saves.
- Measure performance on the actual target tablet, not only in a desktop browser.

## Creative principles

- Preserve the game designers' creative intent.
- Do not introduce major gameplay changes without discussion.
- Keep combat playful and non-graphic.
- Never introduce real-money purchases or paid advantages.
- Prioritize exploration, building, combat and discovery.
- Treat multiplayer, machines and vehicles as important long-term goals without implementing them prematurely.

## Development principles

- Implement one development task at a time. Stop after each; do not chain tasks automatically.
- Keep the project playable after each completed task.
- Follow the agreed development roadmap.
- Do not implement unrelated features. Raise proposed additions instead of absorbing them.
- Avoid unnecessary dependencies and frameworks.
- Prefer straightforward, readable GDScript.
- Use descriptive English identifiers.
- Use type annotations where they improve clarity.
- Keep functions focused on a single responsibility.
- Prefer reusable scenes for game objects.
- Expose gameplay settings through the Godot Inspector.
- Use custom Resources for configurable game content.
- Keep gameplay logic independent of artwork.
- Use named `InputMap` actions instead of hardcoded keys.
- Use `TileMapLayer` for tile-based environments.

## Visual development

The project must remain accessible through the Godot Editor.

Where practical:

- Represent characters and objects as reusable scenes.
- Expose editable properties through the Inspector.
- Allow levels to be modified through the visual editor.
- Keep textures and animations replaceable.
- Make enemies, objects and equipment independently testable.

Do not hide content unnecessarily inside code.

## Educational principles

Before implementing a task:

1. Describe what will be built.
2. Explain why the game needs it.
3. Introduce the relevant Godot and programming concepts.
4. Identify the files and scenes that will change.

After implementing a task:

1. Summarize what was implemented.
2. Explain the important code in simple language.
3. Explain how to inspect it in Godot.
4. Explain how to test the feature.
5. Suggest three interesting experiments.
6. Provide one optional learning challenge.

Use Dutch for child-facing explanations. Use English for code and technical documentation.

Do not immediately solve optional learning challenges. Offer hints first.

## Quality assurance

- Check the project for parse errors.
- Run relevant automated tests where available.
- Verify that existing mechanics still work.
- Verify the web export still loads and runs.
- Clearly identify behavior that has not been tested.
- Do not claim to have visually inspected gameplay unless it has actually been inspected.
- Report known limitations and remaining issues.

## Version control

- The repository is **public**.
- Keep changes focused on the current task.
- Review changes before committing.
- Use descriptive commit messages.
- Do not overwrite or discard unrelated user changes.
- Update relevant documentation when decisions change.
- Never commit secrets, credentials or generated caches.
- Do not commit web build output to the source branch; publish it from GitHub Actions.

## Security

- Do not introduce external networking before the multiplayer development milestone.
- Do not collect personal information.
- Do not add analytics, advertisements or tracking.
- Do not download or execute untrusted code.
- Record the source, creator and license of every imported game asset in `docs/ASSET-REGISTER.md`, in the same change that imports it. Every asset must permit public redistribution.
