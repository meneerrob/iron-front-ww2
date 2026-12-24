# Beeld en sprites

Alle beelden zijn eigen werk en worden door scripts gemaakt. Wijzig dus het script en niet de afbeelding in `assets/sprites/`.

## Opnieuw maken

```
pip install bpy pillow numpy
python3 tools/art/render_all.py                 # alles
python3 tools/art/render_all.py m4_sherman house   # alleen deze
python3 tools/art/effects.py                    # explosies, rook, stof, kraters en ruis
```

`bpy` is Blender als Python-pakket; Blender zelf hoeft niet geïnstalleerd te zijn.

| Script | Inhoud |
|---|---|
| `studio.py` | Camera, licht, materialen en bouwstenen voor modellen |
| `vehicles.py`, `soldiers.py`, `buildings.py`, `scenery.py` | De modellen |
| `render_all.py` | Maten, ankers en indeling van alle sprites |
| `effects.py` | Effecten en terreinruis, zonder Blender |

## Afspraken

- Sprites zijn op dubbele grootte gerenderd (`Art.SCALE`). Ankers en maten in `data/` zijn op enkele grootte.
- Het licht komt van links, dus schaduwen vallen naar rechts.
- Sheets hebben altijd 8 kolommen. Voertuigen en koepels hebben 32 richtingen, infanterie 8.
- Infanterie: rij 0 staat, 1 tot en met 6 loopt, 7 richt en 8 ligt.
- Schaduwen van gebouwen en obstakels zijn losse bestanden in de grondlaag, zodat ze nooit over een ander object vallen. Bij units zit de schaduw in de sprite.
- De koepel is apart gerenderd, zonder schaduw.

## Terrein

`src/terrain/terrain.gdshader` kleurt de grond. De shader leest per cel de terreinsoort uit een kleine texture die `TerrainLayer` van de kaart maakt, en laat soorten met ruis in elkaar overlopen. Kliffen en de brug zijn sprites die bij de kaart horen (`Scenario.create_scenery`); het terrein bepaalt waar units kunnen komen.

Akkers staan in een tweede texture (`field_map`): rood is graan, groen is ploegland.

Boerderijen, schuren, dorpshuizen, kerk, molen, ruïne en hekken staan in `tools/art/countryside.py`. Namen op `_y` zijn dezelfde gebouwen, een kwartslag gedraaid.

`tools/art/village.py` bevat de overige huizen, boerderijen en bedrijven. Een cijfer achter de naam is een andere combinatie van muren, dak en verf.

De wieken van de molen (`windmill_sails.png`) komen uit `tools/art/sails.py`. `Rotor` draait dat platte vooraanzicht en legt het met een `Transform2D` in het juiste vlak, en nog een keer als schaduw op de grond.
