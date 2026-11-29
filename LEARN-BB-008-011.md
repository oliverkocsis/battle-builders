# BB-008 tot en met BB-011: Materialen verzamelen

## Wat er nu in het spel zit

- Bomen geven **hout**, rotsen geven **steen**.
- Je verzamelt **expres**: loop naar een boom of rots, hij licht op, en druk op
  **E** (toetsenbord) of de knop **Pak** (tablet). Elke druk geeft 1 stuk.
- Is de boom of rots leeg, dan verdwijnt hij.
- Gewoon langslopen doet niets. Bomen en rotsen zijn stevig: je loopt eromheen.
- Linksboven zie je hoeveel hout, steen, aarde en munten je hebt.
- Is je rugzak vol, dan zie je een melding en blijft de boom gewoon staan.

## Hoe het werkt

### ResourceType – wat is een materiaal? (BB-008)

Elk materiaal is een bestandje in de map `data/`: `resource_wood.tres`,
`resource_stone.tres` en `resource_soil.tres`. Open er een en kijk in de
Inspector:

- **id** – de geheime naam voor het opslaan (`wood`). Niet veranderen!
- **display_name** – de naam op het scherm (`Wood`).
- **icon** – het plaatje linksboven.
- **stack_limit** – hoeveel er in één vakje passen (99).

### Collectable – iets waar je uit kunt verzamelen (BB-009)

`scenes/world/collectable.gd` is één script voor *alles* wat je kunt
verzamelen. De boom en de rots gebruiken allebei hetzelfde script; alleen de
instellingen in de Inspector zijn anders:

- **resource_type** – welk materiaal (sleep een `.tres` hierheen).
- **quantity** – hoeveel erin zit. Boom: 3, rots: 2.
- **amount_per_collect** – hoeveel je per druk krijgt.

Het is een `StaticBody2D`: een ding dat niet beweegt maar wel in de weg staat.

### De speler kiest wat hij verzamelt

De speler heeft een onzichtbare cirkel om zich heen: de `InteractionArea`.
Elke frame kijkt de speler welke boom of rots in die cirkel het dichtstbij is,
en laat die oplichten. Druk je op Interact, dan vraagt de speler aan die boom:
"stop wat in mijn rugzak".

```gdscript
if Input.is_action_just_pressed("interact"):
	interact()
```

`is_action_just_pressed` betekent: "is de knop *net* ingedrukt?" Ingedrukt
*houden* telt maar één keer. Zo verzamel je echt per druk.

### Inventory – de rugzak (BB-010)

24 vakjes. In een vakje past één soort materiaal, tot 99 stuks. Krijg je hout,
dan vult de rugzak eerst een vakje dat al hout heeft, en pas daarna een leeg
vakje. Munten tellen apart en nemen geen vakje in.

`add_items()` geeft terug hoeveel er **niet** pasten. Daardoor weet de boom
hoeveel hout hij moet houden als je rugzak vol is: er gaat niets verloren.

### De HUD – wat je op het scherm ziet (BB-011)

`scenes/ui/resource_hud.tscn` luistert naar een **signaal** van de rugzak:
`inventory_changed`. Een signaal is een seintje: "Hé, er is iets veranderd!"
De HUD hoeft dus niet steeds te kijken; hij krijgt bericht.

## Zelf bekijken in Godot

1. Open `scenes/world/tree.tscn` en klik op **Tree**. Rechts in de Inspector
   zie je `Resource Type`, `Quantity` en `Amount Per Collect`.
2. Open `scenes/player/player.tscn`, klik op **Player** en zoek
   `Interaction Range`. Klik op **InteractionArea** om de cirkel te zien.
3. Open `scenes/main/game.tscn`, klik op **ResourceHUD**. Bij `Player` zie je
   dat de HUD weet bij welke speler hij hoort. Bij `Inventory Full Text` staat
   de melding voor een volle rugzak.

## Testen

1. Druk op **F5**.
2. Loop naar een boom. Licht hij op? Druk op **E**. Zie je "+1 Wood" en gaat
   het getal linksboven omhoog?
3. Druk nog twee keer. Verdwijnt de boom?
4. Loop tegen een boom aan zonder op E te drukken. Je krijgt niets en je loopt
   er niet doorheen.

## Drie experimenten

1. **Een reuzenboom:** sleep in `village_map.tscn` een boom naar een plek en
   zet bij die ene boom `Quantity` op 20. Hoe lang moet je hakken?
2. **Lange armen:** zet `Interaction Range` van de speler op 200. Van hoe ver
   kun je nu verzamelen? Is dat leuker of juist te makkelijk?
3. **Gouden stenen:** open `data/resource_stone.tres` en sleep
   `assets/ui/icon_coin.png` naar het veld `Icon`. Wat zie je nu linksboven?
   Verander `Display Name` ook eens, en verzamel een steen: welke tekst
   verschijnt er?

## Leeruitdaging (optioneel)

Maak een **steen-boom**: een boom die steen geeft in plaats van hout. Je hoeft
hiervoor geen code te schrijven.

Hints, één voor één:

1. Welk veld in de Inspector bepaalt *welk* materiaal een boom geeft?
2. Kun je één boom in de kaart anders instellen dan alle andere bomen?
