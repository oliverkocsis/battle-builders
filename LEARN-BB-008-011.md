# BB-008 through BB-011: Resource Collection System

**Wat je hebt gebouwd**

Je hebt een compleet verzamelsysteem voor het spel gemaakt. Nu kun je:
- Hout van bomen verzamelen
- Steen van rotsen verzamelen
- Deze materialen in je inventaris opslaan
- De voorraad op het scherm zien

**Hoe het werkt**

### ResourceType (BB-008)
Een ResourceType is een "blueprint" voor een spelresource, zoals hout of steen. Net als CharacterBody2D een blauwdruk is voor hoe een personage zich beweegt, is ResourceType een blauwdruk voor hoe een resource zich gedraagt.

Elk ResourceType definieert:
- **id**: Een unieke naam ("wood", "stone", "soil") voor het opslaan
- **display_name**: De naam voor het scherm ("Hout", "Steen", "Aarde")
- **stack_limit**: Hoeveel items in één vakje passen (99)

**Ontdek het in Godot:**
Open `data/resource_wood.tres` → je ziet alle eigenschappen in de Inspector.

### ResourceProvider (BB-009)
ResourceProvider maakt Trees en Rocks collectible. Als de speler dichtbij komt, verzamelt hij automatisch het materiaal.

Dit werkt door:
1. `area_entered` signaal → wordt afgegeven als iets de Area2D binnenkomt
2. `_on_area_entered` → controleert of het de speler is
3. `add_items` → voegt materiaal toe aan inventaris
4. `queue_free()` → verwijdert de boom/rots uit het spel

**Probeer dit uit:**
- Open `scenes/world/tree.tscn` → selecteer het Tree-knooppunt
- Verander `quantity` naar 10 in de Inspector → loop nu voorbij een boom → je krijgt 10 hout!

### Inventory (BB-010)
Inventory beheert wat je draagt. Het werkt als een list van vakjes:
- 24 vakjes totaal
- Elk vakje kan één soort materiaal bevatten
- Materialen stapelen tot 99

```gdscript
var inventory := Inventory.new()
var leftover := inventory.add_items(wood, 5)  # Voeg 5 hout toe
var wood_count := inventory.get_quantity(wood) # Controleer hoeveel je hebt
```

**Hoe het werkt:**
1. `add_items()` probeert eerst bestaande stapels vol te maken
2. Dan vult het nieuwe lege vakjes
3. Als de inventaris vol is, geeft het terug hoeveel niet paste
4. `inventory_changed` signaal → vertelt de HUD dat het moet verversen

**Ontdek het:**
- Open `scenes/inventory.gd` → kijk naar `InventorySlot`-klasse
- Dit is een klasse *binnen* een klasse — Inventory bevat InventorySlot

### Resource HUD (BB-011)
De HUD toont op het scherm hoeveel je hebt van elke resource en hoeveel munten.

```gdscript
wood_label.text = "%dx" % player.inventory.get_quantity(wood_resource)
```

Dit betekent: "Zet het aantal hout in het label, met een 'x' erachter."

**Probeer dit uit:**
- Ga dicht langs een boom → het aantal hout stijgt!
- Open `scenes/ui/resource_hud.tscn` → verander de emoji's (🌳🪨🟫)

---

## Concept controle: Hoe weet de ResourceProvider welke speler het is?

```gdscript
var player := area.get_parent() as Player
```

Dit vraagt: "Wat is het ouder-object van wat binnenkomt?" (In Godot heet dat get_parent). Dat is de Player. De `as Player` deel zegt "behandel dit als een Player" — als het niet echt een Player is, is het `null`.

---

## Code inspecteren in Godot

1. **Voeg resources toe aan een boom:**
   - Klik op `scenes/world/tree.tscn`
   - Selecteer "Tree" → kijk naar de Inspector rechts
   - Zie je `resource_type`? → klik op de pijl → kies `res://data/resource_wood.tres`
   - Zie je `quantity`? → zet het op 5

2. **Test het inventarissysteem:**
   - Start het spel (F5)
   - Loop voorbij bomen en rotsen
   - Zie je de nummers bovenlinks stijgen?

3. **Vul de inventaris helemaal vol:**
   - Bewaar wat bomen/rotsen totdat het inventaris vol is
   - Wat gebeurt er als je nog meer probeert te verzamelen? → De resterende items worden niet opgeraapt

---

## Interessante experimenten

1. **Maak "magische stenen" die veel meer opleveren:**
   - Voeg een nieuwe Rock toe aan de kaart
   - Kies `resource_type` = Stone
   - Zet `quantity` = 50
   - Verzamel het → je krijgt 50 steen ineens!

2. **Verander de grootte van het inventaris:**
   - Open `scenes/inventory.gd`
   - Vind `const SLOT_COUNT: int = 24`
   - Verander het naar 48
   - Nu kun je twee keer zoveel dragen!

3. **Maak een goud-resource:**
   - Maak `data/resource_gold.tres` als kopie van resource_wood.tres
   - Verander `id` naar "gold" en `display_name` naar "Gold"
   - Voeg het toe aan de ResourceHUD in `scenes/ui/resource_hud.gd`
   - Maak een Rock in het spel die goud geeft in plaats van steen

---

## Optionele leeruitdaging

**Waar wordt het inventaris gemaakt?**

Zoek in `scenes/player/player.gd` naar waar de Inventory wordt aangemaakt. Wat zou gebeuren als je `Inventory.new()` twee keer zou aanroepen, op twee verschillende plekken? Wat is het verschil tussen:

```gdscript
var inv1 = Inventory.new()
var inv2 = Inventory.new()
```

en

```gdscript
var inv = Inventory.new()
var inv1 = inv
var inv2 = inv
```

(Tip: Speel in Godot en verzamel één keer wat hout. Welke inventaris groeide?)
