# IRON FRONT – WORLD WAR II

Klassieke isometrische 2D-RTS in de Tweede Wereldoorlog. Eigen assets en namen; geen content uit bestaande games.

- **Engine:** Godot 4.8 (standaardversie, niet .NET), alleen patches binnen 4.8.x overnemen
- **Taal:** GDScript met expliciete types
- **Platformen:** Windows en macOS
- **Huidige release:** 0.44.0 – Testkaart Havenstad met nieuwe gebouwen, landschappen en regels

## Commando's

```
tools/run_tests.sh [pad-naar-godot]
```

Dit importeert het project, draait de tests en start kort de hoofdscene. Vertrouw niet op alleen de exitcode van Godot: die kan 0 zijn terwijl een script niet compileert. Het script controleert daarom ook het log.

GitHub Actions speelt daarnaast de echte game met nagebootste invoer (`tests/visual/`) en bewaart schermafbeeldingen bij de run. Breid dat scenario uit bij nieuwe bediening.

## Werkafspraken

- `main` is stabiel. Push er nooit rechtstreeks naartoe zonder toestemming van Rob.
- Werk op `feature/<release>-<onderwerp>` en integreer via een Pull Request in `develop`.
- Claude mag een Pull Request naar `develop` zelf samenvoegen zodra de tests slagen en de speeltest goed is. Samenvoegen met `main` beslist Rob.
- Zet alleen downloads voor Windows en macOS klaar (`release/<versie>`) als Rob daar voor die build om vraagt.
- Test naar verhouding: bij alleen beeld een voorbeeldplaatje en de gewone tests; verandert ook de kaart, controleer dan of alles bereikbaar blijft; de gevechtstest (`Balans` in GitHub Actions) alleen bij spelregels, waarden, missies of de vijand.
- Laat bij een grotere grafische wijziging eerst één voorbeeld zien voordat alles wordt uitgewerkt.
- Pas de balans niet ongevraagd aan; meld wat opvalt en laat Rob beslissen.
- Geen force pushes of andere destructieve Git-acties zonder toestemming.
- Verwijder geen bestaande bestanden zonder de noodzaak te beoordelen.
- Geen wachtwoorden, tokens of sleutels in de repository. De repository is openbaar.
- Bouw niets voor latere releases. Een werkende game gaat boven extra functies.
- Commit de `.uid`-bestanden die Godot naast scripts maakt; negeer `.godot/`.

## Code

- Input, simulatie, weergave en data blijven gescheiden. Zie `docs/architecture.md`.
- Spellogica rekent in cellen, nooit in pixels. Zie `docs/grid-system.md`.
- Kleine scripts met één verantwoordelijkheid.
- Code en bestandsnamen in het Engels, documentatie en commentaar in het Nederlands.
- Nieuwe logica krijgt een test in `tests/unit/test_*.gd`.

## Besluiten

| Datum | Besluit | Reden |
|---|---|---|
| 2026-12-23 | Godot 4.8 vastgezet | Nieuw project, dus geen migratielast |
| 2026-12-23 | Vlakke kaart, kliffen als obstakel | Hoogte raakt grid, diepte, pathfinding en schootsafstand |
| 2026-12-23 | Units bewegen over het grid, zonder physics-engine | Voorspelbaar en goed testbaar |
| 2026-12-23 | Units kiezen zelf hun animatieframe; AnimationPlayer voor gebouwen en UI | Lichter bij honderden units |
| 2026-12-23 | Resources voor speldata, JSON voor instellingen | Typecontrole in de editor |
| 2026-12-23 | Mobile-renderer | Lichter dan Forward+; we gebruiken alleen 2D. Prestatietest: 117 FPS met 100 units op een M1 Pro |
| 2026-12-23 | Simulatie op een vaste tik van 20 per seconde | Voorspelbaar, los van de framerate en goed testbaar |
| 2026-12-23 | Eigen kleine testrunner | Geen externe afhankelijkheid nodig voor eenvoudige tests |
| 2026-12-23 | Duitse symbolen: alleen Balkenkreuz en neutrale insignes | Voorkomt juridische en platformproblemen |
| 2026-12-23 | Schade hangt af van wapen en pantserklasse (geen, licht, zwaar) | Eenvoudig te balanceren, duidelijke rolverdeling |
| 2026-12-23 | Schoten worden niet door terrein geblokkeerd (vervallen voor gebouwen en muren, zie 2026-12-27) | Snel en toegankelijk; past bij een vlakke kaart |
| 2026-12-23 | Voertuigen hebben een losse koepel met 32 richtingen en vuren rijdend; infanterie vuurt stilstaand | Herkenbaar verschil tussen tanks en infanterie |
| 2026-12-23 | Simulatie meldt gebeurtenissen via signalen; effecten luisteren mee | Gevechtslogica blijft zonder weergave te testen |
| 2026-12-23 | Geld komt van Supply Trucks die vaste voorraadpunten leeghalen | Geeft de speler iets om te veroveren en te beschermen |
| 2026-12-23 | Productie wordt vooraf betaald, annuleren geeft alles terug | Duidelijker dan geleidelijk betalen |
| 2026-12-23 | Units en gebouwen delen de basisklasse `Entity` | Eén gevechtssysteem voor beide |
| 2026-12-23 | Een `Scenario` bepaalt de beginsituatie | Zelfde spelcode voor missies en tests |
| 2026-12-23 | Alle sprites worden met Blender-scripts gerenderd (`tools/art/`) | Eén stijl, reproduceerbaar en volledig eigen werk |
| 2026-12-23 | Terrein wordt door een shader gekleurd in plaats van met losse tegels | Vloeiende overgangen en bewegend water zonder grote atlas |
| 2026-12-23 | Brug is een eigen terreinsoort waarop niet gebouwd mag worden | Een gebouw op de brug zou de kaart afsluiten |
| 2026-12-23 | De computer geeft dezelfde bevelen als de speler en krijgt geen voordelen | Eerlijk, en AI blijft los van de simulatie |
| 2026-12-23 | Sterkte van de computer staat in een `AiProfile` | Eén plek om te balanceren |
| 2026-12-23 | Vrachtwagens kiezen niet vanzelf een voorraad die de vijand bewaakt | Anders rijden ze ongemerkt hun einde tegemoet |
| 2026-12-23 | Testversies worden gebouwd vanaf een branch `release/<versie>` | De tag ontstaat pas bij publiceren door Rob |
| 2026-12-23 | Geluid wordt voorlopig met een script gemaakt (`tools/audio/`) | Gratis en eigen werk; Rob vervangt het later |
| 2026-12-23 | Lettertypen Black Ops One en Barlow Semi Condensed (OFL) | Vrij te gebruiken en mee te leveren |
| 2026-12-23 | Interface wordt in code opgebouwd met `UiStyle` en `MenuPanel` | Eén plek voor vormgeving |
| 2026-12-24 | Voorraden groeien langzaam aan (12 per seconde) | Wie als eerste alles bezet, wint niet meer automatisch |
| 2026-12-24 | Kaarten staan als JSON in `data/maps/` en komen uit `tools/maps/make_maps.py` | Te controleren en te bekijken zonder Godot; basis voor meer kaarten |
| 2026-12-24 | Mortiergranaten vallen op een plek en volgen geen doel | Sterk tegen groepen en geschut, zwak tegen wie beweegt |
| 2026-12-24 | Los geschut heeft een eigen pantserklasse | De mortier moet er goed tegen zijn zonder gebouwen te slopen |
| 2026-12-24 | De Construction Yard kan niet verkocht worden | Voorkomt dat je per ongeluk je basis kwijtraakt |
| 2026-12-24 | M8 Greyhound en Sd.Kfz. 222 als snelle eenheid tegen infanterie | Beide echt gebruikt als verkenner; vullen het gat tussen infanterie en tanks |
| 2026-12-24 | Infanterie graaft zich vanzelf in als een voertuig haar beschiet en ze stilstaat | Overleeft tanks langer; de mortier blijft het middel tegen ingegraven troepen |
| 2026-12-24 | Wie niets tegen een aanvaller kan beginnen, gaat er niet op af | Geweren renden anders kansloos op tanks af |
| 2026-12-24 | Geschut mag tot 14 cellen van de basis, maar telt zelf niet als basis | Vooruitgeschoven verdediging, zonder dat je ermee over de kaart kruipt |
| 2026-12-24 | Molenwieken zijn één platte afbeelding die in het isometrische vlak draait | Vloeiend, met één kleine texture |
| 2026-12-24 | Moeilijkheid past alleen tempo en aanvallen van de computer aan (`Difficulty`) | Zelfde regels en startgeld voor iedereen; één profiel per scenario |
| 2026-12-24 | Een geladen spel moet tik voor tik gelijk verlopen aan het origineel | Harde test (`test_saving.gd`); nieuwe toestand in de simulatie hoort dus in `SimulationWriter` |
| 2026-12-24 | Opgeslagen spel hoort bij één kaart en heeft een controlegetal | Beschadigde of verouderde bestanden worden geweigerd in plaats van half geladen |
| 2026-12-24 | Kraters en wrakken worden niet opgeslagen | Alleen versiering; houdt bestanden klein |
| 2026-12-24 | Opgeslagen spel: beschrijving in JSON, inhoud als exacte Godot-gegevens zonder objecten | JSON rondt getallen af, waardoor een geladen spel anders verliep |
| 2026-12-24 | Campagne van vier missies in Normandië, met verzonnen dorpen; 0.9 bevat missie 1 en 2, 0.10 missie 3 en 4 | Logische opbouw en eerder te testen |
| 2026-12-24 | Kapitein Walker en sergeant Riley vertellen het verhaal via briefing en radio | Vaste gezichten, zonder ingesproken stemmen |
| 2026-12-24 | Missies komen één voor één vrij; troepen gaan niet mee | Vaste beginopstelling is beter te balanceren |
| 2026-12-24 | `MissionRunner` volgt doelen, gebeurtenissen en afloop op de simulatietik | Hoort bij het opgeslagen spel en blijft zonder weergave te testen |
| 2026-12-24 | Landingsboten zitten in de simulatie (`LandingSystem`) | Ze bepalen waar en wanneer units verschijnen |
| 2026-12-24 | De uitleg kijkt alleen mee en geeft zelf geen bevelen (`TutorialGuide`) | Overslaan verandert niets aan het spel |
| 2026-12-24 | Een missie kan het bouwmenu beperken (`Faction.limited_to`) | Nieuwe spelers leren stap voor stap |
| 2026-12-24 | Missie 3 en 4 delen dezelfde plattegrond; in missie 4 is het dorp beschadigd | Herkenbaar, en één plek om de kaart aan te passen |
| 2026-12-24 | In missie 3 en 4 bouwt de vijand niet; golven staan vast per missie (`EnemyWave`) | Spanning is dan te plannen en te balanceren |
| 2026-12-24 | Een plein vasthouden telt in de simulatie (`ZoneHold`); een gevecht zet de klok stil | Wordt mee opgeslagen en werkt voor beide partijen |
| 2026-12-24 | Huizen en andere obstakels zijn neutrale entiteiten met levenspunten; na verwoesting blijft puin waar units over kunnen | Alles kan kapot, met hetzelfde gevechtssysteem |
| 2026-12-24 | Units schieten nooit vanzelf op huizen; dat gebeurt op bevel of door granaten vlakbij | Anders verspillen troepen hun tijd |
| 2026-12-24 | Artillerie (`Barrage`) kondigt elke granaat 2,2 seconden vooraf aan | Eerlijk: de speler kan zijn troepen weghalen |
| 2026-12-24 | Mortar Infantry en M4 Sherman vereisen een Ammunition Depot, ook bij de vijand | Extra keuze in de opbouw en een kwetsbaar doel |
| 2026-12-24 | Wegen, rivieren en akkers zijn vloeiende lijnen in `tools/maps/terrain.py`; de grond wordt per kaart geschilderd in `assets/maps/` | Natuurlijk landschap, terwijl de spellogica in cellen blijft |
| 2026-12-24 | Kaarten verschillen in grootte en hebben elk een eigen sfeerlicht (`Mood`) | Afwisseling tussen missies |
| 2026-12-24 | Infanterie heeft 16 richtingen en 12 loopbeelden | Vloeiender, met beperkte sheets |
| 2026-12-24 | De kaart ronddraaien en twee missie-ideeën zijn uitgesteld, zie `docs/ideas.md` | Eerst op één kijkrichting goed maken |
| 2026-12-24 | Rotsheuvels hebben een grillige vorm uit `tools/maps/hills.py`; die bepaalt het beeld, de geblokkeerde cellen en de diepte per strook | Rechthoekige kliffen pasten niet in het landschap |
| 2026-12-24 | Helemaal uitgezoomd kijkt de speler tussen de wolken door (`clouds.gdshader`); het midden van het beeld blijft vrij van dikke wolken | Sfeer, zonder het spel te hinderen |
| 2026-12-24 | Infanterie loopt tussen bomen door en heeft er dekking (40% minder schade); voertuigen kunnen er niet in. Geldt op alle kaarten | Eén regel voor elk bos, dus voorspelbaar |
| 2026-12-24 | Zware inslagen vellen bomen en maken zo een weg voor voertuigen | Bos is een obstakel dat je kunt openbreken |
| 2026-12-24 | Hinderlagen zijn alleen van de vijand en staan vast per missie (`AmbushSystem`) | Geen algemene oorlogsmist nodig; units met meer `sight` zien ze eerder |
| 2026-12-24 | Soldaten in een halftrack staan in `Unit.passengers` en niet op de kaart; bij een wrak springen ze er gewond uit | Eenvoudig te bewaren, en vervoeren blijft de moeite waard |
| 2026-12-24 | Luchtaanval: gratis, met 150 seconden wachttijd. In vrij gevecht via het munitiedepot, in missies via het verhaal | Sterk middel, maar zelden inzetbaar |
| 2026-12-24 | Hospik, halftrack en luchtaanval komen pas in missie 5; eerdere missies blijven zonder (`get_later_products`) | Balans van missie 1 tot en met 4 blijft gelijk |
| 2026-12-24 | Het treinstation wordt missie 6, als strategische plek waar de missie daarna verdergaat | Keuze van Rob |
| 2026-12-24 | Hinderlagen zijn op Gemiddeld en Moeilijk groter en hebben minstens één Panzerschreck | Wens van Rob; voertuigen vooruit is dan ook een risico |
| 2026-12-24 | Treinen zitten in de simulatie (`TrainSystem`); het spoor gaat zes seconden van tevoren dicht en wie erop staat stapt opzij | Niemand wordt ongemerkt overreden, en routes lopen er vanzelf omheen |
| 2026-12-24 | Zolang de vijand het seinhuis heeft, brengt een trein steeds nieuwe troepen; daarna moet het station standhouden tot de eigen trein er is | Keuze tussen eerst de aanvoer stoppen of meteen het station |
| 2026-12-24 | Station en seinhuis zijn onverwoestbaar | Strategische plek; de volgende missie begint daar |
| 2026-12-24 | Op spoor mag niet gebouwd worden; rijdende treinen zijn geen doelwit | Eenvoudig en duidelijk |
| 2026-12-25 | Lage mist (`GroundMist`) bestaat uit één strook per rij cellen die meesorteert op diepte; lichtflitsen kleuren haar kort | Boomtoppen steken erbovenuit. Volumetrische mist van Godot werkt alleen in 3D met Forward+ |
| 2026-12-25 | Luchtafweer (`air_defense_range`) haalt een vliegtuig neer waarvan het doel binnen bereik ligt; het bereik is te zien bij het kiezen van een doel | Kanonnen in het bos zijn niet meer met alleen wachten uit te schakelen |
| 2026-12-25 | Een trein rijdt na het uitladen vooruit door naar de andere kant van de kaart; daarvoor gaat het hele spoor dicht | Een trein hoort niet achteruit weg te rijden |
| 2026-12-25 | Missie 6 ligt van west naar oost: basis, bezet dorp Valcourt, seinhuis, station; om het dorp heen mag | Langere missie, en het station ligt achter het seinhuis |
| 2026-12-25 | Panelen, knoppen, iconen en de titel zijn getekende platen uit `tools/art/interface.py`; `UiStyle` is de enige plek die ze gebruikt | Vlakke knoppen pasten niet bij het landschap; zo blijft alles één stijl |
| 2026-12-25 | Geselecteerde units staan per soort op een kaart met plaatje, aantal en levensbalk (`UnitCard`) | In één oogopslag zien wat er is geselecteerd en hoe het ervoor staat |
| 2026-12-25 | Onder de helft van zijn conditie krijgt een gebouw een eigen beschadigd beeld (`<naam>_damaged`), met dezelfde maat als het hele | Schade is in één oogopslag te zien, en diepte en selectie blijven kloppen |
| 2026-12-25 | Wind, boomsoorten, grondversiering en leven in de basis (`Wind`, `GroundProps`, `BuildingLife`) zijn alleen beeld | De simulatie en het opgeslagen spel veranderen er niet door |
| 2026-12-25 | Explosies, vuur, rook en stof komen uit een kleine gassimulatie (`tools/art/fluid.py`) en blijven gewone sprite sheets | Echte kolken en vlammen, zonder extra rekenwerk tijdens het spelen |
| 2026-12-25 | De hoofden van Walker en Riley komen uit het basismodel van MakeHuman (CC0), vervormd in `tools/art/faces.py`; kleding, haar en hoofddeksels zijn eigen werk | Rob wilde echte mensen; zelf gevormde hoofden bleven poppen |
| 2026-12-25 | Missie 5 is gewonnen als de hele basis bij de houwitsers veroverd is; de houwitsers zelf kunnen niet kapot (`can_be_destroyed`) | Wens van Rob: vanaf missie 6 schieten ze voor de speler |
| 2026-12-25 | Wie die basis binnenkomt of beschiet, krijgt tanks en infanterie uit de buurt op zich af; `DEFENCE_REACH` bepaalt van hoe ver | Ze bleven staan. De hele basis tegelijk was in proefgevechten niet te winnen |
| 2026-12-25 | Houwitsersteun (`ArtillerySupport`, H) komt van een Command Post, die een Ammunition Depot vereist; in missie 6 en in vrij gevecht | Vervangt de luchtsteun, keuze van Rob |
| 2026-12-25 | Luchtsteun en luchtafweer zitten in geen enkel gevecht meer, maar code, data en beelden blijven | Rob wil ze in latere missies gebruiken |
| 2026-12-25 | Infanterie herstelt langzaam (0,5 per seconde) zolang haar partij een First Aid Post heeft; hospikken vereisen die post ook | Geldt voor beide partijen; een hospik in de buurt gaat veel sneller |
| 2026-12-25 | De hulppost en de hospik hebben een rood kruis op wit | Keuze van Rob: het spel is alleen voor eigen gebruik. Bij openbaar uitgeven opnieuw bekijken, want het teken is wettelijk beschermd. Op 2026-12-27, bij de eerste download om te delen, koos Rob opnieuw voor het rode kruis |
| 2026-12-25 | Op kaarten met alleen meertjes golft het water nauwelijks (`calm_water` in de kaart) | De grote golven pasten alleen bij zee en rivieren |
| 2026-12-25 | Elke voordeur krijgt een paadje dat zelf de kortste vrije route naar weg, plein of erf zoekt (`tools/maps/paths.py`); het is alleen grondverf (`paint_d`) | Gebouwen horen zo bij de kaart, terwijl cellen, balans en opgeslagen spellen gelijk blijven |
| 2026-12-25 | Gebouwen worden gerenderd boven een onzichtbare bodem met minder hemellicht, en hun schaduwbestand is donkerder tegen de muur (`ground_light`, `CONTACT`) | Meer diepte zonder extra rekenwerk tijdens het spelen |
| 2026-12-25 | Hooi, riet en korenschoven bestaan uit duizenden losse halmen (`tools/art/hay.py`) | Gladde vormen oogden flets; één plek voor alle stro en riet |
| 2026-12-25 | Missie 3, 4 en 5 zijn iets zwaarder op Gemiddeld en Moeilijk; Makkelijk blijft gelijk | Wens van Rob |
| 2026-12-25 | Elke Amerikaanse eenheid en elk gebouw heeft een Duitse tegenhanger met dezelfde prijs, bouwtijd en conditie (`test_equal_sides.gd`) | Wens van Rob: beide partijen hetzelfde, elk in de eigen historische uitvoering |
| 2026-12-25 | Panzer II Luchs tegenover de Stuart, Sd.Kfz. 251 tegenover de M3 Halftrack; de wapens hebben een eigen naam maar dezelfde waarden | Beide reden in 1944 in Normandië; eerlijk te balanceren |
| 2026-12-25 | De computer schiet zijn houwitsers alleen op doelen die zijn gebouwen of aanvallers kunnen zien, en niet vlak bij eigen troepen (`ArtilleryPlanner`) | Zelfde kennis als de speler |
| 2026-12-25 | In de missies bouwt de vijand nog steeds niet meer dan voorheen; de nieuwe eenheden vervangen daar vooral een deel van zijn troepen (`_squad`, `_scouts`) | Keuze van Rob: elke missie houdt haar eigen opzet |
| 2026-12-25 | Buiten de kaart ligt het spiegelbeeld van de rand, dat in nevel verdwijnt (`Outskirts`); huizen worden niet gespiegeld | De harde zwarte rand haalde je uit het spel; er is geen extra kaart voor nodig |
| 2026-12-25 | Graan staat rechtop en wordt platgelopen (`CropField`); het is alleen beeld en wordt niet opgeslagen | Leven op het land, terwijl balans en opgeslagen spellen gelijk blijven |
| 2026-12-25 | Branding en nat zand volgen de afstand tot de vloedlijn in `paint_d`; kraters en wrakstukken op het strand houden niemand tegen | Het strand was leeg, maar de missie moet hetzelfde blijven |
| 2026-12-25 | Ontploffingen zijn een korte flits, kort vuur en dan een rookzuil, met een schokgolf en een schroeiplek op de grond | De ronde vuurballen verborgen de tank en hadden geen kracht |
| 2026-12-25 | De briefing is een kaartentafel over het hele scherm; de foto's zijn opnames uit het spel zelf (`tools/art/recon_photos.gd`) | Rustiger, en alles blijft eigen werk |
| 2026-12-25 | Wat nog niet gebouwd kan worden, staat klein in het bouwmenu, met de reden in de tooltip | Minder druk; wat je kunt bouwen valt op |
| 2026-12-25 | De tank in het startmenu is een eigen, fijn model (`tools/art/hero_tank.py`) | De spelmodellen zijn van dichtbij te grof |
| 2026-12-25 | Nieuwe bomen, struiken en ruïnes zijn varianten van bestaande obstakels (`ObstacleType.variants`), gekozen met een hash van de cel | Kaarten, balans en opgeslagen spellen blijven gelijk, en er ontstaan geen rijen van dezelfde boom |
| 2026-12-25 | Elk gebouw behalve geschut heeft een omheind erf van één rij aan de voorkant (`yard` in `BuildingType`), dat de grond bezet houdt | Keuze van Rob: losse spullen rond gebouwen liepen door elkaar en lagen op de route van vrachtwagens. Vervangt de aankleding uit 0.18.0 |
| 2026-12-25 | `footprint` blijft het gebouw zelf, `get_size` en `get_area` zijn met erf; schoten mikken op het gebouw en units verschijnen op dezelfde plek als voorheen | Beeld, bereik en balans verschuiven zo niet mee |
| 2026-12-25 | Gebouwen uit een opgeslagen spel van vóór 0.18.1 houden geen erf (`Building.has_yard`) | De grond ervoor kan bezet zijn; zo blijft het spel te laden |
| 2026-12-25 | Troepen krijgen geen lichtrandje en geen andere kleuren | Keuze van Rob na een voor-en-nabeeld |
| 2026-12-25 | Missie 7: het vliegveld bij Varencourt. Bombardementen worden met sirene en rode cirkels aangekondigd en raken om en om troepen en basis | Wens van Rob; met opletten zijn ze te ontwijken |
| 2026-12-25 | De radarpost veroveren schrapt de helft van de luchtaanvallen en waarschuwt eerder; minder heel gebleven toestellen op de grond betekent kleinere aanvallen | Wens van Rob: verkennen en omrijden wordt beloond |
| 2026-12-25 | 40mm AA Gun en Duitse flak zijn gelijkwaardig en komen alleen in missie 7 voor; de Duitse flak schiet daar niet, want de speler heeft geen vliegtuigen | Eerdere missies en vrij gevecht houden hun balans |
| 2026-12-25 | Voertuigen rijden hekken plat (`is_crushable`), infanterie moet door een poort of een gat | Een hek dat tanks tegenhoudt voelt verkeerd |
| 2026-12-25 | Hangars, toren, radar en landingsbaan zijn onverwoestbaar; geparkeerde vliegtuigen tellen niet als basis (`is_bystander`) | Missie 8 begint op dit vliegveld |
| 2026-12-25 | De eigen Radar Post is klaar, maar staat nog in geen bouwmenu | Wens van Rob: pas in latere missies te bouwen |
| 2026-12-25 | Een weggestuurde vrachtwagen gaat weer aan het werk met een rechtsklik op een voorraad of eigen Supply Depot, ook op het dak (`SupplyPicker`); de muis wordt dan een hand | Wens van Rob: alleen de grond eronder telde, dus klikken op het gebouw stuurde de wagen ernaast |
| 2026-12-25 | Missies krijgen grotere kaarten en extra doelen met gevolg, op Makkelijk ook meer vijanden; missie 1 is de proef | Wens van Rob: Makkelijk was te makkelijk, ook door de kleine kaarten. Volgorde: 1, 7 (alleen Makkelijk), 3 en 4, 2, en 5 en 6 nadat hij ze heeft gespeeld |
| 2026-12-25 | Missie 1 is gewonnen zodra strand, doorgang, Saint-Clair en de commandopost veroverd zijn; mortieren en parachutisten zijn extra | Op een grote kaart is de laatste vijand zoeken niet leuk |
| 2026-12-26 | In missie 1 beschiet een schip op afroep een plek (`has_naval_support`, H), met dezelfde granaten en wachttijd als de houwitsers; er landt ook een hospik mee en er zijn twee extra mortieren | Keuze van Rob: bunkers waren te sterk tegen infanterie. De andere missies veranderen niet mee |
| 2026-12-26 | Missie 3 en 4 hebben een grotere kaart met elk twee extra doelen met gevolg; op Makkelijk iets meer vijanden, maar geen extra geschut | Goedgekeurd voorstel van Rob; in missie 1 bleek geschut al snel te sterk tegen infanterie |
| 2026-12-26 | Een brug kan weg (`Simulation.blow_bridge`): de cellen worden water en staan in het opgeslagen spel | De vijand moet dan echt omlopen, zonder aparte regels per golf |
| 2026-12-26 | Waarnemers in missie 4 blijven op hun plek en tellen niet mee voor de laatste aanval | Een extra doel mag het winnen niet tegenhouden |
| 2026-12-26 | Missie 2 heeft een grotere kaart met twee extra doelen met gevolg: de zuidelijke brug en de brandstofopslag; alleen op Makkelijk zijn de aanvallen daar groter | Goedgekeurd voorstel van Rob |
| 2026-12-26 | Een missie stuurt het leger van de computer bij via `Scenario.direct_army`: tussenpunten voor aanvallen en eenheden die niet meer gemaakt kunnen worden | Volgt elke seconde uit de stand van het spel en hoeft dus niet apart bewaard te worden |
| 2026-12-26 | Missie 5 heeft een grotere kaart met twee extra doelen met gevolg: de uitkijktoren (helft van de salvo's weg) en het munitiekonvooi (elk derde salvo weg); de hinderlagen zijn op Makkelijk groter, zonder Panzerschreck | Goedgekeurd voorstel van Rob |
| 2026-12-26 | Het konvooi rust vijf minuten op een open plek en is ook bij de houwitsers nog te vernietigen; de stand volgt uit de vrachtwagens zelf | Het doel blijft altijd haalbaar en hoeft niet apart bewaard te worden |
| 2026-12-26 | De basis in missie 6 ligt aan de rand van dicht bos (`deep_forest` met `reach`), met het bospad uit missie 5 erheen | Wens van Rob: de missies lopen zo in elkaar over |
| 2026-12-26 | De munitiewagons in missie 6 zijn gewone obstakels (`is_explosive`) buiten het stationsgebied; zonder wagons is de laatste tegenaanval half zo groot | Extra doel uit het voorstel; ook met de houwitsers te raken |
| 2026-12-26 | Wie op een brug of in een smalle straat bondgenoten ophoudt, schuift op (`GiveWay`), en niemand rijdt nog ver om vanwege stilstaande units (`MAX_DETOUR`); geldt voor beide partijen | Wens van Rob: de voorste tank hield de rest tegen en werd kapotgeschoten |
| 2026-12-26 | Missie 8: het kasteel in de sneeuw, op 21 december 1944 vanaf het vliegveld uit missie 7. Alleen het kasteel is nodig om te winnen; Montreval, brandstof en tankcolonne zijn extra | Wens van Rob; in juni, vier dagen na missie 7, ligt er geen sneeuw |
| 2026-12-26 | Sneeuw is alleen beeld: `Season.dress` kiest de afbeelding met dezelfde naam uit `assets/sprites/snow/`, en de shader dekt de grond af (`Scenario.has_snow`) | Zelfde maten en ankers, dus kaarten, balans en opgeslagen spellen veranderen niet |
| 2026-12-26 | Luchtsteun komt van eigen Thunderbolts op de grond (`is_aircraft`): met drie 150 seconden wachten, met twee 200, met één 300. Een neergehaald toestel is weg, een nieuw kost geld | Wens van Rob |
| 2026-12-26 | De speler kiest tussen bommen (F, tegen tanks en gebouwen) en boordwapens (G, tegen soldaten); ze delen één wachttijd | Wens van Rob |
| 2026-12-26 | Staat er een vijand op het vliegveld en niemand van de speler, dan is er geen luchtsteun; de missie gaat door | Wens van Rob |
| 2026-12-26 | De Radar Post vraagt een Ammunition Depot in plaats van een Command Post, en meldt in missie 8 waar en wanneer de volgende aanval komt | In missie 8 is er geen Command Post: de houwitsers hebben er geen bereik |
| 2026-12-26 | Wie het park van het kasteel binnenkomt, krijgt twee keer een reserve op zich af; zolang komen er geen aanvallen op de basis | Het kasteel moet het zwaarste gevecht van de missie zijn |
| 2026-12-26 | `Unit.tag` is een groepsnaam waar een missie units later aan herkent; hij staat in het opgeslagen spel | De tankcolonne moet te volgen zijn tussen gewone tanks |
| 2026-12-26 | Om het kasteel staat ruim een muur met vier poorten (`castle_wall`); de muur kan kapot, de torens niet. Er staat verdediging bij elke poort | Wens van Rob |
| 2026-12-26 | Kasteel en kasteelmuur krijgen geen spiegelbeeld buiten de kaart (`is_landmark`) | Een tweede muur achter de rand viel op |
| 2026-12-26 | Gebouwen staan niet meer op een plaat: beton, aarde en stoep doven grillig uit en tegen de muren ligt aarde met gras (`tools/art/grounding.py`), vanzelf bij elk gebouw | Wens van Rob, naar het voorbeeld van het kasteel; maten en ankers blijven gelijk, dus balans en opgeslagen spellen ook |
| 2026-12-26 | In missie 8 ligt Montreval twintig cellen verder van de basis; de kaart is daarvoor breder gemaakt | Wens van Rob: de basis lag te dicht op het eerste dorp |
| 2026-12-26 | Elke derde aanval in missie 8 rijdt via `AIRFIELD_DETOUR` om de basis heen naar het vliegveld; `Unit.tag` houdt bij wie dat zijn | Rechtstreeks liepen ze zich vast op de basis, zodat het vliegveld nooit werd aangevallen |
| 2026-12-26 | Een partij heeft hoogstens drie Thunderbolts (`max_owned`, wat in aanbouw is telt mee); de wachttijd staat bij de knop voor bommen | Keuze van Claude: een vierde kostte geld en deed niets |
| 2026-12-27 | Wie uit zichzelf op een doel zonder wapen schiet, schakelt om naar een gewapende vijand binnen bereik waar zijn wapen iets tegen doet. Een doel dat de speler aanwijst, blijft staan | Wens van Rob: troepen lieten zich neerschieten terwijl ze op een fabriek vuurden. Geldt voor beide partijen |
| 2026-12-27 | P pauzeert; de prestatietest werkt alleen nog op de testkaart | Eén toets zette midden in een missie tientallen units neer |
| 2026-12-27 | Gevaar en goed nieuws staan apart in beeld (`AlertFeed`), en `AttackAlarm` bepaalt per soort en per plek hoe vaak een aanval gemeld wordt. Troepen melden zich alleen als ze buiten beeld zijn | "Luchtsteun gereed" hield een waarschuwing over de basis tegen |
| 2026-12-27 | Bevelen achter elkaar staan per unit in `Unit.orders` en gaan mee in het opgeslagen spel; ieder gaat verder zodra hij zelf klaar is | Geen aparte groepen nodig in de simulatie |
| 2026-12-27 | Wie positie houdt (`is_holding`) schuift ook niet op voor bondgenoten; alleen in een doodlopende situatie wisselen ze van plaats | Anders duwt je eigen colonne een verdediging weg |
| 2026-12-27 | Brons, zilver en goud staan voor Makkelijk, Gemiddeld en Moeilijk; extra doelen zijn sterren. Beste tijden staan per niveau in een eigen bestand (`MissionRecords`) | De voortgang van de campagne blijft los en verandert niet van vorm |
| 2026-12-27 | Vrij gevecht kiest uit drie kaarten: die van het oude vrije gevecht, van First Strike en van missie 2 | Keuze van Rob; deze kaarten hebben al plaats voor twee bases |
| 2026-12-27 | Op Drie bruggen en Achter de kust begint de speler met twee tanks en bouwt de computer rustiger op (`medium_large_map.tres`) | Keuze van Claude: met de waarden van Akkerland verloor de testspeler daar bijna altijd op Gemiddeld |
| 2026-12-27 | Na het bouwen van een Command Post telt de houwitsersteun eerst de hele wachttijd af; zonder post staat er niets klaar. Geldt voor beide partijen | Wens van Rob |
| 2026-12-27 | Past het bouwmenu niet boven de minimap, dan worden de knoppen lager (`BuildPanel._fit`) | In missie 7 en 8 viel de onderste rij, met de M4 Sherman, achter het kaartje |
| 2026-12-27 | In vrij gevecht en First Strike valt de computer eerder aan, eerst met alleen infanterie en vanaf `armor_seconds` ook met voertuigen; elke derde aanval is een groot offensief (`offensive_every`) | Wens van Rob: op Makkelijk was het sparen en in één keer de basis vernietigen. De missies houden hun eigen aanvallen |
| 2026-12-27 | Voertuigen en infanterie van één aanval houden het tempo van de langzaamste (`AttackMoveCommand.pace`) tot ze een vijand zien, en minstens de helft is infanterie | Wens van Rob: voertuigen kwamen eerder aan dan de soldaten |
| 2026-12-27 | M4 Sherman en Panzer IV kosten 20 seconden bouwtijd, ook in de missies | Akkoord van Rob; bij 15 seconden bleef geld de rem en veranderde er bijna niets |
| 2026-12-27 | In vrij gevecht begint de speler met twee M5 Stuarts in plaats van M4's | Wens van Rob |
| 2026-12-27 | Gebouwen en hoge muren houden schoten tegen (`blocks_fire`, `LineOfFire`), voor beide partijen; alleen mortieren en wat van boven komt gaan eroverheen | Wens van Rob: tanks en infanterie schoten dwars door huizen en de kasteelmuur. Lage tuinmuurtjes, heggen, bomen, wagons en rotsen houden niets tegen (keuze van Claude) |
| 2026-12-27 | Sniper en Scharfschütze: één schot is raak op elke soldaat, ook ingegraven of in het bos, op 9 cellen en met 4 seconden herladen; met 30 conditie sterven ze snel. Beide partijen, in vrij gevecht, First Strike en vanaf missie 5; de vijand in missies krijgt ze nog niet | Wens van Rob; prijs, eis (Ammunition Depot) en missies zijn keuzes van Claude |
| 2026-12-27 | Een scherpschutter kiest uit zichzelf alleen infanterie (`picks_infantry`) en bewaart anders zijn schot; op tanks en gebouwen schiet hij alleen op bevel of bij het oprukken | Anders staat hij te herladen als de soldaten komen |
| 2026-12-27 | Eigen units houden een gebouw niet tegen: ze gaan eerst van de bouwplek af en daarna begint het bouwen (`SiteSystem`). Vijanden houden het wel tegen; de computer kiest zelf nog steeds een lege plek | Wens van Rob; zo verandert de balans niet |
| 2026-12-27 | De Power Plant is een aggregaat op een aanhanger geworden (`tools/art/generator.py`), in het menu Field Generator; bestanden en code heten nog `power_plant` | Wens van Rob: een centrale bouwen tijdens een oorlog voelt verkeerd. Kosten, stroom, maat en conditie blijven gelijk, en oude opgeslagen spellen blijven te laden |
| 2026-12-27 | Infanterie behalve mortieren kan huizen bezetten (`GarrisonSystem`, `garrison_size`), hoogstens vier per huis. Binnen is niemand te raken; het huis vangt alle schade op en wie erin zit komt er bij instorten met de helft van zijn conditie uit | Wens van Rob; hij koos alle spelregels zelf |
| 2026-12-27 | Geweren en machinegeweren hebben tegen bezette huizen een eigen schadefactor (`against_garrison`), bij elk formaat huis even sterk; de speler geeft dat bevel zelf, de computer doet het vanzelf | Wens van Rob: in de eerste missies mogen huizen geen onneembare forten zijn |
| 2026-12-27 | Geweer en bazooka schieten vanuit een huis één cel verder, een sniper niet (`gains_reach_indoors`) | Akkoord van Rob; een sniper schiet al ver |
| 2026-12-27 | De vijand bezet huizen met soldaten die er al waren: hooguit 2, 4 of 6 huizen op Makkelijk, Gemiddeld en Moeilijk, met 2, 3 of 4 man (`HousePlanner`). Niet in missie 1, 4 en 5 | Akkoord van Rob voor missies met dorpen; in missie 4 verdedigt de speler het dorp en in missie 5 is er geen (keuze van Claude) |
| 2026-12-27 | Een sleepkader of E kiest niemand die in een huis zit; een klik op het huis wel | Keuze van Claude: anders loopt een verdediging bij elk bevel naar buiten |
| 2026-12-27 | M12 GMC en Hummel: houwitsers op rupsbanden met bereik 14, minimaal 5 en één zware granaat per 8 seconden; ze schieten over gebouwen heen, staan daarbij stil en hebben de helft van de conditie van een M4. Beide partijen zijn gelijk | Wens van Rob; hij koos geen limiet voor de speler, omdat ze traag en kwetsbaar zijn |
| 2026-12-27 | Het Engineering Centre vraagt een War Factory en een Ammunition Depot en geeft alleen de M12 vrij. Te bouwen in vrij gevecht, First Strike en missie 8 | Akkoord van Rob; missie 1 tot en met 7 blijven even zwaar |
| 2026-12-27 | De computer heeft in vrij gevecht en First Strike vanaf twaalf minuten hoogstens 1, 2 of 3 Hummels; hij bouwt het gebouw ervoor pas dan, en spaart alleen als hij al een tank en genoeg infanterie heeft en niemand zijn basis aanvalt. In missie 8 heeft hij ze niet | Aantallen akkoord van Rob; het tijdstip en het sparen zijn keuzes van Claude |
| 2026-12-27 | Een voertuig met wapen maar zonder koepel draait helemaal naar zijn doel (`_turn_hull`); de stand van de loop (`gun_poses`) is alleen beeld | Zo staan deze houwitsers ook echt opgesteld |
| 2026-12-27 | Missie 7 speelt op 14 oktober 1944 in de Ardennen; de campagne heet "Van Normandië tot de Ardennen" | Keuze van Rob: missie 7 in juni en missie 8 in december lagen op hetzelfde vliegveld een half jaar uit elkaar. De precieze datum is een keuze van Claude |
| 2026-12-27 | Elk scenario heeft een seizoen (`Scenario.get_season`); de herfst heeft eigen beelden in `assets/sprites/autumn/` en is alleen beeld. Graan is dan gemaaid | Wens van Rob: herfstachtige bomen. Kaart, balans en opgeslagen spellen blijven gelijk |
| 2026-12-27 | De schemering in missie 7 is iets warmer van kleur | Keuze van Claude: in het koele licht werd het herfstblad grauw |
| 2026-12-27 | Na elk gevecht komt er een verslag (`BattleReport`): verliezen per soort en de waarde van beide legers per halve minuut. Het staat op het eindscherm en in `user://battle_reports.json` (`BattleArchive`, hoogstens 200) | Keuze van Rob; zo is de moeilijkheid op echte gevechten af te stellen |
| 2026-12-27 | Het eindscherm vraagt met één klik hoe het gevecht was. "Rustig aan gedaan" (`relaxed`) en een leeg antwoord tellen niet mee bij het afstellen | Rob speelt soms bewust rustig; aan de cijfers zelf is dat niet te zien |
| 2026-12-27 | "Goed tegen" en "Slecht tegen" bij de knoppen volgen uit de schadefactoren van het wapen (`Matchup`): goed vanaf 0,9, slecht tot en met 0,5 | Keuze van Rob; de uitleg klopt zo ook na een wijziging in de waarden |
| 2026-12-27 | De laatste veertig voertuigwrakken blijven liggen en gevallen soldaten een minuut. Een wrak verdwijnt als er na 45 seconden een voertuig overheen rijdt, of als er een gebouw, trein of landend vliegtuig op die plek komt | Keuze van Rob; het opruimen is een keuze van Claude, zodat wegen en de basis netjes blijven |
| 2026-12-27 | Briefing en radioberichten zijn terug te lezen in het pauzemenu; `MissionRunner.messages` gaat mee in het opgeslagen spel | Keuze van Rob: wie een bericht miste, was het kwijt |
| 2026-12-27 | Een bezet huis telt voor elk wapen als 300 conditie, hoe groot het ook is (`HELD_HOUSE_HEALTH`): één Sherman heeft er 14 seconden voor nodig, vier geweren 9. Geldt voor beide partijen; een leeg huis houdt evenveel uit als eerst | Wens van Rob: troepen in gebouwen waren te sterk. Vooral boerderijen en kerken hielden veel te lang stand. Met 240 vond hij ze net iets te zwak |
| 2026-12-27 | In vrij gevecht trekt een deel van de aanvallen om de basis heen (`flank_chance`, `FlankPlanner`), en op Gemiddeld en Moeilijk komt een groot offensief van twee kanten tegelijk. De eerste aanval neemt altijd de kortste weg | Keuze van Rob uit de beoordeling: de vijand kwam steeds uit dezelfde hoek. First Strike en de missies houden hun aanvallen |
| 2026-12-27 | Snelle voertuigen overvallen in vrij gevecht vrachtwagens die niemand bewaakt (`RaidPlanner`): 1, 2 of 3 op Makkelijk, Gemiddeld en Moeilijk, vanaf 12 of 8 minuten; na één vrachtwagen gaan ze terug | Keuze van Rob; een paar soldaten of geschut in de buurt is genoeg om het te voorkomen |
| 2026-12-27 | Blijft er geld liggen, dan bouwt de computer een groter leger (`surplus_army`), en als de kas later leeg dreigt te raken extra vrachtwagens (`extra_trucks`). Niet op Makkelijk | Keuze van Rob; na een kwartier was hij blut en werden zijn aanvallen kleiner |
| 2026-12-27 | Elk nieuw gevecht krijgt een eigen getal (`ArmyCommander.dice`) dat in het opgeslagen spel staat | Aanvallen verschillen per potje, terwijl een geladen spel gelijk blijft verlopen |
| 2026-12-27 | M4, M5, Panzer IV en Luchs zijn kwetsbaar van opzij (30% meer schade) en van achteren (60%), voor beide partijen (`FlankArmor`, `has_weak_flanks`). Alleen kanonnen en raketten tellen mee, en de rompstand telt, niet de koepel | Keuze van Rob, zodat omtrekken loont; de getallen zijn keuzes van Claude. In proefgevechten bleven de missies even zwaar |
| 2026-12-27 | Een stilstaande tank draait 40 graden per seconde zijn voorkant naar zijn doel | Keuze van Claude: anders bepaalt de laatste rijrichting toevallig hoe kwetsbaar een verdediging is. Van twee kanten aanvallen blijft lonen |
| 2026-12-27 | Oranje pijltjes boven een geraakte tank: één van opzij, twee van achteren (`FlankMark`) | De speler moet zien dat omtrekken werkt |
| 2026-12-27 | Luchtafweer van beide partijen neemt één cel in, net als ander geschut, en heeft een klein zoeklicht (`FlakLamp`) dat de lucht afzoekt en een vijandelijk vliegtuig in de buurt volgt. Bereik, prijs en conditie zijn gelijk gebleven | Wens van Rob: de stelling was te groot op de kaart. Het zoeklicht is alleen beeld; zonder stroom gaat het uit (keuze van Claude) |
| 2026-12-27 | First Strike en Drie bruggen staan in de herfst, met de kleuren van missie 7 en gemaaid graan. Ook de rotsheuvels hebben een herfstbeeld, dus ook die in missie 7 | Akkoord van Rob: beide spelen volgens hun tekst in het najaar. De heuvels zijn een keuze van Claude; ze bleven felgroen tussen de bomen |
| 2026-12-27 | Troepen kiezen eerst een doel waar hun wapen goed tegen is, ook als iets anders dichterbij staat (`TargetChoice`), en schakelen daar ook naar om. De keuze volgt uit de schadefactoren: goed vanaf 65% van het beste effect, slecht onder 20%. Geldt voor beide partijen; een doel dat de speler aanwijst, blijft staan | Keuze van Rob: een bazooka eerst op tanks, een geweer eerst op infanterie. De grenzen zijn keuzes van Claude |
| 2026-12-27 | Wie samen oprukt (Q) houdt het tempo van de langzaamste en wacht op wie achterblijft (`AttackMoveCommand.keeps_together`, `MarchSystem`), ook voorbij tussenpunten. Bij een gat rijdt de voorhoede op 35% en haalt de rest op eigen snelheid in; niemand staat ooit helemaal stil | Keuze van Rob. Helemaal wachten kan een groep laten vastlopen op een brug |
| 2026-12-27 | Gewoon verplaatsen en aanvallen met de rechtermuisknop laten iedereen zijn eigen snelheid houden. De computer houdt groepen bij elkaar in vrij gevecht en First Strike; de aanvallen in de missies blijven zoals ze waren | Keuze van Claude: terugtrekken moet snel kunnen, en de zwaarte van de missies wordt apart afgesteld |
| 2026-12-27 | Soldaten in een halftrack blijven na het laden bij hun aanval (`SimulationWriter._write_members`) | De computer raakte ze kwijt, waardoor een geladen spel anders verliep |
| 2026-12-27 | In missie 8 ligt de basis binnen de hekken van het vliegveld; elke derde aanval komt door de zuidpoort. De kaart is daardoor smaller | Wens van Rob: het vliegveld nam veel ruimte in |
| 2026-12-27 | Alle eigen Thunderbolts vliegen samen naast elkaar, stijgen zichtbaar op en landen weer (`FlightPath`). Onderweg zijn ze op de grond niet te raken, en op de startbaan mag niet gebouwd worden | Akkoord van Rob: het vliegtuig voegde te weinig toe |
| 2026-12-27 | De luchtafweer bij Montreval uitschakelen is een extra doel; daarna volgt een gratis aanval zonder wachttijd, net als bij het kasteel | Akkoord van Rob |
| 2026-12-27 | Een zwaar kanon achter het kasteel (`german_siege_gun`) beschiet troepen bij Montreval tot het vernietigd is | Akkoord van Rob: een doel dat vooral met vliegtuigen te bereiken is |
| 2026-12-27 | Eigen bommen die op een brug gericht zijn, slaan hem weg (`_break_bridges`), in elk gevecht met eigen vliegtuigen; zonder de brug bij Montreval komen de aanvallen uit het kasteel | Akkoord van Rob; de speler kan er zelf ook niet meer over |
| 2026-12-27 | Geweren, machinegeweren, scherpschutters en het klaar-signaal van soldaten zijn echte opnames uit The Free Firearm Sound Library (CC0) | Keuze van Rob na luisteren: de gemaakte geluiden klonken blikkerig |
| 2026-12-27 | Geluiden van ElevenLabs (kanonnen, bazooka, mortier met fluit, houwitser, scherpschutter, explosies, instorten, motoren, gebouw klaar en voertuig klaar) staan alleen op Robs Mac in `assets/audio/local/` (`LocalSounds`), niet in de repository | De voorwaarden verbieden losse geluidsbestanden openbaar aan te bieden. De repository privé maken zou te weinig testminuten bij GitHub overlaten |
| 2026-12-27 | Soldaten, voertuigen en gebouwen hebben elk een eigen klaar-signaal | Wens van Rob |
| 2026-12-27 | Het hoofdmenu heeft muziek met een trompet en zachte trommels, en een klik is er een korte roffel (`UiSound.play_click`). In het gevecht blijft de gewone klik | Keuze van Rob uit drie stukken en vijf klikken; de gewone klik in het gevecht is een keuze van Claude |
| 2026-12-27 | Die muziek is een eigen melodie met opnames van echte instrumenten uit VSCO 2 CE (CC0), gemaakt met `tools/audio/make_menu_music.py` | Mag in de openbare repository en in een download |
| 2026-12-27 | De download bevat ook de geluiden van ElevenLabs. GitHub Actions heeft die niet, dus `tools/release/build_with_sounds.sh` bouwt de zips die bij de release komen; `elevenlabs.io` staat in de titel van de release | Binnen een spel verspreiden mag, met naamsvermelding en zonder ermee te verdienen (gratis account) |
| 2026-12-27 | Oprukken gaat met Q en dan de rechtermuisknop, ook op de minimap; zolang het aanstaat heeft de cursor een dubbele pijl (`cursor_advance`). Nog eens Q, Escape of een linkermuisklik zet het uit, en die klik kiest gewoon troepen | Wens van Rob: bevelen geef je altijd met rechts, dus links voelde verkeerd. Het uitzetten is een keuze van Claude |
| 2026-12-27 | De engineer (Duits: pionier) repareert gratis voertuigen in de buurt, 8 conditie per seconde, en loopt er zelf naartoe; hij kost $300 en heeft geen wapen | Wens van Rob; de getallen zijn keuzes van Claude |
| 2026-12-27 | Aan één voertuig werkt hoogstens één engineer tegelijk | Keuze van Claude: met een paar tegelijk is een tank niet meer kapot te krijgen |
| 2026-12-27 | Het Engineering Centre geeft de engineer vrij en is nu ook in missie 3 tot en met 7 te bouwen, daar zonder M12. In missie 1 landt er een engineer mee, en een tweede met de tweede golf | Keuze van Rob; de tweede is een keuze van Claude. Vervangt "alleen de M12" en "alleen vrij gevecht, First Strike en missie 8" |
| 2026-12-27 | In missie 3 tot en met 8 is op Gemiddeld en Moeilijk bij elke aanval met een Panzer één soldaat een pionier (`_with_engineer`); in vrij gevecht en First Strike traint de computer er hoogstens 1, 2 of 3, na zijn Engineering Centre | Wens van Rob dat de vijand hem ook heeft; aantallen zijn keuzes van Claude, en er komt in de missies niemand bij |
| 2026-12-27 | In missie 2 brengt een halftrack na de verovering van de zuidelijke post vijf geweren en drie bazooka's, die twee huizen bij de brug bezetten. De vijand mijdt die brug alleen zolang daar iemand van de speler in een huis zit | Wens van Rob: eerst was er geen zichtbare reden, en zo leert de speler huizen bezetten. Dat de brug weer opengaat als de huizen leeg zijn, bedacht Claude en vond Rob goed, mits de briefing en de radio het duidelijk zeggen |
| 2026-12-27 | De halftrack is te bouwen vanaf missie 2, dus ook in missie 3 en 4 | Wens van Rob voor missie 2; missie 3 en 4 zijn een keuze van Claude, anders verdwijnt hij weer uit het menu |
| 2026-12-27 | Rotsheuvels houden op alle kaarten schoten tegen, kliffen aan het strand niet | Keuze van Rob; op de kliffen staat geschut dat naar beneden schiet |
| 2026-12-27 | In missie 3 is de M4 Sherman er nog niet: niet bij het begin (twee M5 Stuarts) en niet in het bouwmenu. Hij komt in missie 4 | Wens van Rob: de M4 was hier te sterk |
| 2026-12-27 | Vier huizen rond de hoeve van het verzet zijn bezet door 2, 3 of 4 man (`VillageScenario.GUARD_HOUSES`); drie ervan zijn nieuw op de kaart. De hoeve zelf blijft leeg | Wens van Rob: het verzet bevrijden was te makkelijk |
| 2026-12-27 | In missie 3 komt er elke 140 seconden (Makkelijk) of 120 seconden (Gemiddeld en Moeilijk) een aanval op de basis, tot het dorp leeg is. Elke derde is een offensief van twee kanten, en een aanval blijft onderweg bij elkaar | Wens van Rob: vaker en meer aanvallen. De getallen zijn keuzes van Claude, afgesteld met proefgevechten zonder M4 |
| 2026-12-27 | In missie 5, 6 en 7 heeft de vijand 2, 4 of 6 scherpschutters, op de plek van gewone soldaten (`SNIPER_POSTS`) | Akkoord van Rob; aantallen en plekken zijn keuzes van Claude. In proefgevechten bleven de missies even zwaar |
| 2026-12-28 | Het zware kanon in missie 8 telt niet als basis (`is_bystander`) | Het was het enige vijandelijke gebouw dat als basis telde, dus de missie was gewonnen zodra het kapot was |
| 2026-12-28 | Vrijspelen in de campagne: Ammunition Depot en mortier vanaf missie 3, First Aid Post en hospik vanaf 4, Engineering Centre en engineer vanaf 5, M12 vanaf 7. In missie 2 staan er twee mortieren bij het begin | Goedgekeurd voorstel van Rob: missie 2 gaf bijna de helft in één keer. Vervangt eerdere besluiten over de engineer (vanaf 3), de hospik (vanaf 5) en de M12 (alleen missie 8) |
| 2026-12-28 | De briefing noemt wat nieuw is; `Campaign.get_new_products` leidt dat af uit de bouwmenu's van alle missies. Te lange opdrachten krijgen kleinere letters | Nieuwe eenheden werden nergens aangekondigd; zo kan de lijst niet verouderen |
| 2026-12-28 | In missie 2 heeft ook de vijand geen Ammunition Depot en geen mortieren, en stuurt Walker vier nieuwe mortieren zodra de speler bij de vijandelijke basis is. Op Moeilijk komen er bij de vijand vier soldaten voor in de plaats | Keuze van Claude: zonder eigen mortierbouw won de testspeler de missie niet binnen 36 minuten |
| 2026-12-28 | Een mitrailleurpost heeft een eigen pantserklasse (`Armor.POST`, `is_open_post`): zware mitrailleurs op voertuigen en bazooka's doen er veel meer schade aan, en de post doet minder dan de helft tegen lichte voertuigen. Voor beide partijen gelijk; bunkers blijven zoals ze waren | Klacht van Rob: één post vernielde zes Greyhounds en doodde bazooka's te snel. De getallen zijn keuzes van Claude |
| 2026-12-28 | De heuvels waar je overheen rijdt en de kaart Heuvelland (0.40.0 en 0.41.0) zijn weer weg; hoogte bestaat alleen als rotsheuvel of klif, waar niemand overheen kan | Rob vond ze na twee keer spelen niet mooi. Niet opnieuw voorstellen |
| 2026-12-28 | Vrij gevecht heeft een testkaart, Havenstad (`tools/maps/harbour_town.py`), met alle nieuwe gebouwen en landschappen bij elkaar. Alles is los bruikbaar, zodat andere kaarten er later van kunnen profiteren | Wens van Rob: diverser dan akkers en huizen, passend bij Normandië in 1944. Eerst hier zien wat mooi is en werkt |
| 2026-12-28 | Ondiep water en modder remmen infanterie, voertuigen meer en tanks het meest (`TerrainType.vehicle_cost`, `tank_cost`) | Akkoord van Rob: merkbaar. De getallen zijn keuzes van Claude |
| 2026-12-28 | Loopgraven zijn grond (`TRENCH`) met een plat beeld eroverheen; infanterie heeft er dezelfde dekking als in een bos en hoeft zich niet in te graven. De vorm staat in `tools/maps/trenches.py`, voor beeld en kaart samen | Akkoord van Rob; één bron, zodat beeld en dekking niet uit elkaar lopen |
| 2026-12-28 | Haven, hospitaal en garage zijn te veroveren (`CaptureSystem`, `ObstacleType.service`): infanterie staat er acht seconden zonder gewapende tegenstander bij, en daarna blijft het van die partij, ook zonder wacht. De haven geeft 300 credits per minuut; de andere twee knappen infanterie of voertuigen op binnen zeven cellen. De computer stuurt er af en toe drie man heen (`OutpostPlanner`) | Akkoord van Rob; tijd, bedrag en afstand zijn keuzes van Claude |
| 2026-12-28 | De eigenaar van zo'n gebouw staat los van `Obstacle.team`; dat blijft de partij die erin zit | Anders is een leeg gebouw niet te onderscheiden van een bezet gebouw |
| 2026-12-28 | Gashouder en benzinepompen ontploffen bij het instorten en raken iedereen eromheen, ook eigen troepen en het volgende gebouw (`ObstacleType.blast`) | Akkoord van Rob |
| 2026-12-28 | Engineers blazen op Havenstad bruggen op (B, acht seconden) en herstellen ze (24 seconden), met meer man sneller (`BridgeSystem`). De computer herstelt ze ook, maar blaast ze niet op. Alleen aan als `Scenario.has_bridge_work` dat zegt | Akkoord van Rob; de missies met bruggen blijven zo gelijk |
| 2026-12-28 | Downloads hebben vaste links (`releases/latest/download/...`) in `README.md` en `INSTALLEREN.md`; releases zijn daarom geen prerelease meer | Wens van Rob: links die bij de nieuwste versie uitkomen. Rob publiceert het concept zelf |
