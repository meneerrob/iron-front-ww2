# Architectuur

Dit document beschrijft het ontwerp. Onderdelen worden pas gebouwd in de release die ze nodig heeft.

## Datastroom

```
input  ->  commando  ->  simulatie  ->  weergave
                ^            ^
                AI       data (Resources)
```

| Laag | Doet | Mag niet |
|---|---|---|
| Input | Muis en toetsen vertalen naar commando's | Units rechtstreeks verplaatsen |
| Commando | Een opdracht beschrijven, zoals "deze units naar cel X" | Zelf logica uitvoeren |
| Simulatie | Positie, bezetting en paden bijwerken op een vaste tik | Pixels, sprites of input kennen |
| Weergave | De simulatie tekenen en vloeiend tussen tikken bewegen | De simulatie wijzigen |
| Data | Eigenschappen van units en terrein vastleggen | Toestand tijdens het spel bewaren |

## Mappen

| Map | Inhoud |
|---|---|
| `src/core/` | Coördinaten, events |
| `src/world/` | Kaart, terrein, bezetting |
| `src/terrain/` | Terreinshader, begroeiing en sporen |
| `src/navigation/` | Pathfinding |
| `src/simulation/` | Vaste tik (20 per seconde), bevelen, formatie, beweging, bezetting en gevecht |
| `src/buildings/` | Gebouwen en hun weergave |
| `src/economy/` | Geld, stroom, productie en voorraden |
| `src/audio/` | Geluid van gevecht en meldingen |
| `src/ai/` | Computertegenstander |
| `src/scenarios/` | Beginsituaties |
| `src/effects/` | Explosies, rook, projectielen en wrakken |
| `src/units/` | Logica, beweging en weergave van units |
| `src/input/` | Selectie en commando's |
| `src/camera/` | Camera |
| `src/ui/` | HUD en debuginformatie |
| `src/debug/` | Prestatietest |
| `scenes/` | Godot-scenes |
| `data/` | Resources met speldata |
| `assets/` | Sprites en geluid, gemaakt met `tools/art/` en `tools/audio/`; lettertypen (OFL) |
| `tests/` | Testrunner en tests |
| `tools/` | Hulpscripts voor ontwikkeling |

Mappen ontstaan zodra er inhoud voor is.

## Units en animatie

Een unit bestaat uit logica (cel, pad, opdracht) en een aparte weergave. De weergave kiest een frame op basis van richting en toestand. Voertuigen hebben een losse koepel. Een houwitser op rupsbanden heeft die niet: hij draait zelf naar zijn doel en `gun_poses` bevat de standen van de loop.

Hoe de sprites ontstaan staat in [Beeld en sprites](art-pipeline.md).

## Gevecht

`CombatSystem` kiest doelen, richt, vuurt en deelt schade uit. De simulatie meldt schoten, inslagen en verliezen met signalen; `EffectsView` maakt daar beeld van.

- **Zelf vuren:** units schieten op de dichtstbijzijnde vijand binnen bereik, maar verlaten hun plek niet.
- **Schootsveld:** `LineOfFire` loopt de cellen tussen schutter en doel langs. Staat daar een gebouw of muur met `blocks_fire`, dan kiest een unit dat doel niet, en wie moet aanvallen loopt eromheen tot hij vrij kan schieten. Indirecte wapens (`is_indirect`) schieten eroverheen, net als alles wat van boven komt. Lage dingen, zoals hekken, heggen en zandzakken, houden niets tegen. Een nieuw gebouw of huis heeft `blocks_fire` zelf nodig. De rotsen van een `hill_*` uit de scenery houden ook tegen (`MapData.is_rock`).
- **Heuvels:** op een kaart met `Relief` kijkt `LineOfFire` of de grond boven de rechte lijn van loop naar romp uitkomt; van een top schiet je zo ook over een huis in het dal. `CombatSystem` geeft wie hoger staat een cel extra bereik, `MovementSystem` rekent klimmen in de tijd per stap, en `MapData.is_level` bepaalt waar gebouwen passen. `HillPlanner` zet een deel van het wachtende leger van de computer op een top. Zie ook [grid-system](grid-system.md).
- **Omschakelen:** wie uit zichzelf op een doel zonder wapen schiet, neemt een gewapende vijand die binnen bereik komt eerst.
- **Aanvalsbevel:** de unit achtervolgt het doel tot het vernietigd is.
- **Terugvechten:** wie stilstaat en van buiten zijn bereik wordt geraakt, gaat op de aanvaller af, samen met stilstaande bondgenoten binnen 5 cellen. Bij meer dan 14 cellen afstand geeft hij op.
- **Positie houden:** met `StopCommand` staan units stil; met `is_holding` gaan ze daarna ook nergens achteraan.
- **Bevelen achter elkaar:** een bevel met `is_queued` komt als `QueuedOrder` in `Unit.orders`. `OrderQueue` start het volgende zodra een unit klaar is; elk gewoon bevel wist de rij.
- **Schade:** `WeaponType` heeft per pantserklasse een factor. Granaten doen ook schade aan vijanden vlakbij de inslag, niet aan eigen units. Een indirect wapen (`is_indirect`, de mortier, de M12 en de Hummel) mikt op een plek en heeft een minimale afstand (`min_range`).
- **Ingraven:** `DigInSystem` houdt bij wie door een voertuig wordt beschoten. Een stilstaande soldaat is na twee seconden ingegraven; `against_dug_in` van het wapen bepaalt hoeveel schade er dan overblijft.

- **Huizen:** een `Obstacle` is een neutrale `Entity`. Units kiezen het niet zelf als doel, maar een aanvalsbevel of een granaat vlakbij beschadigt het. Bij nul punten maakt `MapData` de cellen vrij en blijft er puin liggen.
- **Artillerie:** `Simulation.bombard()` start een `Barrage`. Elke granaat wordt eerst gemeld (`shell_announced`), zodat `ShellMark` en het gefluit de speler waarschuwen.

`DamageView` toont schade met `damage.gdshader`: roet, gaten, rook en vuur nemen toe naarmate een gebouw verder kapot is.

- **Bos:** een obstakel met `is_forest` is te voet begaanbaar. `MovementSystem` heeft daarom twee routezoekers, voor infanterie en voor voertuigen. `CombatSystem.is_in_cover()` bepaalt wie dekking heeft.
- **Hinderlaag:** `AmbushSystem` houdt units met `combat.is_hidden` onzichtbaar tot iemand dichtbij komt. De weergave en de minimap slaan ze over.
- **Scherpschutter:** een wapen met `picks_infantry` zoekt zelf alleen infanterie uit (`CombatSystem._find_target`) en schakelt van een ander doel om zodra er infanterie binnen bereik komt.
- **Doelkeuze:** `TargetChoice` deelt een doel in als goed, redelijk of slecht voor een wapen, op basis van de schadefactoren. `CombatSystem._find_target` neemt binnen de beste groep het dichtstbijzijnde doel, en een zelf gekozen doel maakt plaats voor een beter.
- **Samen oprukken:** `AttackMoveCommand.keeps_together` geeft een groep een nummer (`march_id`) en het tempo van de langzaamste. `MarchSystem` zoekt om de vijf tikken naar gaten in de rij; `MovementSystem.get_speed` laat de voorhoede dan langzamer en de achterblijvers op volle snelheid rijden.
- **Huizen bezetten:** `EnterCommand` stuurt infanterie naar een obstakel met `garrison_size`. `GarrisonSystem` haalt wie aankomt van het raster en zet hem in `Unit.shelter` en `Obstacle.occupants`. Het huis hoort zolang bij die partij en is dan zelf een doel; `CombatSystem` laat ieder schieten vanaf de muur (`get_fire_point`). `HousePlanner` doet hetzelfde voor de computer en `GarrisonView` tekent vlag, stippen en zandzakken.
- **Hospik en transport:** `HealSystem` en `TransportSystem`. Met een gebouw dat `heals_infantry` heeft, herstelt alle infanterie van die partij langzaam. Wie een `repair_rate` heeft (de engineer), herstelt op dezelfde manier voertuigen. Wie instapt, verlaat de kaart en gaat mee in `Unit.passengers`.
- **Houwitsers:** `ArtillerySupport` kijkt of er een gebouw met `gives_artillery_support` staat, bewaakt de wachttijd en start een gewone `Barrage`. In missie 1 geeft een schip dezelfde steun zonder gebouw (`has_naval_support`). `SupportPanel` is de knop voor beide soorten steun.
- **Beschermd:** een gebouw met `can_be_destroyed` uit is geen doel en loopt geen schade op (`Entity.is_protected`).
- **Bombardement op de speler** (missie 7)**:** `AirSupport.send_raid` stuurt Duitse toestellen. Eigen luchtafweer (`air_defense_range`) schiet erop zodra ze binnen bereik vliegen. `AirSupport.land` laat aan het eind eigen vliegtuigen landen (`PlaneLanding`).
- **Wat een tank platrijdt:** obstakels met `is_crushable`. `PathFinder` rekent er een omweg voor, `MovementSystem` meldt het en `Simulation` ruimt het hek op.
- **Omstanders:** gebouwen met `is_bystander`, zoals geparkeerde vliegtuigen, tellen niet als basis.
- **Luchtaanval van de speler** (missie 8)**:** `AirSupport` bewaakt de wachttijd; een `AirStrike` vliegt over en laat bommen vallen, of beschiet een strook met boordwapens (`is_strafing`). `AirStrikeView` tekent het vliegtuig. Gebouwen met `is_aircraft` zijn de eigen toestellen: hun aantal bepaalt de wachttijd, en wie wordt neergehaald, verdwijnt van de grond (`aircraft_lost`).
- **Radar:** een gebouw met `detects_attacks` en genoeg stroom (`TeamState.has_radar`). De missie bepaalt wat hij meldt.
- **Seizoenen:** alleen beeld. `main.gd` zet het seizoen volgens `Scenario.get_season()`; daarna kiest `Season.dress` overal de afbeelding uit de map `autumn` of `snow`, en anders de gewone. `terrain.gdshader` kleurt de grond.

- **Gevechtsverslag:** `BattleReport` luistert mee met de simulatie en meet elke halve minuut. `GameSaver` bewaart het in een opgeslagen spel, `ReportPanel` toont het en `BattleArchive` schrijft het na afloop weg in `battle_reports.json` in de gebruikersmap van Godot (op de Mac `~/Library/Application Support/Godot/app_userdata/`). Per meting staan er zeven getallen: speltijd, legerwaarde, geld en aantal verliezen, telkens eerst speler en dan vijand. Gebruik bij het afstellen alleen gevechten met `verdict` `too_easy`, `right` of `too_hard`.
- **Wrakken:** `EffectsView` beheert de `Wreck`s en laat ze verdwijnen als er te veel zijn of als ze in de weg liggen.

Waarden staan in `data/units/`, `data/weapons/` en `data/obstacles/`.

## Economie en bouwen

- **Producten:** gebouwen en units zijn allebei een `ProductType` met kosten, bouwtijd en vereiste gebouwen. Een `Faction` bepaalt wat een partij kan maken.
- **Productie:** elke categorie heeft een eigen wachtrij. De speler betaalt direct en krijgt bij annuleren alles terug.
- **Plaatsen:** alle cellen moeten vrij zijn en het gebouw staat hoogstens 4 cellen van een eigen gebouw. Staan er eigen units, dan wordt de plek een `ConstructionSite`: `SiteSystem` stuurt ze opzij, `MovementSystem` laat niemand van die partij er nog op, en daarna komt het gebouw. Lukt dat niet binnen `MAX_SECONDS`, dan blijft het gebouw klaarstaan.
- **Stroom:** bij een tekort werken productie en geschut op halve snelheid.
- **Voorraden:** `HarvestSystem` laat vrachtwagens zelfstandig laden, rijden en lossen. Een bewegingsbevel onderbreekt dat.
- **Kaart:** `MapData` meldt welk gebied verandert, zodat pathfinding zich aanpast.

- **Voorraden** groeien langzaam aan tot de beginhoeveelheid (`SupplyPoint.grow`).
- **Repareren en verkopen** gaan via `RepairCommand` en `SellCommand`; `RepairSystem` rekent de kosten uit. De computer repareert met dezelfde bevelen.
- **Verzamelpunten** staan per soort unit in `TeamState.rally_points`. Nieuwe units rukken er vanzelf naar op.

## Scenes, scenario's en missies

Het startmenu (`scenes/menu/`) kiest via `GameSession` een scenario en opent de spelscene. Een `Scenario` levert kaart, beginopstelling, tegenstander, briefing en doelen; `ScenarioLoader` maakt daar een simulatie van. Een `Objective` is een tekst met een voorwaarde.

`CountryScenario` is de basis voor gevechten op een kaart uit `data/maps/`. `MapLayout` leest zo'n JSON-bestand: terrein, obstakels, voorraden en de beginopstelling van beide partijen. `tools/maps/make_maps.py` stelt de kaarten samen en stopt met een melding als iets overlapt of onbereikbaar is. `BaseScenario` en `TestScenario` blijven bestaan als kleine kaarten voor tests.

## Geluid

- `BattleSound` luistert naar de simulatie en speelt geluid af op de plek van het gevecht. Wapens hebben hun geluid in `data/weapons/`.
- `UiSound` speelt meldingen en de achtergrondlus, ook in menu's en tijdens een pauze.
- De meeste geluiden komen uit `tools/audio/make_sounds.py`. Geweren, machinegeweren, scherpschutters en het klaar-signaal van soldaten zijn echte opnames (CC0), geknipt door `tools/audio/make_recordings.py`. De muziek en de klik van het hoofdmenu komen uit `tools/audio/make_menu_music.py`, met opnames van echte instrumenten (CC0). `UiSound.play_click` kiest zelf tussen de klik van het menu en die van het gevecht.
- `LocalSounds` vervangt een geluid door bestanden uit `assets/audio/local/`, als die er staan: `cannon_heavy_1.wav`, `_2.wav` enzovoort. Die map staat niet in de repository, want geluiden van ElevenLabs mogen niet los openbaar staan. `tools/release/build_with_sounds.sh` neemt ze wel mee in een download. Zonder die bestanden klinkt het gewone geluid. Voor de motoren, die blijven doorlopen, is er `replace_loop`.
- Volumes staan in `GameSettings`, bewaard in `user://settings.json`.

## Computertegenstander

`AiPlayer` denkt één keer per seconde na en geeft dezelfde bevelen als een speler. Hij krijgt geen extra geld of snelheid.

- **`BasePlanner`** bouwt in een vaste volgorde, herbouwt wat verloren gaat en houdt overal een doorgang vrij.
- **`ArmyCommander`** traint units, verzamelt ze voor de basis, verdedigt tegen indringers en stuurt steeds grotere aanvallen. Units die er bij het begin staan, blijven op hun post. Met `combines_arms` is minstens de helft van een aanval infanterie en rijden voertuigen in haar tempo mee; elke zoveelste aanval is een offensief. Vanaf `howitzer_seconds` spaart hij voor hoogstens `max_howitzers` Hummels.
- **`FlankPlanner`** zoekt in vrij gevecht een route om de basis van de tegenstander heen naar een van acht kanten, buiten het bereik van zijn verdediging. Een `AttackMarch` brengt de groep van punt naar punt en wacht tot bijna iedereen er is; twee groepen van één offensief vallen tegelijk aan. Welke kant het wordt, volgt uit `ArmyCommander.dice` en de stand van het spel, zodat een geladen spel hetzelfde verloopt.
- **`RaidPlanner`** stuurt af en toe een paar snelle voertuigen naar een vrachtwagen waar geen troepen of geschut bij staan, en haalt ze na één vrachtwagen terug.
- **`AiProfile`** (`data/ai/`) bevat alle waarden, zoals het moment van de eerste aanval en hoe snel het leger groeit.

De aanvallen gebruiken `AttackMoveCommand`: onderweg vecht een unit met wat hij tegenkomt en daarna gaat hij verder.

Een partij is verslagen zonder gebouwen, afgezien van geschut.

## Prestaties

Eerste doel: 100 bewegende units op 60 FPS. Eerst meten, daarna optimaliseren.

## Opslaan

`SimulationWriter` zet een simulatie om in gewone gegevens en `SimulationReader` bouwt haar weer op. Units en gebouwen krijgen een nummer, zodat doelen en schutters bewaard blijven. `GameSaver` voegt camera, doelen, groepen en de computerspeler toe en slaat elke drie minuten vanzelf op. `SaveGames` leest en schrijft de bestanden in `user://saves`.

Krijgt de simulatie een nieuw veld dat het verloop beïnvloedt, zet het dan ook in `SimulationWriter`. `test_saving.gd` vergelijkt een geladen spel met het origineel en faalt anders.

## Campagne

`Campaign` kent de volgorde van de missies en bewaart in `user://campaign.json` welke gehaald zijn. `MissionRecords` bewaart los daarvan per gevecht en per niveau de beste tijd en de meeste extra doelen in `user://records.json`. Een missie is een `MissionScenario`. Naast de beginsituatie levert die:

- **doelen** (`Objective`) en **gebeurtenissen** (`MissionEvent`): een voorwaarde, een wachttijd, een radiobericht en eventueel een actie, elk één keer;
- **`get_outcome()`** voor een eigen einde, zoals een missie zonder basis;
- **`create_tutorial()`** met de stappen van de uitleg;
- briefing, kaartje en slottekst.

`MissionRunner` loopt dit na elke simulatietik na. `RadioPanel` toont de berichten, `TutorialPanel` de uitleg. `LandingSystem` laat boten aanleggen en units uitstappen. `TrainSystem` doet hetzelfde met treinen: het spoor vanaf het eindpunt tot de rand is bezet zolang de trein er is, dus routes lopen er vanzelf omheen. De kaartjes bij de briefing komen uit `tools/maps/make_briefing.py`; draai dat opnieuw als een kaart verandert.

Missies zonder computerspeler sturen de vijand zelf: `EnemyWave` zet op een vast moment een groep neer en `Scenario.command_enemy()` geeft wie stilstaat een nieuw doel. `ZoneHold` telt hoe lang een partij een plek vasthoudt. `Scenario.get_status()` levert de teller voor `StatusPanel`.
