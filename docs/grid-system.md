# Grid en isometrische wereld

## Tegels

- Een cel is op het scherm een ruit van 128×64 pixels (2:1).
- De meeste kaarten zijn vlak. Kliffen en water zijn obstakels. Zie Heuvels voor kaarten met hoogte.
- De testkaart is 64×64 cellen en staat vast in `src/world/test_map_builder.gd`: een rivier met brug, kliffen met een smalle doorgang en een paar losse obstakels.
- De tegel is een wit masker dat de terreinshader inkleurt, en is 2 pixels ruimer getekend dan zijn cel, zodat er bij zoomen geen naden ontstaan.

## Coördinaten

Er zijn twee ruimtes:

- **Celruimte:** hier rekent alle spellogica. Posities mogen gebroken zijn, bijvoorbeeld halverwege twee cellen.
- **Schermruimte:** alleen voor tekenen en muisinvoer.

Eén module in `src/core/` vertaalt tussen beide:

```
scherm.x = (cel.x - cel.y) * 64
scherm.y = (cel.x + cel.y) * 32
```

De oorsprong is het midden van cel (0, 0). Snelheid is in cellen per seconde, zodat een unit in elke richting even snel over de grond beweegt.

## Lagen

1. TileMapLayer voor de grond, gekleurd door een shader
2. Rupssporen en begroeiing
3. Schaduwen, kraters en de brug
4. Objecten, units en effecten samen, gesorteerd op diepte
5. UI

De celmarkering ligt tussen laag 3 en 4, dus onder units en obstakels.

Een langwerpig object kan met één dieptepunt fout sorteren. Obstakels worden daarom in verticale stroken van een halve cel (64 pixels) geknipt, elk met een eigen dieptepunt (`DepthStrips`). Dit klopt voor units tot 120 pixels breed. Bredere units hebben een eigen oplossing nodig.

## Kijkrichtingen

Richting 0 is de x-as van de celruimte (rechtsonder op het scherm), daarna met de klok mee. Voertuigen hebben 32 richtingen, infanterie 8. De indeling van de sheets staat in [Beeld en sprites](art-pipeline.md).

## Celgegevens

`MapData` bewaart per cel het terreintype. Begaanbaarheid en bewegingskosten horen bij het type (`data/terrain/`). Bewegingskosten zijn minimaal 1.0, anders vindt pathfinding niet altijd de kortste route. Bezetting volgt bij de units.

## Pathfinding

- AStarGrid2D in celruimte.
- Diagonaal bewegen mag alleen als beide aangrenzende cellen vrij zijn.
- `jumping_enabled` blijft uit, omdat bewegingskosten dan niet meetellen.
- Padaanvragen lopen via een wachtrij met een limiet per tik.
- Bij een groepsbevel krijgt elke unit een eigen doelcel.
- Een unit reserveert zijn volgende cel. Is die bezet, dan probeert hij achtereenvolgens:
  1. wachten, als de ander nog onderweg is;
  2. van doel wisselen met een groepsgenoot die al is aangekomen;
  3. een route om stilstaande units heen, hooguit `MAX_DETOUR` cellen langer;
  4. een bondgenoot laten opschuiven als er een voertuig bij betrokken is (`GiveWay`): eerst opzij, en wie aanvalt desnoods verder naar voren, al vurend en met zijn doel binnen bereik;
  5. van plaats wisselen, als laatste redmiddel in een smalle doorgang.
- Een onbereikbaar doel wordt de dichtstbijzijnde plek die wel bereikbaar is.

## Heuvels

- Een kaart met `"relief": true` heeft een `Relief`: de hoogte in cellen, vier waarden per cel. `MapData.relief` is leeg op een vlakke kaart, en dan verandert er niets.
- De simulatie rekent in vlakke cellen. Afstanden en routes zijn dus gewoon die van het grid; hoogte telt alleen mee via `Relief`.
- Op het scherm ligt een punt `Relief.PIXELS_PER_HEIGHT` pixels hoger per cel hoogte. Gebruik `IsoMath.ground_to_screen` en `screen_to_ground` voor alles wat op de grond staat of waar je op klikt. `cell_to_screen` blijft vlak en is voor richtingen, afmetingen en de minimap.
- `tools/maps/relief.py` maakt de hoogte uit heuvelruggen, legt wegen en gebouwen vlak en bewaakt de helling. Van de kijker af mag die niet steiler zijn dan 0,62, anders verdwijnt er grond achter de top.
- `terrain.gdshader` zoekt per pixel op welke grond er te zien is (`_l.png`) en kleurt met licht, hoogte en steilte (`_s.png`).
