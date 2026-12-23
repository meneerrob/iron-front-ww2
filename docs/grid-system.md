# Grid en isometrische wereld

## Tegels

- Een cel is op het scherm een ruit van 128×64 pixels (2:1).
- De kaart is vlak. Kliffen en water zijn obstakels.
- De testkaart is 64×64 cellen en staat vast in `src/world/test_map_builder.gd`: een rivier met brug, kliffen met een smalle doorgang en een paar losse obstakels.
- De tijdelijke tegels komen uit `tools/make_placeholder_terrain.py`. Een tegel is 2 pixels ruimer getekend dan zijn cel, zodat er bij zoomen geen naden ontstaan.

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

1. TileMapLayer voor de grond
2. TileMapLayer voor grondetails, zoals wegen
3. Objecten en units samen, gesorteerd op diepte
4. Effecten en UI

De celmarkering ligt tussen laag 2 en 3, dus onder units en obstakels.

Een langwerpig object kan met één dieptepunt fout sorteren. Obstakels worden daarom in verticale stroken van een halve cel (64 pixels) geknipt, elk met een eigen dieptepunt (`DepthStrips`). Dit klopt voor units tot 120 pixels breed. Bredere units hebben een eigen oplossing nodig.

## Kijkrichtingen

Richting 0 is de x-as van de celruimte (rechtsonder op het scherm), daarna met de klok mee. Sprite sheets hebben één rij met een frame per richting. De tijdelijke sprites hebben 8 richtingen en komen uit `tools/make_placeholder_objects.py`.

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
  3. een route om stilstaande units heen;
  4. van plaats wisselen, als laatste redmiddel in een smalle doorgang.
- Een onbereikbaar doel wordt de dichtstbijzijnde plek die wel bereikbaar is.
