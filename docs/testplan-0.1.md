# Testplan Release 0.1

Elke stap heeft automatische tests waar dat zinvol is, plus een korte speeltest in Godot.

| Stap | Speeltest: klaar als |
|---|---|
| 1. Fundament | Het project opent zonder fouten en F5 toont de projectnaam en versie |
| 2. Wereld | De muis wijst overal op de kaart de juiste cel aan |
| 3. Camera | WASD, schermrand en zoom werken soepel en de camera blijft binnen de kaart |
| 4. Units en diepte | Units staan correct voor en achter kleine en grote obstakels |
| 5. Selectie | Klik, sleepkader, Shift, dubbelklik en Ctrl+1–9 werken op elk zoomniveau |
| 6. Beweging | 20 units komen door een smalle doorgang en niemand blijft vastzitten |
| 7. Prestaties | 100 bewegende units op 60 FPS |

## Resultaten

| Datum | Stap | Automatisch | Speeltest | Opmerkingen |
|---|---|---|---|---|
| 2026-12-23 | 1. Fundament | Geslaagd (CI) | Geslaagd | MacBook Pro M1 Pro, Godot 4.8 stable, Metal; geen fouten of waarschuwingen |
| 2026-12-23 | 2. Wereld | Geslaagd (CI, 13 tests) | Geslaagd | Vier hoeken, brug, water en buiten de kaart gecontroleerd; geen fouten of waarschuwingen |
| 2026-12-23 | 3. Camera | Geslaagd (CI, 19 tests) | Geslaagd | WASD en pijltjes, scrollwiel, schermrand links/boven/onder, kaartgrenzen. Door Rob getest: rechterrand en trackpad goed, zoomen prettig, vegen veel te snel (door Rob op 1.5 gezet, was 30) |
| 2026-12-23 | 4. Units en diepte | Geslaagd (CI, 28 tests) | Geslaagd | Huis, heggen, boom, infanterie en tanks bekeken op normale en dichtbije zoom; ver uitgezoomd niet apart beoordeeld |
| 2026-12-23 | 5. Selectie | Geslaagd (CI, incl. nagebootste invoer) | Geslaagd | Klik en sleepkader op de Mac bekeken; Shift, dubbelklik en groepen automatisch getest |
| 2026-12-23 | 6. Beweging | Geslaagd (CI) | Geslaagd | 20 units door de doorgang, twee groepen tegemoet en 100 units over de brug automatisch getest; groep op de Mac bekeken |
| 2026-12-23 | 7. Prestaties | Geslaagd (CI, 44 tests) | Geslaagd | MacBook Pro M1 Pro, 100 units: gemiddeld 117 FPS, traagste 1% 85 FPS |
