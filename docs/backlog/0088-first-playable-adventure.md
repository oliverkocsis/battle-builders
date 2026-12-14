# V0.1 — First playable adventure

One small village map, collectible materials, buildable walls and floors, destructible terrain, and one enemy that responds to the changing environment. Full definition in [PRODUCT.md](../PRODUCT.md). See the [changelog](../changelog/) for released work.

**Reprioritized 2026-12-04:** co-op multiplayer (formerly Phase 5) is pulled forward to right after BB-016, ahead of the remaining solo-gameplay stories below (BB-017 onward). BB-032 through BB-036 have no gameplay prerequisites beyond what's already built and can start immediately; BB-037 through BB-040 depend on combat/boss/save stories that still appear later in this list, so build those dependencies first even though they're written here.

## BB-036 — Implement session permissions

**Context**
Not every joining player should be able to modify everything; a basic permission model keeps shared building predictable.

**Requirements**
- Control who can build and remove terrain in a shared session.
- Depends on BB-032.

## BB-037 — Implement shared combat

**Context**
Fighting together only works if every player's client agrees on enemy state.

**Requirements**
- Synchronize enemy position, attacks and health across clients.
- Depends on BB-018 (health), BB-019 (basic attacks), BB-020 (slime) and BB-021 (dynamic pathfinding), all below, plus BB-032.

## BB-038 — Implement cooperative boss scaling

**Context**
A boss balanced for one player is trivial or impossible for a group.

**Requirements**
- Scale the Slime King's difficulty with the number of players in the session.
- Depends on BB-024 (Slime King, below) and BB-037.

## BB-039 — Implement revival

**Context**
One player's defeat shouldn't necessarily end the group's run.

**Requirements**
- Allow teammates to revive a defeated player instead of forcing an immediate respawn.
- Depends on BB-026 (respawning, below) and BB-037.

## BB-040 — Implement personal rewards in shared sessions

**Context**
Shared sessions must not lose individual progression.

**Requirements**
- Save each player's own earned progression (inventory, coins) independently, even inside a shared session.
- Depends on BB-027 (save and load, below) and BB-032.

## BB-017 — Implement quick-access toolbar

**Context**
The player needs a fast way to select which tool or building material is active, without opening a full inventory screen, on both touch and keyboard.

**Requirements**
- Six-slot toolbar, selectable via number keys on keyboard and toolbar buttons on touch.
- Selection persists and is visible in the HUD.

## BB-018 — Implement health

**Context**
Combat (BB-019 onward) needs a health system to attach damage, healing and defeat to.

**Requirements**
- Player has configurable maximum health, exposed in the Inspector.
- Damage reduces health; health reaching zero triggers defeat.
- Healing is supported for future use even if no healing item exists yet.

## BB-019 — Implement basic attacks

**Context**
The player needs a way to fight back against slimes, using the wooden hammer specified in PRODUCT.md.

**Requirements**
- Short-range melee attack, configurable damage and cooldown.
- Works identically from touch and keyboard input actions.

## BB-020 — Create slime enemy

**Context**
The slime is the first enemy and the vehicle for proving dynamic pathfinding (BB-021).

**Requirements**
- Detects and slowly pursues the player.
- Has health and can be defeated by the player's attack.
- Depends on BB-018 (health).

## BB-021 — Implement dynamic pathfinding

**Context**
Enemies navigating around player-built walls mid-fight is the central idea of Battle Builders. This is the riskiest remaining task — prove it here, not at the end, so a design change is still cheap if it doesn't work.

**Requirements**
- Slime recalculates its path around walls placed or removed during the fight.
- Does not recalculate every frame.
- Depends on BB-014 (wall placement, done) and BB-020.

## BB-022 — Implement monster rewards

**Context**
Defeating enemies should feel worthwhile and feed the coin economy used for the Slime King's victory reward.

**Requirements**
- Defeated slimes award coins or materials, configurable per enemy type.

## BB-023 — Implement treasure chests

**Context**
PRODUCT.md's level layout includes a treasure chest in the boss clearing as a discovery reward.

**Requirements**
- Chests can be opened once via Interact and grant their configured reward.
- Depends on BB-010 (inventory, done).

## BB-024 — Create Slime King

**Context**
The boss of V0.1, per PRODUCT.md: a basic boss with a basic attack, a telegraphed ground attack, and the ability to summon slimes.

**Requirements**
- Configurable health, movement speed, attack damage and cooldowns per PRODUCT.md's balancing values.
- Ground attack shows a visible warning before it lands.
- Depends on BB-020.

## BB-025 — Implement victory condition

**Context**
Defeating the Slime King is V0.1's win condition.

**Requirements**
- Defeating the boss registers completion exactly once and triggers the victory reward.
- Depends on BB-024.

## BB-026 — Implement respawning

**Context**
Defeat must not be permanent, per PRODUCT.md.

**Requirements**
- On health reaching zero, respawn the player at the village spawn point.
- Collected materials and progression are retained; an uncompleted boss battle restarts.
- Depends on BB-018.

## BB-027 — Implement save and load

**Context**
Progress must survive closing and reopening the browser tab, per PRODUCT.md's success criteria.

**Requirements**
- Save inventory, coins, modified/constructed terrain, player position and boss-defeated state as versioned JSON in `user://`.
- Call `JavaScriptBridge.force_fs_sync()` after every write.
- Write to a temporary file then replace the current save; keep the previous save as a backup.
- Autosave after significant transactions and periodically during play.
- Depends on BB-025.

## BB-028 — Create main menu

**Context**
The player needs an entry point to start or continue a saved game.

**Requirements**
- Start and continue options.
- Depends on BB-027.

## BB-029 — Add sounds and effects

**Context**
Gameplay feedback (collecting, building, attacking, defeat, victory) is currently silent/unanimated.

**Requirements**
- Add sound and basic visual effects for the core mechanics implemented so far.

## BB-030 — Playtest and balance on the tablet

**Context**
V0.1's definition of done requires verification on a real tablet, not just a desktop browser.

**Requirements**
- Play the full adventure start-to-finish on the target tablet by touch only.
- Confirm the performance and definition-of-done checklist in PRODUCT.md / the V0.1 release change request.
- Depends on all previous V0.1 stories.

## BB-031 — Update deploy workflow off deprecated Node.js 20

**Context**
GitHub's Deploy to GitHub Pages run for BB-016 flagged that `actions/checkout@v4` and `actions/upload-artifact@v4` target a deprecated Node.js 20 runtime, forced onto Node.js 24 for now. Not urgent — the deploy still succeeds — but GitHub will eventually stop supporting the old runtime outright.

**Requirements**
- Update `.github/workflows/deploy.yml`'s actions to versions that target a supported Node.js runtime.
- Confirm the Pages deploy still succeeds end to end afterward.

## BB-042 — Let players choose a nickname and character color

**Context**
Players share the same character art, so it can be hard for children to tell who is who in a shared world. Give each player a nickname and a recognizable color without slowing down the existing account-free start, join, and resume flows. This is a proposed V0.1 exception for player identification only; broader character customization remains out of scope. Priority is pending.

**Requirements**

- Put one full-width nickname field in the first row directly under the main-menu title. It has no visible label, but has the accessible name **Bijnaam**. Fill it with an editable nickname, not placeholder text. Put five equal color buttons in a single row immediately below it. Keep the existing game actions beneath these rows in their current order. No separate editor, preview, or save button; **Nieuw spel starten**, **Meedoen met een code**, **Meedoen via uitnodiging**, and **Laatste spel hervatten** still work without editing anything.
- For a fresh browser profile, randomly select one English color and one animal independently from the starter lists below, with each entry equally likely. Join them with a space (for example **Yellow Dragon** or **White Monkey**). All 256 combinations must fit the 16-character limit including the space, without truncation. Only the generated nicknames are English; the interface stays Dutch, and players can still type their own nickname. Remember the suggestion; don't roll it again on returning to the menu, refreshing, or entering another world. Clearing the field restores the suggestion unless the player types a replacement. Tapping a shirt swatch never changes the name.
- Accept up to 16 characters after trimming outer spaces, with letters (including common Dutch accents), digits, spaces, and hyphens, and at least one letter or digit. Keep the chosen capitalization. If an edit is invalid, keep the previous valid nickname and show a short explanation when restoring it; an invalid edit must not block entry. If the relay receives no usable nickname, fall back to **Speler #1** through **Speler #4**, using the room slot. If two players choose the same nickname (case-insensitive), keep the first label and append the later player's slot number (for example **Bram · 2**). This suffix is a display-only identifier and does not count toward the nickname limit. It does not block entry or rename anyone already playing and lasts for that connection.
- Always show the five swatches in this left-to-right order: **Blauw**, **Groen**, **Oranje**, **Paars**, **Geel**. For a fresh browser profile, randomly preselect one of the five with equal probability, independently of the generated nickname; don't shuffle the row. Show only the swatch colors, with no visible color names and a contrasting selection ring on the active button. Give each button an accessible Dutch color name and selected state; keep keyboard focus distinguishable from selection. In the game, the character wears the selected shirt color in every animation, for both the player and everyone else in the same world. Skin, hair, tools, and effects stay unchanged. Players may choose the same color; the game must not rely on color alone to identify them.
- Show a small, single-line nickname centered just above every visible player, including the local player. Use light text with a dark outline so it stays legible over changing terrain. The label follows the avatar, disappears with it when the player leaves or enters a private shop, and returns with it on shop exit. Players already in the room and players joining later see the same labels and colors. Neither labels nor color changes affect controls, camera, collisions, or gameplay.
- Automatically save the initial nickname and shirt color, then save any valid edits in the same browser profile. Returning to the menu, refreshing or reopening the browser, and starting or joining another world must restore both without rerolling either. Like the last-played code and backpack, this requires no account. Unlike the backpack, these appearance choices are shared across worlds in the same browser profile. They don't change invites, backpacks, or progress, and don't sync across devices. Edits take effect the next time the player enters a world. No new in-game menu or HUD controls.

### Nickname starter lists

- **16 colors:** Black, Blue, Brown, Coral, Gold, Gray, Green, Mint, Orange, Pink, Purple, Red, Silver, Teal, White, Yellow.
- **16 animals:** Axolotl, Capybara, Dodo, Dragon, Fox, Gecko, Kraken, Llama, Monkey, Otter, Panda, Raptor, Shark, Sloth, Walrus, Wolf.

### Design recommendation

Keep both rows inside the existing pixel-art menu card. Align their edges with the game buttons and reuse the invite-code field's squared borders, inset background, and focus styling, but use normal case and readable text sized to fit a 16-character nickname. Use the same spacing and touch-target heights as the rest of the menu. Don't focus the nickname automatically or open the tablet keyboard on arrival. When the keyboard reduces the available height, keep the focused field reachable and let the existing menu actions scroll into view rather than shrinking their tap targets. Keep the code-entry form and invite confirmation behavior unchanged.

### Implementation notes

1. **Menu and storage:** Add the two rows in [the lobby scene](../../scenes/main/lobby.tscn) with [the existing theme](../../scenes/main/lobby_theme.tres). In [the lobby script](../../scenes/main/lobby.gd), restore valid saved values first; randomly generate only the missing nickname suggestion or shirt selection. Keep the nickname color words separate from the five fixed-order shirt swatches. Store the generated suggestion, effective nickname, and stable shirt color ID together under one browser storage key, separate from the last invite and backpack. Save initial values, swatch changes, and valid nickname edits immediately, without rewriting the field while the player types. Finalize the field on Enter, focus loss, or before any game-entry request: trim valid text, restore the suggestion if empty, or restore the last valid value if invalid. Enter in the nickname field finalizes only the edit; don't route nickname paste through the invite-code handler. Share the nickname validator and shirt color IDs with the relay. If browser storage is unavailable, keep the choices for the current tab. Don't store the room-generated label locally.
2. **Admission and roster:** Pass the saved selection on the existing create, code-join, and invite/resume admission path in [the multiplayer relay](../../systems/network/multiplayer_relay.gd); don't send it on the availability check. In [game sessions](../../scenes/server/game_sessions.gd), validate the incoming fields independently: a missing or invalid nickname uses the room-slot label, and a missing or invalid color keeps the original blue shirt. These are relay fallbacks, not the fresh-profile menu selection. Assign the lowest available slot after the existing replacement and capacity checks. Keep slots reserved while shopping. Keep the resolved label and color in transient room membership keyed by peer ID, remove them on disconnect, and never write them to world saves or logs. Send them only to members of that room, attached to the existing reliable world snapshot and avatar-join payload (including shop exit). Keep the movement payload unchanged. Use the existing reliable update buffering during the backpack claim so a join arriving during game setup is not lost.
3. **Avatar presentation:** Apply the roster appearance in [the game scene script](../../scenes/main/game.gd) when spawning the local or remote avatar. Put an editable name label and the shirt-color rendering in [the reusable player scene](../../scenes/player/player.tscn). Recolor only the existing shirt shades across all animation frames, preserving pixel edges and shading; don't tint the whole sprite. Start with a centered, outlined label around 16 px at the design viewport and tune it on the tablet. Keep it above world art and below the HUD; it must not capture input. Use defaults when optional appearance data is absent, including when opening the game scene directly in the editor.
4. **Verification:** Extend the existing [account-free relay integration test](../../tests/account_free_games_test.gd) for defaults, malformed fields, duplicate nicknames, same-color choices, late joins, relay restart/rejoin, shop exit, and room isolation. Confirm the label and color don't alter motion, progress or saved worlds. Run the existing smoke and relay checks and export the Web build. On desktop and a real tablet, check the prefilled first row, the fixed swatch order and random initial selection, no keyboard until the field is tapped, and typing/pasting accented letters without interfering with code entry. Try all four entry paths without editing. Check that the selected swatch matches the shirt for all five colors, on both local and remote avatars. Use two independent browser profiles to enter with edited names and colors, then move near each other in forest and village, visit a shop, respawn, rejoin after refreshing or reopening, and enter a different world. Verify the edits survive even when no world was entered before the browser closed. Release the matching client and relay together under the existing [release procedure](../DEVELOPMENT.md#deployment-and-release).
