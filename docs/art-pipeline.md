# Beeld en sprites

Alle beelden zijn eigen werk en worden door scripts gemaakt. Wijzig dus het script en niet de afbeelding in `assets/sprites/`.

## Opnieuw maken

```
pip install bpy pillow numpy scipy
python3 tools/art/render_all.py                 # alles
python3 tools/art/render_all.py m4_sherman house   # alleen deze
python3 tools/art/effects.py                    # explosies, rook, stof, kraters en ruis
python3 tools/art/interface.py                  # panelen, knoppen en iconen
python3 tools/art/interface.py title            # ook de titel (met Blender)
python3 tools/art/menu_art.py                   # achtergrond van het hoofdmenu
```

`bpy` is Blender als Python-pakket; Blender zelf hoeft niet geïnstalleerd te zijn.

| Script | Inhoud |
|---|---|
| `studio.py` | Camera, licht, materialen en bouwstenen voor modellen |
| `vehicles.py`, `soldiers.py`, `buildings.py`, `scenery.py` | De modellen |
| `countryside.py`, `village.py`, `normandy.py` | Huizen, boerderijen, kerken en bedrijven |
| `homestead.py` | Spullen en slijtage rond huizen: bankjes, fietsen, brandhout, klimop, goten, losse stenen |
| `artillery.py` | M12 GMC en Hummel, met vier standen van de loop (`POSES`) |
| `engineering.py` | Het Engineering Centre |
| `battle.py` | Puin, ruïnes, munitiedepot, kraan, vlag en aankleding van het dorp |
| `railway.py` | Treinen, wagons, rails, perron, station, seinhuis en loods |
| `wrecks.py` | Uitgebrande voertuigen, gemaakt uit de modellen van `vehicles.py` |
| `damage.py` | Zwaarbeschadigde versie van elk gebouw: gat in het dak, granaatgat, kapotte ramen |
| `broken_bridge.py` | De opgeblazen brug, gemaakt van de afbeelding van de hele brug |
| `trees.py` | Boomsoorten, struiken en heggen |
| `hay.py` | Losse halmen voor hooi, rieten daken, balen en korenschoven |
| `ground.py` | Riet, moestuinen, bloemen en bosvondsten op de grond (`GroundProps`) |
| `shore.py` | Duingras, vloedlijn en wrakstukken op het strand, in dezelfde sheet als `ground.py` |
| `wildwood.py` | Extra bomen en struiken, als variant in `data/obstacles/` |
| `ruins.py` | Extra ruïnes, als variant in `data/obstacles/` |
| `base_camp.py` | Tenten, kisten, hekken en sporen rond gebouwen (`BaseDressing`), en zandzakken langs een bezet huis (`GarrisonView`) |
| `yard.py` | Grond van het erf naast een gebouw |
| `crops.py` | Pollen graan, rechtop en plat (`CropField`) |
| `hero_tank.py` | De fijn uitgewerkte tank en zijn commandant in het startmenu |
| `briefing_desk.py`, `recon_photos.gd` | Tafel, papier en verkenningsfoto's van de briefing; de foto's komen uit het spel zelf |
| `harbour.py`, `waterside.py` | Haven, kades, vuurtoren, scheepswerf, vissershuisjes, sluis, gemaal, watermolen en huizen aan het kanaal |
| `industry.py`, `town.py` | Steenfabriek, gashouder, elektriciteitscentrale, zagerij en garage; hospitaal, hotel en bioscoop |
| `estate.py` | Grote kerk, klooster, landhuis, fort, markthal en kramen, fontein, bloemperken en graven |
| `grounds.py` | Loopgraven (vorm in `tools/maps/trenches.py`) en steengroeve |
| `forest.py`, `aircraft.py` | Bosjes, gevelde stammen, tenten, houwitser en het vliegtuig |
| `render_all.py` | Maten, ankers en indeling van alle sprites |
| `effects.py` | Effecten en terreinruis, zonder Blender. Met namen erachter alleen die: `effects.py blast fire` |
| `portraits.py`, `faces.py` | Portretten van Walker en Riley; in `faces.py` staat wat hun gezichten onderscheidt |
| `head_data.py` | Maakt `data/head.npz` uit het vrije basismodel van MakeHuman (CC0); alleen nodig bij een nieuwe vervorming |
| `fluid.py` | Gassimulatie en belichting achter explosies, vuur, rook en stof |
| `portraits.py` | Kapitein Walker en sergeant Riley; `FACES` bepaalt hun gezicht |

## Slijtage en detail

`studio.material()` maakt verf ouder: `chips` (afgebladderde randen), `streaks` (druipsporen), `dust` (stof op vlakke delen) en `mud` (modder onderaan). Houd de waarden laag; op spelgrootte telt vooral het verschil tussen lichte en donkere vlakken.

Soldaten hebben een eigen icoon (`<naam>_icon.png`), van dichterbij dan in het spel.

## Schade, wrakken en leven

- `<gebouw>_damaged.png` heeft dezelfde maat en hetzelfde anker als het hele gebouw. Verander je een gebouw, maak dan ook de beschadigde versie opnieuw: `render_all.py barn barn_damaged`. Het spel wisselt onder de helft van de conditie (`DamageView`); roet, rook en vuur komen er nog overheen.
- Lukt het uitsnijden bij een onderdeel niet, dan meldt het script `NIET GESNEDEN` en blijft dat onderdeel heel.
- `<voertuig>_wreck.png` heeft 16 richtingen, met de losgeslagen koepel erbij.
- `<gebouw>_lights.png` bevat alleen het licht, op zwart en op enkele grootte. `BuildingLife` telt het bij het beeld op zolang er genoeg stroom is.
- Bomen en struiken bewegen met `wind.gdshader`. `sway` in `data/obstacles/` is de uitslag, `variants` zijn andere soorten op dezelfde plek.

## Interface

`tools/art/interface.py` maakt `assets/ui/`. Platen zijn negendelig: hoeken blijven even groot en het midden rekt mee. `UiStyle` legt ze op panelen en knoppen. `CardArt` tekent plaatjes met een achtergrond per soort, voor de bouwknoppen, het gebouwpaneel en de kaarten van geselecteerde units.

Iconen zijn wit en krijgen hun kleur in het spel.

## Afspraken

- Sprites zijn op dubbele grootte gerenderd (`Art.SCALE`). Ankers en maten in `data/` zijn op enkele grootte.
- Het licht komt van links, dus schaduwen vallen naar rechts.
- Sheets hebben altijd 8 kolommen. Voertuigen en koepels hebben 32 richtingen, infanterie 16.
- Infanterie: stand 0 staat, 1 tot en met 12 loopt, 13 richt, 14 vuurt en 15 tot en met 17 valt.
- Schaduwen van gebouwen en obstakels zijn losse bestanden in de grondlaag, zodat ze nooit over een ander object vallen. Bij units zit de schaduw in de sprite.
- Gebouwen staan bij het renderen op een onzichtbare bodem (`studio.ground_light`), zodat muren onderaan en onder de dakrand donkerder worden. In het schaduwbestand zit ook de schaduw van alleen de lucht: donker tegen de muur en snel lichter. Landschap en treinen (`LANDSCAPE` in `render_all.py`) houden het gewone licht.
- Een gebouw staat nooit op een rechte plaat. `tools/art/grounding.py` maakt de rand van beton, aarde en stoep grillig en laat hem uitdoven, en legt aarde, stenen en gras tegen de muren. Dat gaat vanzelf voor elk gebouw via `structure` in `render_all.py`; wat het niet nodig heeft, staat daar in `SETTLED`.
- Verandert een deur of komt er een huis bij, draai dan `tools/art/doors.py` en daarna `tools/maps/make_maps.py`; de paadjes op de kaart beginnen bij de deuren in `tools/maps/doors.json`.
- De koepel is apart gerenderd, zonder schaduw.

## Terrein

`src/terrain/terrain.gdshader` kleurt de grond. De shader leest per cel de terreinsoort uit een kleine texture die `TerrainLayer` van de kaart maakt, en laat soorten met ruis in elkaar overlopen. Kliffen en de brug zijn sprites die bij de kaart horen (`Scenario.create_scenery`); het terrein bepaalt waar units kunnen komen.

Wegen, akkers, kinderkopjes en oevers staan per kaart in drie geschilderde textures, `assets/maps/<kaart>_a`, `_b` en `_c`. Die maakt `tools/maps/make_maps.py`, samen met de JSON-kaart.

Moeras, heide, modder en sintels (het donkere gruis van een fabrieksterrein) staan in een vijfde textuur, `_e`, die alleen kaarten met zulke grond hebben. Kademuren (`quay`), de overkant van een kanaal (`coping`), de sluis en loopgraven zijn platte beelden in de scenery van de kaart.

`Mood` bepaalt per missie de kleur van het licht, de nevel en de wolkenschaduwen (`src/effects/atmosphere.gd`).

Boerderijen, schuren, dorpshuizen, kerk, molen, ruïne en hekken staan in `tools/art/countryside.py`. Namen op `_y` zijn dezelfde gebouwen, een kwartslag gedraaid.

`tools/art/village.py` bevat de overige huizen, boerderijen en bedrijven. Een cijfer achter de naam is een andere combinatie van muren, dak en verf.

`tools/art/airfield.py` bevat alles van het vliegveld: hangar, toren, hek, zoeklicht, radar, station, luchtafweer en de eigen radarpost. De Duitse vliegtuigen staan in `tools/art/luftwaffe.py`: geparkeerd, vliegend en als wrak. Het beton van de baan komt uit de shader; `paint_d` geeft aan waar het ligt en waar de witte strepen lopen.

`tools/art/snow.py` legt sneeuw op elk model, op alles wat naar boven kijkt en niet onder een afdak staat. Loofbomen verliezen hun bladeren. `render_all.py --snow [namen]` schrijft die beelden naar `assets/sprites/snow/`, met dezelfde maat en hetzelfde anker. Komt er een gebouw of boom bij die in de winter te zien is, maak dan ook die versie. Het kasteel staat in `tools/art/castle.py`.

`tools/art/autumn.py` kleurt het blad, legt een deel op de grond en maait het graan. `render_all.py --autumn [namen]` schrijft naar `assets/sprites/autumn/`; zonder namen alles wat in de herfst verandert. Schaduwen en naaldbomen zijn die van de zomer. Zet bij nieuwe bestanden in hun `.import` mipmaps aan als het gewone beeld die ook heeft.

De wieken van de molen (`windmill_sails.png`) komen uit `tools/art/sails.py`. `Rotor` draait dat platte vooraanzicht en legt het met een `Transform2D` in het juiste vlak, en nog een keer als schaduw op de grond.

Rotsheuvels en de rotskust staan als kromme rug in `tools/maps/hills.py`. Na een wijziging daarin moeten de sprite (`render_all.py hill_1`), de kaarten (`make_maps.py`) en `strip_depths` in `data/obstacles/` opnieuw gemaakt worden. `test_mission.gd` controleert of terrein en diepte bij elkaar passen.
