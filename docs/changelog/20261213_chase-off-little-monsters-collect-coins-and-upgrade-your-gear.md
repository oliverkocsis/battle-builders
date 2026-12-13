# Chase off little monsters, collect coins, and upgrade your gear

## Original Request

The user approved Option A — The Hammer Trail as the first development priority in V0.1, and directed implementation on main.

```md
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
```

## Implementation Plan

1. Unify aiming and input; implement the shared slime encounter and health.
2. Add private encounter pickups and world/profile progression.
3. Add three storefronts and private shopping; replay the complete loop on desktop and emulated touch with two clients.

## Development Updates

- 2026-12-13: Implemented the trail in three playable slices on the existing main checkout: aiming and encounters; personal pickups; and doorway shopping, upgrades, and persistence.
- Initial Chrome play exposed unsupported heart glyphs, a small jump warning, and a difficult wall window. Replaced the health glyphs with drawn hearts, added a larger outlined **SPRONG!** plus a landing marker, and let the first warning begin at full hammer reach before the slime can crowd the build tile. Made the startled hop and puff more distinct and added a brief **Weg!** cue.
- Wall replay and the boxed-slime check exposed corner snagging. The relay now tests the slime body's clearance before leaving its grid route for a straight-line shortcut.
- The shop review exposed width changes after purchase and low-contrast equipment status. Kept the catalogue layout stable, surfaced the shortfall on unaffordable rows, and added the equipped hammer to the field HUD. Moved the forest shop closer to the trees, placed gathering wood on the village approach, and removed the broad red shop protection overlays while keeping blocked-cell feedback.

- 2026-12-13: The user accepted the implementation and explicitly authorized committing, pushing and releasing it.

## Technical Decisions

- A single aim selector chooses the closest visible, in-reach target in the facing cone. The client presents both a label and a location marker (the build tile outline for dismantling). A press sends that exact target; a stale selection is rejected rather than silently acting on a different one. The relay validates the selected target, reach, facing and line of sight against its own world. Material quantities, refunds and browser-local backpack receipts remain on the existing path.
- The relay owns encounters, target commitments, jumps and player health. Slimes route on a tile grid updated by construction, bridging and resource depletion; body sweeps enforce physical clearance. The editable slime scene contains timings, range, health, cooldown and reward. The three hammer resources contain the shop prices and damage.
- Progress is private relay data in the existing world save, keyed by the existing private browser ticket. Material balances and browser storage stay unchanged. A final hit commits each eligible player's unique pending pickup before the slime exits. Coin collection removes that pickup and increases the balance in one write; purchases update coins, ownership and equipped gear together. Earlier world saves without progress load with zero coins and wood. Temporary slimes, health and shop presence are not saved.
- Storefronts are editable scene instances. Shopping keeps the player's room slot but removes the avatar from the shared roster, movement, collision checks and slime targeting. Enter/exit and village respawn advance a movement generation so late packets cannot move an avatar back to a prior position.
- Boss progression, child playtest results and release are not part of this implementation. The changed protocol requires matching client and relay builds when separately authorized for release.

## Validation

- Godot 4.7.2 Web export, gameplay smoke test, localhost WebSocket transport test, and account-free relay integration suite passed. Regressions covered resource gathering, exact refunds, building and bridges, invite/rejoin, and receipt recovery. The trail checks exercised boxed slimes and rerouting, staggered attacks, dodge and cooldown, spawn blocking/occupancy, 5/3/2 hit counts, three encounters to stone or five to iron, blocked and repeated purchases, personal rewards, and progression after reconnect and relay restart. An earlier routing test failed on a corner and passed after the body-clearance fix.
- Desktop Chromium: walked past an idle slime, inspected the warned jump, built a wall during the warning, saw the slime divert without damage, and dismantled the wall for a full refund. Earned 15 coins from three different slimes starting at zero, checked the iron shortfall, bought stone, and then used it to clear a fresh slime in three hits before its first jump.
- In the mixed-target review a returned slime stood exactly on a pending coin beside a friend and tree. The first pass aimed at the slime. After giving the coin priority on an exact tie only, replay selected and collected the coin without starting combat; turning selected the friend for a harmless bonk and then the tree for a single harvest.
- Two browser clients (desktop keyboard and emulated iPad Mini landscape at 1024 × 768 CSS pixels) joined the same world, saw the same fight, hit one slime simultaneously, and collected their separate five-coin rewards. The touch client dodged a warned jump, used **Bouw**, **Zet**, and **Actie** to remove and rebuild a shared wall, and entered/left through the rock shop door. The final touch replay also mined stone, rejoined with its five coins, and harvested wood with the same button. The village and forest doors displayed the same bought stone hammer. A second browser observed a shopper disappear and return; the relay suite also confirmed the other player could finish a fight while the shopper was absent.
- Closed and reopened a persistent Chromium profile: five earned coins and the equipped stone hammer returned. A new world started with zero coins and wood; rejoining the first world by code restored its balance and equipment again. Refreshing from inside the forest shop returned the player to the village with all ten coins and stone still equipped. The relay suite confirmed a collected pickup and a purchase cannot be reclaimed/repeated after reconnecting.
- The active record's original request matches the untouched backlog item. No release, production relay changes, archiving, or backlog edits were performed.
- Not verified: physical tablet touch, audio and performance, and uncoached playtesting with the young designers. The browser results are from emulation and agent review, not child feedback.

- Release candidate: re-exported the Web build and reran all three automated suites. The first release smoke run pressed Actie before the new wall’s physics-driven preview was ready; the test now waits for and asserts that preview. The full rerun passed without changing gameplay.

## Release

- Date: 2026-12-13
- Version or release reference: commit `86271949b8d955972c1d67725fc07fa9400047d1`.
- [GitHub Pages run 49156552150](https://github.com/oliverkocsis/battle-builders/actions/runs/49156552150) passed the Web export, gameplay smoke test and account-free multiplayer integration test, and published the game. The existing Node.js 20 deprecation warning remains tracked under BB-031.
- The production relay restarted at 20:05 UTC on the matching source; the deployed session script checksum matched the commit. The deploy script’s editor import stalled under memory pressure after writing the import cache. Stopping only that process freed memory; the imported relay passed a headless script check, and the normal service install and restart then completed without replacing the saved worlds.
- Verified at [battlebuilders.nl](https://battlebuilders.nl/): two independent Chromium clients joined the same world, and the second saw a shopper disappear and return. The first client chased off three slimes, collected 15 coins, bought and equipped the stone hammer, and restored the hammer and the post-purchase balance after refreshing.
