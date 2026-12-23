# Architectuur

Dit document beschrijft het ontwerp. Onderdelen worden pas gebouwd in de release die ze nodig heeft.

## Datastroom

```
input  ->  commando  ->  simulatie  ->  weergave
                ^            ^
             AI (0.4)    data (Resources)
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
| `src/navigation/` | Pathfinding |
| `src/simulation/` | Vaste tik (20 per seconde), bevelen, formatie, beweging en bezetting |
| `src/units/` | Logica, beweging en weergave van units |
| `src/input/` | Selectie en commando's |
| `src/camera/` | Camera |
| `src/ui/` | HUD en debuginformatie |
| `src/debug/` | Prestatietest |
| `scenes/` | Godot-scenes |
| `data/` | Resources met speldata |
| `assets/` | `placeholder/`, later `final/` |
| `tests/` | Testrunner en tests |
| `tools/` | Hulpscripts voor ontwikkeling |

Mappen ontstaan zodra er inhoud voor is.

## Units en animatie

Een unit bestaat uit logica (cel, pad, opdracht) en een aparte weergave. De weergave kiest een frame op basis van richting en toestand. Voertuigen krijgen in 0.2 een losse koepel.

## Prestaties

Eerste doel: 100 bewegende units op 60 FPS. Eerst meten, daarna optimaliseren.
