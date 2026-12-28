# iron-front-ww2
iron-front-ww2

Klassieke isometrische RTS in de Tweede Wereldoorlog, gemaakt met Godot 4.8. In ontwikkeling: Release 0.44.0 – Testkaart Havenstad met nieuwe gebouwen, landschappen en regels.

## Downloaden en spelen

- **Windows:** [IronFront-Windows.zip](https://github.com/meneerrob/iron-front-ww2/releases/latest/download/IronFront-Windows.zip)
- **Mac:** [IronFront-Mac.zip](https://github.com/meneerrob/iron-front-ww2/releases/latest/download/IronFront-Mac.zip)

Zo installeer je het: [INSTALLEREN.md](INSTALLEREN.md). Deze links wijzen altijd naar de nieuwste versie.

## Starten vanuit Godot

1. Open Godot 4.8 (standaardversie, niet .NET).
2. Kies **Import** en selecteer `project.godot` in deze map.
3. Druk op **F5** om de game te starten.

## Besturing

| Actie | Invoer |
|---|---|
| Camera bewegen | WASD, pijltjestoetsen, muis tegen de schermrand of met twee vingers vegen op het trackpad |
| Zoomen | Scrollwiel of knijpen op het trackpad |
| Unit selecteren | Klik op de unit |
| Meerdere units | Sleepkader, of Shift+klik om toe te voegen of weg te halen |
| Alle units van hetzelfde type in beeld | Dubbelklik |
| Bewegen naar een plek | Rechtermuisknop, of met twee vingers klikken op het trackpad |
| Aanvallen | Rechtermuisknop op een vijand |
| Een huis of ander gebouw op de kaart kapotschieten | Ctrl (of Cmd) + rechtermuisknop, of Q en dan de rechtermuisknop op het gebouw |
| Oprukken en onderweg vechten | Q, daarna de rechtermuisknop op de kaart of minimap. De cursor krijgt dan een dubbele pijl; nog eens Q, Escape of een linkermuisklik stopt ermee |
| Alle troepen kiezen | E |
| Stoppen | X |
| Positie houden: wel schieten, nergens achteraan | C |
| Bevelen achter elkaar | Shift + rechtermuisknop voor elke volgende plek; Shift werkt ook bij Q, U en de minimap |
| Bouwen of trainen | Klik op een knop in het menu rechts; rechtermuisknop annuleert |
| Gebouw plaatsen | Klik nog eens op de knop als er PLAATSEN staat, kies dan een groene plek. Eigen eenheden gaan vanzelf aan de kant |
| Instappen in een halftrack | Kies soldaten en klik met de rechtermuisknop op de halftrack |
| Huis bezetten | Rechtermuisknop op het huis, met infanterie gekozen (hoogstens vier, geen mortieren) |
| Uitstappen of naar buiten | U, met de halftrack of het bezette huis gekozen |
| Thunderbolt laten bombarderen (missie 8) | F, daarna klikken op de kaart |
| Thunderbolt met boordwapens laten schieten (missie 8) | G, daarna klikken op de kaart |
| Houwitsers laten schieten (met een Command Post), of in missie 1 het schip | H, daarna klikken op de kaart |
| Repareren of verkopen | Klik op een eigen gebouw en kies de knop linksonder |
| Verzamelpunt voor nieuwe units | Klik op Barracks of War Factory, daarna rechtermuisknop op de kaart |
| Voorraden ophalen | Vrachtwagens doen dit zelf; rechtermuisknop op een voorraad kiest een andere |
| Groep maken en oproepen | Ctrl+1 t/m 9 (of Cmd), daarna 1 t/m 9; twee keer drukken springt erheen |
| Minimap | Klik of sleep verplaatst de camera; rechtermuisknop stuurt de selectie |
| Naar de laatste waarschuwing | Spatiebalk |
| Pauze, opslaan en laden | Escape of P |
| Technische informatie | F3 |
| Prestatietest: gevecht met 100 units | P, alleen op de testkaart |

## Testen

```
tools/run_tests.sh /pad/naar/Godot
```

Op macOS is dat pad meestal `/Applications/Godot.app/Contents/MacOS/Godot`.

## Testversie maken

Push een branch zoals `release/0.3.1`, met hetzelfde versienummer als in `project.godot`. GitHub Actions bouwt dan de versies voor Windows en macOS, start ze ter controle en zet ze klaar als concept onder **Releases**. Pas na publiceren zijn ze voor anderen zichtbaar.

GitHub heeft de geluiden van ElevenLabs niet. Bouw de zips daarom met `tools/release/build_with_sounds.sh /pad/naar/Godot /map/met/geluiden` en vervang daarmee de bestanden in het concept. Zet `elevenlabs.io` in de titel van de release; dat vragen de voorwaarden.

## Documentatie

- [Werkafspraken en besluiten](CLAUDE.md)
- [Architectuur](docs/architecture.md)
- [Grid en isometrische wereld](docs/grid-system.md)
- [Beeld en sprites](docs/art-pipeline.md)
- [Testplan 0.1](docs/testplan-0.1.md)
- [Testplan 0.2](docs/testplan-0.2.md)
- [Testplan 0.3](docs/testplan-0.3.md)
- [Testplan 0.4](docs/testplan-0.4.md)
- [Testplan 0.5](docs/testplan-0.5.md)
- [Testplan 0.6](docs/testplan-0.6.md)
- [Testplan 0.7](docs/testplan-0.7.md)
- [Testplan 0.8](docs/testplan-0.8.md)
- [Testplan 0.9](docs/testplan-0.9.md)
- [Testplan 0.10](docs/testplan-0.10.md)
- [Testplan 0.11](docs/testplan-0.11.md)
- [Testplan 0.12](docs/testplan-0.12.md)
- [Testplan 0.13](docs/testplan-0.13.md)
- [Testplan 0.14](docs/testplan-0.14.md)
- [Testplan 0.15](docs/testplan-0.15.md)
- [Testplan 0.15.1](docs/testplan-0.15.1.md)
- [Testplan 0.15.3](docs/testplan-0.15.3.md)
- [Testplan 0.16](docs/testplan-0.16.md)
- [Testplan 0.17](docs/testplan-0.17.md)
- [Testplan 0.18](docs/testplan-0.18.md)
- [Testplan 0.18.1](docs/testplan-0.18.1.md)
- [Testplan 0.19](docs/testplan-0.19.md)
- [Testplan 0.24](docs/testplan-0.24.md)
- [Testplan 0.25](docs/testplan-0.25.md)
- [Testplan 0.26](docs/testplan-0.26.md)
- [Ideeën voor later](docs/ideas.md)
