# BB-012 tot en met BB-015: Bouwen en afbreken

## Wat er nu in het spel zit

- Druk op **B** (toetsenbord) of op de knop **Build** rechtsboven (tablet en
  muis). Onderin verschijnt een rij knoppen: **houten muur** (2 hout),
  **stenen muur** (3 steen), **houten vloer** (1 hout) en **Take down**
  (afbreken).
- Een vierkantje laat zien op welk vakje je mikt. Met de muis is dat het vakje
  onder de muis. Op de tablet is het het vakje vóór de speler.
- **Groen** betekent: hier mag je bouwen. **Rood met een kruis** betekent: hier
  niet. Het kruis is er zodat ook iemand die rood en groen niet goed uit elkaar
  houdt het verschil ziet.
- **Klik**, of **tik met je vinger** op een vakje, om daar te bouwen. Het hout
  of de steen gaat uit je rugzak.
- Muren zijn stevig: jij (en straks de slijmen) kunnen er niet doorheen. Over
  een vloer loop je gewoon heen.
- Kies **Take down** en klik of tik op iets wat je gebouwd hebt. Het verdwijnt
  en je krijgt **al** je materiaal terug.
- Stoppen met bouwen: nog een keer **B**, de knop **Done**, de
  rechtermuisknop, de knop **Stop** op de tablet, of **tikken met twee
  vingers tegelijk**.
- Mag het niet, dan zegt het spel waarom: "You need 2 Wood.", "That is too far
  away.", "Something is in the way." of "You can't build here."

## Waarom heeft het spel dit nodig?

Bouwen is het hart van Battle Builders: tijdens een gevecht een muur neerzetten
zodat de slijmen om moeten lopen. Dat komt in BB-021. Daarvoor moet je eerst
kunnen bouwen, en moet het spel weten welke vakjes dicht zitten.

## De regels

Het spel controleert elke keer, in deze volgorde:

1. Heb je iets gekozen om te bouwen?
2. Is het vakje dichtbij genoeg? (96 pixels, de `Construction Range` van de
   speler.)
3. Is het geen **beschermd** vakje? Rond het startpunt en bij de ingang van de
   eindbaas-open-plek mag niemand bouwen. Zo kan niemand de weg terug of de weg
   naar de Slime King dichtmetselen.
4. Is de grond goed? Op gras, aarde en paden mag het. Op steen en water niet.
5. Staat er nog niets gebouwd?
6. Staat er niets in de weg? Geen muur op een boom, een rots of een speler.
   Een vloer mag wél onder je eigen voeten.
7. Heb je genoeg materiaal?

Zegt één regel nee, dan gebeurt er niets en betaal je ook niets.

### Jezelf opsluiten kan niet

Je kunt acht muren om jezelf heen bouwen, maar je zit nooit voor altijd vast:
afbreken kost niets en een muur naast je is altijd dichtbij genoeg. Daarom
mag je ook nooit op het startpunt bouwen: als je straks verslagen wordt, kom
je daar weer tevoorschijn.

## Hoe het werkt

### BuildingDefinition – wat kun je bouwen?

Net als de materialen staat elk bouwblok in een bestandje in `data/`:
`building_wooden_wall.tres`, `building_stone_wall.tres` en
`building_wooden_floor.tres`. Open er een en kijk in de Inspector:

- **id** – de geheime naam voor het opslaan. Niet veranderen!
- **display_name** – de naam (zie je als je met de muis op de knop wacht).
- **icon** – het plaatje op de knop.
- **cost_material** en **cost_amount** – wat het kost.
- **tile_atlas_coords** – welk tegeltje het in de wereld legt.

### De ConstructionLayer – een extra laag tegels

Muren en vloeren zijn geen losse scènes, maar **tegels** op een extra
`TileMapLayer` in de kaart: de `ConstructionLayer`. Die ligt bovenop de
`GroundLayer`. Zo kan de kaart duizenden muren aan zonder traag te worden.

Of iets stevig is, bepaalt de **tegel**: open `data/construction_tileset.tres`.
De muur-tegels hebben een botsvorm (collision), de vloer niet.

```gdscript
construction_layer.set_cell(cell, 0, building.tile_atlas_coords)
```

`set_cell` legt een tegel op een vakje. `erase_cell` haalt hem weer weg.
Dat is alles wat bouwen en afbreken in de wereld doen.

### Vakjes en pixels

De wereld rekent in **pixels**, maar bouwen gaat per **vakje** van 32 bij 32
pixels. `world_to_cell()` zet een plek in pixels om naar een vakje.
`cell_to_world()` doet het omgekeerde en geeft het midden van een vakje.

### Waar mik je op?

```gdscript
var step := Vector2i(roundi(player.facing.x), roundi(player.facing.y))
return world_to_cell(player.global_position) + step
```

`facing` is de richting waarin de speler kijkt. `roundi` rondt af naar een heel
getal, dus naar rechts kijken wordt `(1, 0)`: één vakje naar rechts. Schuin
kijken wordt `(1, 1)`: het vakje schuin ernaast.

### Iets in de weg?

Om te zien of er een boom of speler op een vakje staat, vraagt het spel aan de
natuurkunde-motor van Godot: "Als ik hier een vierkant neerleg, raakt dat dan
iets?" Dat heet een **shape query**. Welke dingen tellen, kies je bij
`Walls Blocked By` op de ConstructionController: vinkjes voor `player`,
`enemy` en `collectable`.

### Tikken op de tablet

De knoppen **Sla**, **Pak**, **Rol** en **Stop** houden een tik niet tegen:
die gaat er ook "doorheen" naar de wereld. Zonder extra controle zou een tik op
**Pak** dus ook een muur onder je duim bouwen! Daarom vraagt de
ConstructionController eerst aan de TouchControls:
`is_screen_point_on_controls()`, oftewel "ligt dit punt op een knop?"

Een tik telt alleen als je vinger bijna niet schuift. Veeg je over het scherm,
dan bouw je niets.

### Gerepareerd: de tablet-knoppen

Bij het bouwen kwam een oude fout boven: de ronde tik-zone van elke knop lag op
de **linkerbovenhoek** van het plaatje in plaats van in het midden. Maar een
kwart van elke getekende knop reageerde. Dat is nu verholpen met
`shape_centered = true` op elke knop in `touch_controls.tscn`.

## Zelf bekijken in Godot

1. Open `scenes/main/game.tscn` en klik op **ConstructionController**. In de
   Inspector zie je de lijst `Buildings`, `Buildable Ground` en
   `Walls Blocked By`.
2. Open `scenes/world/village_map.tscn`. Klik op **ConstructionLayer**:
   onderin verschijnt het tegelpaneel met de muren en de vloer. Klik op
   **ProtectedZones**: de rode vierkanten zijn de vakjes waar je niet mag
   bouwen. Sleep ze ergens anders heen, of verander `Size In Tiles`.
3. Open `scenes/player/player.tscn`, klik op **Player** en zoek
   `Construction Range`.
4. Open `scenes/ui/building_menu.tscn`. De knop **DismantleButton** is het
   voorbeeld voor álle knoppen in de rij: verander zijn kleur of grootte en
   alle knoppen veranderen mee.

## Testen

1. Druk op **F5** en verzamel wat hout bij een boom (**E**).
2. Druk op **B**. Beweeg de muis naast de speler: groen of rood?
3. Klik op een groen vakje. Staat er een houten muur? Ging je hout omlaag?
4. Loop tegen de muur aan. Kom je erdoor?
5. Kies **Take down** en klik op de muur. Is hij weg en heb je je hout terug?
6. Probeer te bouwen naast het startpunt in het dorp. Wat zegt het spel?

## Drie experimenten

1. **Goedkope stenen muur:** open `data/building_stone_wall.tres` en zet
   `cost_amount` op 1. Bouw een hele stenen burcht!
2. **Bouwen op afstand:** zet `Construction Range` van de speler op 300. Kun
   je nu een muur bouwen aan de overkant van het pad? Is dat eerlijk?
3. **Bouwen op het water:** zet bij de ConstructionController in
   `Buildable Ground` het woord `water` erbij. Kun je nu een brug van vloeren
   over het meer leggen? Kun je eroverheen lopen? Waarom wel of niet? (Tip:
   kijk welke laag stevig is: de grond of de bouwlaag.)

## Leeruitdaging (optioneel)

Maak een nieuw bouwblok: een **stenen vloer** die 1 steen kost, en waar je
overheen kunt lopen. Je hoeft hiervoor geen code te schrijven. Wel heb je een
plaatje nodig: teken er een, of kopieer in een tekenprogramma (Piskel, Krita)
de stenen muur naar een nieuw vakje rechts in
`assets/environments/construction_tiles.png`.

Hints, één voor één:

1. Begin met een kopie van een bestand dat al bijna goed is. Welk bestand in
   `data/` lijkt het meest op een stenen vloer?
2. Hoe krijgt jouw nieuwe blok een knop in het bouwmenu? Kijk naar de lijst
   `Buildings` op de ConstructionController.
3. Het moeilijkste stuk: een vloer moet je kunnen *overlopen*. Wat bepaalt of
   een tegel stevig is? En waarom kun je daarom niet gewoon de tegel van de
   stenen muur gebruiken?
