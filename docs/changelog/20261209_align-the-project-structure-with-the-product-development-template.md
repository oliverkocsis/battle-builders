# Align the project structure with the product development template

## Original Request

```md
## Align the project structure with the product development template

**Context**
The [product development template](https://github.com/oliverkocsis/product-building-toolkit/blob/main/handbooks/product-development-template.md) now defines a priority-prefixed backlog directory and an updated change request workflow.

**Requirements**
- Migrate the backlog to grouped, priority-prefixed Markdown files and update the project documentation links.
- Preserve the order and requirements of pending work, the long-term product vision, and the released changelog records.
- Align the change request template and workflow when explicitly approved.
```

## Implementation Plan

- Move the existing backlog groups into priority-prefixed files and update documentation links.
- Keep the original game pitch in a linked vision document so it remains shared context for the backlog.
- Apply the upstream agent instructions with the user's explicit approval.

## Development Updates

- 2026-12-09: The user explicitly approved the handbook update to AGENTS.md.
- 2026-12-09: The user accepted the implementation and authorized its release.
- BB-016 had already been released on 2026-12-01 and recorded in the changelog. Removed its duplicate backlog entry and retained the adjacent co-op priority note with the V0.1 group.

## Technical Decisions

- Use the existing six phases as backlog groups in their original order. Keep this repository maintenance request in a general group.

## Validation

- 2026-12-09: Compared AGENTS.md with the handbook on `main` (file blob `db78f7da2a17cb18313d2e92bb0dcc5376f6b902`). The agent instructions match exactly.
- Verified the order and requirements of all 53 migrated requests, all seven archived records byte for byte, the original product vision, local links in updated documents, and the active record's verbatim backlog snapshot. `git diff --check` passed.
- The Godot headless smoke test exited successfully. The release candidate excludes a separate draft edit to the multiplayer backlog.

## Release

- Date: 2026-12-09
- Version or release reference: commit `397d5fa3355986cc82b00f298d983dc13b1b484f` on `main`. [GitHub Pages run 48378825911](https://github.com/oliverkocsis/battle-builders/actions/runs/48378825911) passed the web export, smoke test, and deployment. The live site returned HTTP 200 after publication. The run reported the Node.js 20 deprecation already tracked in BB-031.
