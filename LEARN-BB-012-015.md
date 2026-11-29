# BB-012 tot en met BB-015: Bouwen en afbreken

## Wat er nu in het spel zit

Je hebt geen muis nodig. Op de computer gebruik je het toetsenbord, op de
tablet de joystick en drie knoppen rechtsonder.

| Wat | Toetsenbord | Tablet |
| --- | --- | --- |
| Lopen | W A S D of de pijltjes | Joystick linksonder |
| **Pak** – verzamelen, of iets afbreken wat je zelf hebt gebouwd | E | Knop **Pak** |
| **Bouw** – het lijstje openen met wat je kunt bouwen | Q, dan A en D om te kiezen | Knop **Bouw**, dan tikken |
| **Zet** – het gekozen blok neerzetten | F | Knop **Zet** |

Op de computer staat rechtsonder een kaartje met welke toets wat doet.

**Waarom E, Q en F?** Je linkerhand ligt op W A S D om te lopen. E, Q en F
liggen daar vlak naast: je hoeft je hand niet te verplaatsen en niet te kijken.
Zo doen veel computerspellen het. De spatiebalk en Shift houden we vrij voor
rennen en, straks, rollen.

- Druk op **Bouw**. Bovenin gaat een lijstje open met kaartjes: **houten
  muur** (2 hout), **stenen muur** (3 steen), **houten vloer** (1 hout) en
  **niets**. Het gekozen kaartje heeft een gele rand.
  - Op de computer kies je met **A** en **D** (of de pijltjes links en
    rechts). Druk weer op **Q** om het lijstje dicht te doen.
  - Op de tablet tik je gewoon op het kaartje dat je wilt.
  - Zolang het lijstje open is, blijf je stil staan. Loop je omhoog of
    omlaag, dan gaat het lijstje vanzelf dicht.
- Bovenin zie je daarna wat je hebt gekozen, en wat het kost:
  "Houten muur · 2 hout".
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

### Bouw: het lijstje

```gdscript
func choose_next_building(step: int = 1) -> void:
	var choices := get_choices()
	var index := choices.find(selected_building)
	select_building(choices[posmod(index + step, choices.size())])
```

`get_choices()` geeft de lijst `buildings` van de ConstructionController, met
`null` ("niets") erachter. `find` zoekt waar het gekozen blok staat. `step` is
`1` voor rechts en `-1` voor links. `posmod` zorgt dat je na het laatste
kaartje weer bij het eerste uitkomt, en andersom.

De kaartjes zelf maakt `building_panel.gd`: voor elk blok in `buildings` één
kaartje. Zet je een nieuw blok in de lijst, dan krijgt het vanzelf een kaartje.

### Het toetsenkaartje

`key_help.gd` vraagt aan de Input Map welke toets bij een actie hoort:

```gdscript
for event in InputMap.action_get_events(action):
```

Daarom hoef je het kaartje nooit zelf aan te passen. Geef je `interact` een
andere toets, dan staat die er meteen op.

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

### De tablet-knoppen

De drie knoppen staan in een kwart cirkel rechtsonder, waar je duim ligt. Het
lege plekje in de hoek is voor de grote **Sla**-knop, die terugkomt als er
gevochten kan worden.

### Gerepareerd: de tik-zone van de knoppen

Bij het bouwen kwam een oude fout boven: de ronde tik-zone van elke knop lag op
de **linkerbovenhoek** van het plaatje in plaats van in het midden. Maar een
kwart van elke getekende knop reageerde. Dat is nu verholpen met
`shape_centered = true` op elke knop in `touch_controls.tscn`.

## Zelf bekijken in Godot

1. Open `scenes/main/game.tscn` en klik op **ConstructionController**. In de
   Inspector zie je de lijst `Buildings` (de volgorde van **Bouw**),
   `Buildable Ground` en `Walls Blocked By`.
2. Open `scenes/ui/key_help.tscn` en klik op **KeyHelp**. Bij `Rows` zie je
   welke regels er op het toetsenkaartje staan.
3. Open `scenes/world/village_map.tscn`. Klik op **ConstructionLayer**:
   onderin verschijnt het tegelpaneel met de muren en de vloer. Klik op
   **ProtectedZones**: de rode vierkanten zijn de vakjes waar je niet mag
   bouwen. Sleep ze ergens anders heen, of verander `Size In Tiles`.
4. Open `scenes/player/player.tscn`, klik op **Player** en zoek
   `Construction Range`.
5. Open `scenes/ui/touch_controls.tscn`. Onder **Buttons** staan
   **CollectButton**, **ChooseButton** en **PlaceButton**. Bij elke knop zie je
   in de Inspector welke `Action` hij indrukt.
6. Kijk in **Project > Project Settings > Input Map**: daar staan
   `interact` (E), `choose_building` (Q) en `place_building` (F).

## Testen

1. Druk op **F5** en verzamel wat hout bij een boom (**E**).
2. Kijk rechtsonder: staat daar het toetsenkaartje?
3. Druk op **Q**. Gaat bovenin het lijstje open? Druk op **D** en **A**: loopt
   de gele rand mee? Kies de houten muur en druk weer op **Q**.
4. Loop een stukje van het startpunt weg en draai je naar rechts. Licht het
   vakje rechts van je groen op?
5. Druk op **F**. Staat er een houten muur? Ging je hout omlaag?
6. Loop tegen de muur aan. Kom je erdoor?
7. Kijk naar de muur (het vakje wordt oranje) en druk op **E**. Is hij weg en
   heb je je hout terug?
8. Open het lijstje, kies **Niets** en doe het dicht. Staat er bovenin niets
   meer?
9. Ga naast het startpunt in het dorp staan, kies weer iets en druk op **F**.
   Wat zegt het spel?
10. Op de tablet: tik op **Bouw**, tik op een kaartje en tik op **Zet**.

## Drie experimenten

1. **Goedkope stenen muur:** open `data/building_stone_wall.tres` en zet
   `cost_amount` op 1. Bouw een hele stenen burcht!
2. **Andere toetsen:** ga naar **Project > Project Settings > Input Map** en
   geef `place_building` een andere toets, bijvoorbeeld **Enter**. Werkt het?
   Kijk ook naar het toetsenkaartje rechtsonder. Op de tablet verandert er
   niets, want die knop drukt dezelfde actie in.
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
