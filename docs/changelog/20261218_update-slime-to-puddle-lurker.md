# Update the slime to Puddle Lurker v2

## Original Request

Direct request with three design references: the blue slime on four terrain colors, its encounter poses, and the cream-colored defeat puff with gold flecks.

```md
Update the slime to look like the design attached. #attachment:Pasted Image #attachment:Pasted Image 2 #attachment:Pasted Image 3
```

## Implementation Plan

- Replace the round red slime with pixel-art poses for the blue blob at rest, compressed blob, windup puddle, airborne drop, and pale startled exit.
- Animate the reference's three-stage pixel puff in place. Keep the existing landing warning, hit and health feedback, pop sound, and private reward timing.
- Keep collision, encounter logic, and multiplayer protocol unchanged.

## Development Updates

- The user accepted the implementation and authorized release on 2026-12-18.

## Technical Decisions

- Use an eight-frame sprite sheet editable through the slime scene. The client selects poses from existing encounter phases and timers; the landing marker and ground shadow stay at ground level.
- The puff's small gold flecks are visual only. The existing five-coin pickup remains private and collectible as before.

## Validation

- Godot 4.7.2 imported the sprite sheet. Inspected an in-engine Compatibility render of all poses on the actual grass, soil, stone, and path tiles.
- Focused client checks passed for all poses, jump lift, hit flash, the in-place puff and fade, hiding, and returning in the idle pose.
- The smoke, multiplayer relay, and account-free multiplayer suites passed. The multiplayer suites required localhost access outside the sandbox.
- The Godot 4.7.2 Web release export produced the HTML, WASM, and game pack.

## Release
- Date: 2026-12-18
- Version or release reference: `3aa2507`, [GitHub Pages run 50355516259](https://github.com/oliverkocsis/battle-builders/actions/runs/50355516259).
- Verified that the public site served the updated Godot pack with the Puddle Lurker scene and the exact tested sprite texture. The existing production relay was unchanged.
