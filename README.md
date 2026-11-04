# Orbittracker

iOS-App für iPhone und iPad: eine interaktive 3D-Erde, um die echte Satelliten (ISS, Starlink …) in Echtzeit kreisen. Satelliten lassen sich filtern, zoomen und antippen, um Höhe, Geschwindigkeit und Umlaufzeit zu sehen.

## Setup

1. **Xcode 27.2** installieren. Die Version steht in `.xcode-version`. Das Projekt nutzt das neue JSON-Projektformat (`project.xcproj`), ältere Xcode-Versionen können es nicht öffnen.
2. Repository klonen.
3. `Config/Local.xcconfig.example` nach `Config/Local.xcconfig` kopieren und die eigene Team-ID eintragen (siehe [Signing](#signing)).
4. `Orbittracker.xcodeproj` öffnen und das Scheme **Orbittracker** starten.

Für SwiftFormat und SwiftLint:

```bash
brew install swiftformat swiftlint
```

## Projektstruktur

```
Orbittracker.xcodeproj        → App-Hülle (nur Einstieg, kaum Code)
Orbittracker/                 → App-Target: OrbittrackerApp.swift, Assets
Config/                       → Shared.xcconfig (eingecheckt), Local.xcconfig (privat)
Packages/OrbittrackerKit/     → lokales Swift Package, hier liegt der eigentliche Code
├── Sources/OrbitCore         → Datenabruf, Cache, SGP4, Koordinaten
├── Sources/GlobeRenderer     → Erde, Satelliten, Bahnlinien, Kamera (RealityKit)
├── Sources/Features          → Screens, Filter, Suche, Detailansicht
└── Tests/OrbitCoreTests      → Unit-Tests für Daten und Bahnmechanik
```

Abhängigkeiten zeigen nur in eine Richtung: `Features → GlobeRenderer → OrbitCore`. `OrbitCore` kennt kein UI.

Es gibt bewusst **keinen Workspace**: Das lokale Package ist direkt im Projekt eingebunden. Das ist einfacher und hat dieselben Vorteile.

In Xcode erscheint `OrbittrackerKit` deshalb im Projektbaum neben dem App-Ordner. Unter **Package Dependencies** steht nur fremder Code (SatelliteKit).

## Standards

### Technik

| Thema | Entscheidung |
|---|---|
| Sprache / UI | Swift 6, SwiftUI |
| Mindestversion | iOS 18.0 |
| 3D | RealityKit (kein eigenes Metal-Rendering) |
| Bahnberechnung | [SatelliteKit](https://github.com/gavineadie/SatelliteKit) (SGP4, MIT-Lizenz) |
| Datenformat | **OMM als JSON**, kein TLE |
| Backend | keins |

### Daten

- Hauptquelle ist **CelesTrak**, Abruf im OMM-JSON-Format (`gp.php?…&FORMAT=json`).
- **Warum OMM:** Die NORAD-Katalognummern überschreiten 99.999. Das TLE-Format hat dafür nur fünf Stellen, OMM nicht. SatelliteKit liest OMM-JSON direkt (`Elements` ist `Decodable`). In unserem Code geht das über `OMMDecoder` in `OrbitCore`.
- Jede Gruppe höchstens **alle 2 Stunden** abrufen, dazwischen den Cache nutzen.
- Die Quelle („Daten: CelesTrak") ist in der App sichtbar.
- Datenzugriff liegt hinter einer Schnittstelle in `OrbitCore`, damit sich die Quelle austauschen lässt.
- Vor dem Release die Nutzungsbedingungen von CelesTrak prüfen.

### Berechnung und Darstellung

SGP4 berechnet aus den Bahnelementen die Position eines Satelliten zu einem Zeitpunkt. RealityKit zeichnet die Positionen. Damit es bei Tausenden Objekten flüssig bleibt, gilt:

- **Sichtbare Objekte** (auf der Seite der Erde, die zur Kamera zeigt, und im Bild) werden flüssig aktualisiert und richtig gerendert.
- **Objekte hinter der Erde** werden nur **einmal pro Sekunde** neu berechnet.
- Die Berechnung läuft im Hintergrund, nie auf dem Main Thread.
- Wie genau die sichtbaren Objekte aktualisiert werden (jedes Frame oder mit Interpolation), entscheiden wir nach dem Performance-Test in Phase 1.

### Tests

- Koordinaten und Bahnberechnung werden gegen feste Referenzwerte getestet: OMM-Datensätze als Fixtures in `Tests/OrbitCoreTests/Fixtures`, Sollwerte aus dem **Vallado-SGP4-Testset**, dazu die Umrechnung TEME → ECEF.
- Neue Logik in `OrbitCore` braucht Tests.
- Package-Tests laufen ohne Simulator:

  ```bash
  cd Packages/OrbittrackerKit && swift test
  ```

  In Xcode: Scheme **OrbittrackerKit** wählen und ⌘U.

### Code-Stil

- **SwiftFormat** formatiert (`.swiftformat`), **SwiftLint** prüft Regeln (`.swiftlint.yml`). Die CI prüft beides.
- Vor dem Commit: `swiftformat .` und `swiftlint`.
- Kommentare und README auf Deutsch, Code-Bezeichner auf Englisch.

### Git

- `main` ist immer baubar. Gearbeitet wird in Branches (`feature/…`, `fix/…`), gemergt über Pull Requests.
- Kleine Pull Requests: ein Thema pro PR.
- Die CI (`.github/workflows/ci.yml`) muss grün sein: Lint, Package-Tests und App-Build mit Unit-Tests.
- Nicht eingecheckt werden: `xcuserdata/`, `Config/Local.xcconfig`, Build-Ordner (siehe `.gitignore`).
- Eingecheckt werden: das gemeinsame Scheme und `Package.resolved`, damit alle dieselben Paketversionen nutzen.

### Signing

Damit eine App auf einem echten Gerät läuft, muss sie mit einem Apple-Developer-Team signiert sein. Jeder Entwickler hat dafür seine eigene Team-ID. Stünde sie im Projekt, würde jeder sie beim Bauen überschreiben und es gäbe ständig Konflikte.

Deshalb:

- `Config/Shared.xcconfig` (eingecheckt) enthält gemeinsame Werte und bindet optional `Config/Local.xcconfig` ein.
- `Config/Local.xcconfig` (privat, nicht eingecheckt) enthält `DEVELOPMENT_TEAM` und `BUNDLE_ID_PREFIX`.
- Im Projekt selbst steht keine Team-ID. Im Signing-Tab in Xcode nichts ändern, sondern nur die eigene `Local.xcconfig`.
- Fehlt die Datei (z. B. in der CI), baut das Projekt trotzdem, nur ohne Signing.

## Entscheidungen

| Datum | Entscheidung |
|---|---|
| 2026-11-04 | App-Name vorerst **Orbittracker** |
| 2026-11-04 | Mindestversion **iOS 18** |
| 2026-11-04 | **RealityKit** für die gesamte 3D-Darstellung |
| 2026-11-04 | **OMM (JSON)** als Standardformat, SatelliteKit liest es direkt |
| 2026-11-04 | Objekte hinter der Erde nur **1× pro Sekunde** berechnen |
| 2026-11-04 | Koordinaten-Tests gegen das **Vallado-Testset** |
| 2026-11-04 | Kein Workspace, lokales Package direkt im Projekt |

## Offen

- Endgültige Bundle-ID (aktuell Platzhalter `test.Orbittracker`)
- Wie viele Satelliten maximal gleichzeitig: alle oder nur gewählte Gruppen?
- Aktualisierungsrate der sichtbaren Objekte (nach dem Performance-Test)
- Monetarisierung: kostenlos, Pro-Version oder Abo?
- Zusatzfeatures wie Überflug-Vorhersage oder Push-Benachrichtigungen
