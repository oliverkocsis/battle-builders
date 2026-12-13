# V0.1 — First playable adventure

One small village map, collectible materials, buildable walls and floors, destructible terrain, and one enemy that responds to the changing environment. Full definition in [PRODUCT.md](../PRODUCT.md). See the [changelog](../changelog/) for released work.

**Reprioritized 2026-12-04:** co-op multiplayer (formerly Phase 5) is pulled forward to right after BB-016, ahead of the remaining solo-gameplay stories below (BB-017 onward). BB-032 through BB-036 have no gameplay prerequisites beyond what's already built and can start immediately; BB-037 through BB-040 depend on combat/boss/save stories that still appear later in this list, so build those dependencies first even though they're written here.

## Chase off little monsters, collect coins, and upgrade your gear

**Status**
Selected direction: Option A — The Hammer Trail. First development priority within this backlog group, ahead of BB-036. The phases below are milestones within one epic; development has not started.

**Context**
Players can explore the village safely, choose when to pick a fight with a slime, and earn better hammers before facing the Slime King. Keep the young designers' red slime and starter hammer. Use one contextual action for harvesting, combat, and interacting with the world, and let players visit shops along their route. Reward finishing encounters rather than landing individual hits, so stronger hammers shorten fights without changing the reward per encounter.

**Requirements**

### Phase 1 — Use one action and clear slime encounters

- Start each player with six hearts and a wooden hammer. Replace the separate collect and proposed hit controls with one **Actie** input: the existing E key on keyboard and one button on touch. Keep **Bouw** and **Zet** separate.
- One press acts on at most one target in reach in the direction the player faces. Show which target will receive the action before the press; prefer the closest valid target in that direction and never select through a blocking obstacle. Do nothing if there is no target. The same input picks up eligible items, chops trees, mines stone, takes down eligible built blocks, enters a shop at its doorway, or swings the equipped hammer at a slime or another player. Existing harvest amounts, inventory limits, and removal refunds are unchanged.
- In the shared adventure, a swing at another player gives harmless bonk feedback with no damage or knockback. Competitive damage and duels remain outside this epic.
- Place round red slimes with glasses and big front teeth around the village. An idle slime can be approached or passed without starting combat. A slime retaliates only against players who have hit it during the encounter. If no such player remains within its chase range, the slime returns to idle, restores its health, and clears reward eligibility without paying out.
- A slime squashes down to warn of its only attack, a jump that costs the target one heart if it connects. Give each slime a three-second cooldown after a jump. Multiple slimes can pursue a player, but stagger their warnings and jumps so only one slime at a time commits to attacking that player.
- Slimes reroute when a wall is built or removed. If a slime is boxed in with no route, it waits without jumping through walls or ending the encounter. It can resume pursuit when a route opens, provided an eligible target is still in range.
- A slime has five hearts. On the final hit it squashes, gives a startled little hop and pops out of sight in a soft cartoon puff on the spot. Play a short pop sound and reveal the reward at the same spot. There is no run-away path, burrow, death pose, or implication that the slime melts. After 60 seconds, the slime can pop back in at its spawn point: if that spot is occupied or blocked, wait until it clears. Use **wegjagen**, not wording that suggests killing.

### Phase 2 — Collect and keep coins

- When a slime is chased off, each player who landed at least one hit in that encounter earns one visible, personal pickup worth five coins. No coins are awarded per hit, for the last hit alone, or for building without hitting. Hammer choice does not change the reward.
- In shared games, everyone sees the same slime and its exit. Only the player who earned a pickup can target and collect it with **Actie**. Collection updates their balance and HUD, with visual and sound feedback. Each player can collect at most once per encounter, including after reconnecting.
- Restore the balance for the same world and browser profile after leaving, refreshing, or reopening the browser. Joining a different world starts that world with its own balance. All coins are earned through play.

### Phase 3 — Visit shops, buy and equip gear

- Place three compact shops on existing routes: one near the village spawn, one at the forest edge, and one near the rocky area. Reuse one storefront design that fits the village tile art, with a clear door and the same recognizable hammer sign. All three offer the same hammers, prices and ownership; no need to remember which shop sells which item.
- To shop, walk up to a storefront and use **Actie** on its doorway to step inside. Inside, show the private shop interface with a clear **Naar buiten** action. Do not add a remote shop button or a walkable interior.
- While inside, the player remains in the same game session but is absent from the shared map: other players cannot see, collide with, or target them, and slimes stop targeting them. The world and other players continue normally. On leaving, the player reappears outside the same shop on a free, walkable tile. Keep the doorway and a clear exit area protected from construction.
- Show the price, damage, ownership, and equipped state of each hammer. The wooden hammer is free, deals one heart of damage, and remains available to equip. The stone hammer costs 15 coins and deals two hearts. The iron hammer costs 25 coins and deals three hearts. Both upgrades can be bought independently.
- Let players buy a hammer once and switch among the hammers they own. A successful purchase deducts the price once and grants the hammer. For a blocked purchase, explain why and leave the balance and equipment unchanged.
- Restore owned and equipped hammers alongside the coin balance for the same world and browser profile. Returning to a different world uses only the progress earned there.

### Phase 4 — Verify the loop

- On the target tablet and desktop, verify that the same input picks up items and coins, harvests trees and stone, removes eligible built blocks, and attacks the selected target without also acting on a nearby target. Verify that the player can walk past an idle slime, provoke it, dodge the warned jump, and use walls to interrupt its route.
- Verify that the slime reroutes when a wall is removed, plays the puff and reveals the reward where it was hit even when boxed in, and does not reappear in an occupied or blocked spawn spot. In playtesting, check that children read the exit as the slime getting away, not dying.
- Verify that wood, stone, and iron chase off a fresh slime in five, three, and two hits respectively. From zero coins, three completed encounters should pay for stone, or five should pay for iron if the player buys nothing else.
- In a shared game, verify that two players who hit the same slime each receive one five-coin pickup, cannot take one another's pickup, and cannot collect it again after reconnecting. Verify that an adventure swing at a friend gives feedback without damage or knockback.
- Verify that all three shops can only be used by entering their doors and share the same catalogue and player progress. With two players, verify that entering hides the shopper and removes their collisions and targeting without pausing the world, and that leaving restores their presence outside the same shop.
- Verify that earned coins and bought and equipped hammers survive closing and reopening the browser and do not carry into another world. Playtest whether children understand the attack warning, rewards, and first purchase without coaching. Keep combat timings, chase range, coin rewards, prices, and equipment stats editable in the Godot Inspector; the numbers above are the initial balance.

**Dependencies**

- Use BB-018 through BB-022 as the foundations for slime encounters and rewards, with this epic defining ordinary slime provocation and payouts. BB-026 covers the player's return after defeat; BB-037 covers shared combat.
- This epic needs only the coin and hammer portion of personal progression (BB-040). The boss-dependent full adventure save in BB-027 remains separate. BB-017 is only needed if gear switching is added to the quick-access toolbar; hammers can be equipped through the shop.
- The shop brings purchase and equip forward from the [Personal Base backlog](0100-personal-base.md#shop). Selling, crafting, a permanent base, swords, shields, and a thunder hammer are outside this epic. Real-money purchases are not included. Player duels belong in the [competitive multiplayer backlog](0400-competitive-multiplayer.md). Wall impact stuns, rewards for building alone, and burrow puzzles are not part of Option A.

### Design decisions

- **Shops:** A market stall would use the least map space but would not feel like going inside. Three walkable interiors would add rooms and navigation without improving the simple buy-and-equip loop. Choose three doors on existing routes that open the same private shop interface.
- **Slime exit:** An instant vanish is cheap but can look like a bug; a steam effect can read as melting; a burrow raises questions about hard surfaces and whether the slime can escape a wall. A startled hop and a puff keep the young designers' bouncy slime and the original playful retreat, without needing an escape route or a surface-specific animation.

### Original questions for the young designers

These Dutch prompts are retained for context. The selected Option A requirements above define the scope of this item.

#### Je eerste hamer en slime

1. **Je begint een nieuw spel.** Zit er meteen een houten hamer in je rugzak, of is die hamer het eerste voorwerp dat je verdient? Als je hem moet verdienen, wat doe je daarvoor? Wat kun je doen als je al een slime tegenkomt terwijl je nog geen hamer hebt?
2. **Hoe ziet jullie eerste slime eruit?** Is hij rond als een druppel, plat als een plasje of heeft hij een heel andere vorm? Welke kleur valt op tussen het gras en de bomen? Welk grappig detail maakt hem echt van jullie? Teken hem terwijl hij rustig rondhopt, jou ziet en ervandoor gaat. Kunnen je vrienden de drie momenten herkennen zonder uitleg?

#### Slimes wegjagen

3. **Wanneer valt een slime aan?** Komt hij uit zichzelf op je af zodra hij je ziet, pas als je dichtbij komt, of alleen als jij hem eerst raakt? Hoe merk je dat hij jou heeft gezien? Kun je langs een slime lopen zonder te vechten?
4. **Hoe fel is een slime?** Blijft hij je achtervolgen als je wegrent, of haakt hij na een tijdje af? Als je dichtbij blijft, valt hij dan meteen opnieuw aan of krijg je even tijd om weg te springen?
5. **Hoeveel verschillende aanvallen heeft een gewone slime?** Botst hij tegen je aan met een sprong, spuugt hij slijm of doet hij iets anders? Hoe zie je welke aanval eraan komt?
6. **Wat als je drie slimes tegelijk tegenkomt?** Kunnen ze alle drie tegelijk aanvallen, of vallen ze om de beurt aan? Wat blijft leuk als je in je eentje speelt?
7. **Je bouwt snel een muur tussen jou en de slime.** Hij probeert eromheen te gaan. Wat doet hij als er nergens een opening is? Hoe zou je een muur gebruiken om een vriend te helpen?
8. **Je zwaait met je hamer.** Welke knop of beweging zou je op een tablet gebruiken om te slaan? Hoeveel rake tikken zijn er nodig voordat een eerste slime wegspringt? Wat gebeurt er als de slime jou raakt?

#### Samen spelen en muntjes verdienen

9. **Je vriend springt tussen jou en de slime terwijl jij zwaait.** Kun je je vriend per ongeluk raken? Gaan er dan hartjes af, krijgt je vriend alleen een duwtje of gebeurt er niks? Geldt dezelfde regel als je elkaar expres probeert te raken?
10. **Jij raakt de slime, een vriend geeft de laatste tik en een derde helpt met een muur.** Wie krijgt muntjes? Krijgt iedereen evenveel? Kan iemand anders jouw muntjes oprapen?
11. **Jullie komen later terug op dezelfde plek.** Wanneer zou daar weer een slime moeten zijn waarmee je muntjes kunt verdienen?
12. **Je hebt in je eigen wereld een zwaard gekocht.** Morgen speel je in de wereld van een vriend. Neem je je zwaard en muntjes mee, of verdien je in elke wereld je eigen spullen? Wat vinden jullie leuker?

#### De winkel

13. **Je hebt genoeg muntjes voor een zwaard, maar je bent nog in het bos.** Kun je de winkel daar meteen openen of moet je naar een echte winkel op de kaart lopen? Als je hem overal kunt openen, kan dat ook terwijl een slime achter je aan zit?
14. **Je spaart voor je eerste aankoop.** Wat wil je als eerste kopen? Na ongeveer hoeveel weggejaagde slimes moet je dat kunnen betalen?
15. **In de winkel liggen een zwaard en een wapen dat jullie zelf mogen bedenken.** Wat kan jullie wapen wat het zwaard niet kan? Wanneer zou je toch liever het zwaard of de hamer gebruiken?
16. **Er is een goedkoop schild en een duurder schild.** Wat kan het dure schild beter? Houd je een knop ingedrukt om te blokkeren, druk je precies op tijd of werkt het anders?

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
