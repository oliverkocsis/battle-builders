# BB-012 tot en met BB-015: Bouwen en afbreken

## Wat er nu in het spel zit

Je hebt geen muis nodig. Op de computer gebruik je het toetsenbord, op de
tablet de joystick en drie knoppen rechtsboven.

| Wat | Toetsenbord | Tablet |
| --- | --- | --- |
| Lopen | W A S D of de pijltjes | Joystick linksonder |
| **Pak** – verzamelen, of iets afbreken wat je zelf hebt gebouwd | E | Knop **Pak** |
| **Bouw** – kiezen wat je gaat bouwen | B | Knop **Bouw** |
| **Zet** – het gekozen blok neerzetten | Z | Knop **Zet** |

- Druk op **Bouw**. Bovenin zie je wat je hebt gekozen, en wat het kost:
  "Houten muur · 2 hout". Druk nog eens voor de **stenen muur** (3 steen),
  nog eens voor de **houten vloer** (1 hout), en nog eens voor **niets**.
- Loop naar de plek waar je wilt bouwen en **draai je die kant op** (links,
  rechts, omhoog of omlaag). Het vakje **vóór** de speler licht op.
- **Groen** betekent: hier mag je bouwen. **Rood met een kruis** betekent: hier
  niet. Het kruis is er zodat ook iemand die rood en groen niet goed uit elkaar
  houdt het verschil ziet.
- Druk op **Zet**. Het blok staat er, en het hout of de steen gaat uit je
  rugzak.
- Muren zijn stevig: jij (en straks de slijmen) kunnen er niet doorheen. Over
  een vloer loop je gewoon heen.
- **Afbreken** doe je met **Pak**, dezelfde knop waarmee je hout verzamelt. Kijk
  naar iets wat je gebouwd hebt: het vakje wordt oranje. Druk op **Pak** en je
  krijgt **al** je materiaal terug.
- Mag het niet, dan zegt het spel waarom: "Je hebt 2 hout nodig.", "Hier staat
  al iets.", "Er staat iets in de weg." of "Hier mag je niet bouwen."
- Alle tekst in het spel is nu Nederlands.

## Waarom heeft het spel dit nodig?

Bouwen is het hart van Battle Builders: tijdens een gevecht een muur neerzetten
zodat de slijmen om moeten lopen. Dat komt in BB-021. Daarvoor moet je eerst
kunnen bouwen, en moet het spel weten welke vakjes dicht zitten.

## De regels

Bij elke **Zet** controleert het spel, in deze volgorde:

1. Heb je met **Bouw** iets gekozen?
2. Is het vakje dichtbij genoeg? (96 pixels, de `Construction Range` van de
   speler. Het vakje vóór je is dat altijd.)
3. Is het geen **beschermd** vakje? Rond het startpunt en bij de ingang van de
   eindbaas-open-plek mag niemand bouwen. Zo kan niemand de weg terug of de weg
   naar de Slime King dichtmetselen. Zolang je iets gekozen hebt, zie je die
   plekken als rode vierkanten.
4. Is de grond goed? Op gras, aarde en paden mag het. Op steen en water niet.
5. Staat er nog niets gebouwd?
6. Staat er niets in de weg? Geen muur op een boom, een rots of een speler.
   Een vloer mag wél onder je eigen voeten.
7. Heb je genoeg materiaal?

Zegt één regel nee, dan gebeurt er niets en betaal je ook niets.

### Jezelf opsluiten kan niet

Je kunt acht muren om jezelf heen bouwen, maar je zit nooit voor altijd vast:
kijk naar een muur, druk op **Pak**, en je bent eruit. Daarom mag je ook nooit
op het startpunt bouwen: als je straks verslagen wordt, kom je daar weer
tevoorschijn.

## Hoe het werkt

### BuildingDefinition – wat kun je bouwen?

Net als de materialen staat elk bouwblok in een bestandje in `data/`:
`building_wooden_wall.tres`, `building_stone_wall.tres` en
`building_wooden_floor.tres`. Open er een en kijk in de Inspector:

- **id** – de geheime naam voor het opslaan. Niet veranderen!
- **display_name** – de naam bovenin het scherm: "Houten muur".
- **icon** – het plaatje bovenin het scherm.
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

### Bouw: de volgende kiezen

```gdscript
var index := buildings.find(selected_building)  # -1 als er niets gekozen is
if index + 1 < buildings.size():
	select_building(buildings[index + 1])
else:
	select_building(null)
```

`buildings` is de lijst op de ConstructionController. `find` zoekt waar het
gekozen blok in de lijst staat. Dan nemen we het volgende. Na het laatste blok
komt `null`: dat betekent "niets".

### Waar mik je op?

```gdscript
var direction := player.get_facing_direction()
var next_to := world_to_cell(player.global_position) + direction
```

`get_facing_direction()` geeft één van vier richtingen: links `(-1, 0)`,
rechts `(1, 0)`, omhoog `(0, -1)` of omlaag `(0, 1)`. Loop je schuin, dan telt
de richting die het poppetje laat zien. Tel je die richting op bij het vakje
waar de speler staat, dan krijg je het vakje ernaast.

Er is één slimmigheidje. Sta je op de rand van een vakje, dan steken je tenen
al in het volgende vakje. Een muur daar zou op je voeten komen! Dan gaat het
blok één vakje verder. Hoe ver je tenen reiken, staat bij `Body Clearance` op
de ConstructionController. Maar staat er al iets gebouwd vlak naast je, dan
mik je juist daarop, zodat je een muur kunt afbreken als je ertegenaan staat.

### Pak: verzamelen óf afbreken

```gdscript
func interact() -> void:
	if construction and construction.take_down_in_front():
		return
	...
```

Als je op **Pak** drukt, vraagt de speler eerst aan de ConstructionController:
"Staat er iets wat ik gebouwd heb vóór mij? Breek het dan af." Alleen als daar
niets staat, verzamelt de speler van een boom of rots. `return` betekent: klaar,
stop hier.

### Iets in de weg?

Om te zien of er een boom of speler op een vakje staat, vraagt het spel aan de
natuurkunde-motor van Godot: "Als ik hier een vierkant neerleg, raakt dat dan
iets?" Dat heet een **shape query**. Welke dingen tellen, kies je bij
`Walls Blocked By` op de ConstructionController: vinkjes voor `player`,
`enemy` en `collectable`.

### Gerepareerd: de tablet-knoppen

Bij het bouwen kwam een oude fout boven: de ronde tik-zone van elke knop lag op
de **linkerbovenhoek** van het plaatje in plaats van in het midden. Maar een
kwart van elke getekende knop reageerde. Dat is nu verholpen met
`shape_centered = true` op elke knop in `touch_controls.tscn`.

## Zelf bekijken in Godot

1. Open `scenes/main/game.tscn` en klik op **ConstructionController**. In de
   Inspector zie je de lijst `Buildings` (de volgorde van **Bouw**),
   `Buildable Ground` en `Walls Blocked By`.
2. Open `scenes/world/village_map.tscn`. Klik op **ConstructionLayer**:
   onderin verschijnt het tegelpaneel met de muren en de vloer. Klik op
   **ProtectedZones**: de rode vierkanten zijn de vakjes waar je niet mag
   bouwen. Sleep ze ergens anders heen, of verander `Size In Tiles`.
3. Open `scenes/player/player.tscn`, klik op **Player** en zoek
   `Construction Range`.
4. Open `scenes/ui/touch_controls.tscn`. Onder **Buttons** staan
   **CollectButton**, **ChooseButton** en **PlaceButton**. Bij elke knop zie je
   in de Inspector welke `Action` hij indrukt.
5. Kijk in **Project > Project Settings > Input Map**: daar staan
   `interact` (E), `choose_building` (B) en `place_building` (Z).

## Testen

1. Druk op **F5** en verzamel wat hout bij een boom (**E**).
2. Druk op **B**. Staat er bovenin "Houten muur · 2 hout"?
3. Loop een stukje van het startpunt weg en draai je naar rechts. Licht het
   vakje rechts van je groen op?
4. Druk op **Z**. Staat er een houten muur? Ging je hout omlaag?
5. Loop tegen de muur aan. Kom je erdoor?
6. Kijk naar de muur (het vakje wordt oranje) en druk op **E**. Is hij weg en
   heb je je hout terug?
7. Druk een paar keer op **B** tot er bovenin niets meer staat.
8. Ga naast het startpunt in het dorp staan, kies weer iets en druk op **Z**.
   Wat zegt het spel?

## Drie experimenten

1. **Goedkope stenen muur:** open `data/building_stone_wall.tres` en zet
   `cost_amount` op 1. Bouw een hele stenen burcht!
2. **Andere toetsen:** ga naar **Project > Project Settings > Input Map** en
   geef `place_building` een tweede toets, bijvoorbeeld **Enter**. Werkt het?
   Op de tablet verandert er niets, want die knop drukt dezelfde actie in.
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
2. Hoe komt jouw nieuwe blok in de rij van **Bouw**? Kijk naar de lijst
   `Buildings` op de ConstructionController.
3. Het moeilijkste stuk: een vloer moet je kunnen *overlopen*. Wat bepaalt of
   een tegel stevig is? En waarom kun je daarom niet gewoon de tegel van de
   stenen muur gebruiken?
