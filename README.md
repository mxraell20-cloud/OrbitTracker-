# Orbittracker

iOS-App für iPhone und iPad: eine interaktive 3D-Erde, um die echte Satelliten (ISS, Starlink …) in Echtzeit kreisen. Satelliten lassen sich filtern, zoomen und antippen, um Höhe, Geschwindigkeit und Umlaufzeit zu sehen.

> **Stand:** Das Projektgerüst steht (siehe [Teil B](#teil-b--projektstand)). Die Erde mit NASA-Textur lässt sich drehen und zoomen ([Aufgabe 1](#1-erdkugel)). Raumstationen, GPS, Galileo, Wetter- und Wissenschaftssatelliten fliegen live um die Erde und lassen sich über das Menü oben rechts ein- und ausschalten. Die Sonne beleuchtet die Erde nach dem echten Sonnenstand, auf der Nachtseite leuchten die Städte. Jeder Satellit hat seinen Bahnring, die ISS einen kräftigeren. Angedockte Module und Raumschiffe zählen als ein Punkt mit ihrer Station. Oben in der Mitte steht die Uhrzeit. Wolken, Atmosphäre und Ländergrenzen sind eingebaut. Tippt man einen Satelliten an, öffnet sich eine Detailansicht mit Live-Werten und drehbarem 3D-Modell. Im Menü lassen sich die Gruppen aufklappen, und der Globus dreht sich zum gewählten Satelliten.

## Inhalt

**[Teil A – Aufgaben](#teil-a--aufgaben)**: was noch umgesetzt werden muss

- [Übersicht](#übersicht)
- [1. Erdkugel](#1-erdkugel)
- [2. Bahndaten holen](#2-bahndaten-holen)
- [3. Positionen berechnen](#3-positionen-berechnen)
- [4. In Erdkoordinaten umrechnen](#4-in-erdkoordinaten-umrechnen)
- [5. Satelliten anzeigen](#5-satelliten-anzeigen)
- [6. Antippen und Details](#6-antippen-und-details)
- [7. Filter, Suche, Bahnlinien](#7-filter-suche-bahnlinien)
- [Offene Entscheidungen](#offene-entscheidungen)

**[Teil B – Projektstand](#teil-b--projektstand)**: was schon steht

- [Bereits umgesetzt](#bereits-umgesetzt)
- [Setup](#setup)
- [Projektstruktur](#projektstruktur)
- [Standards](#standards)
- [Entscheidungen](#entscheidungen)

---

# Teil A – Aufgaben

## Übersicht

| # | Aufgabe | Bereich | Modul | Braucht vorher | Status |
|---|---|---|---|---|---|
| 1 | [Erdkugel](#1-erdkugel) | 3D | GlobeRenderer | – | in Arbeit |
| 2 | [Bahndaten holen](#2-bahndaten-holen) | Daten | OrbitCore | – | in Arbeit |
| 3 | [Positionen berechnen](#3-positionen-berechnen) | Bahnmechanik | OrbitCore | 2 | in Arbeit |
| 4 | [In Erdkoordinaten umrechnen](#4-in-erdkoordinaten-umrechnen) | Bahnmechanik | OrbitCore | 3 | größtenteils fertig |
| 5 | [Satelliten anzeigen](#5-satelliten-anzeigen) | 3D | GlobeRenderer | 1, 4 | in Arbeit (bis einige Hundert) |
| 6 | [Antippen und Details](#6-antippen-und-details) | UI/UX | Features | 5 | großteils fertig (iPad ungetestet) |
| 7 | [Filter, Suche, Bahnlinien](#7-filter-suche-bahnlinien) | UI/UX | Features | 6 | in Arbeit (Gruppenfilter, Satellitenliste und Bahnlinie fertig, Suche fehlt) |

Aufgabe 1 und die Aufgaben 2 bis 4 hängen nicht voneinander ab. Sie können **parallel** von verschiedenen Leuten umgesetzt werden und treffen sich bei Aufgabe 5:

```
1 Erdkugel ──────────────────────────────┐
                                         ├──▶ 5 Anzeigen ──▶ 6 Antippen ──▶ 7 Filter/Suche
2 Bahndaten ──▶ 3 Positionen ──▶ 4 Umrechnen ┘
```

Jede Aufgabe ist gleich aufgebaut:

- **Muss**: gehört zur Aufgabe, ohne das ist sie nicht fertig
- **Später**: gute Ideen, die warten können
- **Umsetzung**: Hinweise zum Vorgehen
- **Fertig, wenn**: woran man erkennt, dass die Aufgabe abgeschlossen ist

Erledigte Punkte abhaken (`- [x]`) und den Status in der Übersicht anpassen.

---

## 1. Erdkugel

**Bereich:** 3D · **Modul:** `GlobeRenderer` · **Dateien:** `GlobeView.swift`, `GlobeCamera.swift`, `EarthModelBuilder.swift`, `EarthSphereShape.swift`, `SunPositionCalculator.swift`, `CityLightsImageMaker.swift`, `CloudLayerBuilder.swift`, `AtmosphereGlowBuilder.swift`, `MapLinesBuilder.swift`, `AdjustableTube.swift`, `UserLocationMarker.swift`, dazu `StartLocationFinder.swift` in `OrbitCore`

**Ziel:** Eine realistische Erde, die man mit den Fingern drehen und zoomen kann und die flüssig läuft.

Umgesetzt wird in Stufen, jede für sich lauffähig:

| Stufe | Inhalt | Status |
|---|---|---|
| 1a | Kugel mit 8K-Textur, Drehen, Zoomen | Kugel, Drehen, Zoomen und Startansicht fertig. Offen: Nachschwingen, Doppeltippen |
| 1b | Sonnenlicht nach Datum und Uhrzeit, Tag-Nacht-Grenze mit Stadtlichtern | fertig, Nachtseite aber noch zu hell |
| 1c | Wolken, glänzende Ozeane, Relief | Wolken als festes Bild fertig. Relief als fertig gemeldet, im Code aber noch nicht gefunden (bitte klären). Offen: Live-Wolken, glänzende Ozeane |
| 1d | Ländergrenzen als Linien ([Natural Earth](https://www.naturalearthdata.com), gemeinfrei) | fertig, dazu ein Gitter aus Längen- und Breitengraden |
| 1e | Atmosphäre als Leuchtrand | fertig |

### Muss

- [x] **Erdtextur**: NASA Blue Marble Next Generation, Juli, von 21600 × 10800 auf 8192 × 4096 verkleinert. Erzeugt mit `Scripts/prepare-earth-texture.sh`.
- [x] **Textur richtig ausgerichtet**: Längengrad 0 (Greenwich) und der Nordpol liegen an der richtigen Stelle. Die Kugel wird dafür selbst gebaut (`EarthSphereShape`) und nutzt dieselbe Rechnung wie später die Satelliten (`ScenePositionConverter`).
- [x] **Drehen** per Wischgeste. Dabei kreist die Kamera um die Erde, die Erde selbst bleibt fest. Die Erdoberfläche folgt dem Finger, nah herangezoomt dreht sie sich langsamer.
- [x] **Eigene Kamerasteuerung** (`GlobeCamera`, `GlobeView`) statt `realityViewCameraControls(.orbit)`, weil `.orbit` keine Grenzen kennt.
- [x] **Senkrecht begrenzt**: Die Kamera kommt höchstens bis 80° Nord oder Süd. So kann die Erde nicht über den Pol kippen und auf dem Kopf stehen.
- [ ] **Nachschwingen**: Nach dem Loslassen dreht die Ansicht kurz weiter und bremst ab.
- [x] **Zoomen** per Pinch, mit Grenzen: frühestens 1,3 Erdradien vom Mittelpunkt (~1.900 km über dem Boden), höchstens 25 Erdradien, damit geostationäre Satelliten (~36.000 km Höhe) im Hochformat ins Bild passen. Die Grenzen stehen in `GlobeCamera` und werden nach dem Test auf einem echten iPhone feinjustiert.
- [x] **Startansicht über dem Land des Nutzers**, ohne Standortfreigabe (`StartLocationFinder` in `OrbitCore`, `GlobeCamera.home`). Die App erkennt das Land aus den Geräteeinstellungen und dreht die Kamera beim Start darüber (z. B. Deutschland bei Region „DE"). Reihenfolge:
  1. Region-Einstellung des Geräts (`Locale.current.region`, z. B. `DE`) → Mittelpunkt des Landes
  2. Falls keine Region gesetzt ist: Zeitzone (`TimeZone.current`, z. B. `Europe/Berlin`) → grobe Position
  3. Sonst: Breite 0° / Länge 0° wie bisher
- [ ] **Doppeltippen** setzt die Ansicht zurück, und zwar auf diese Startansicht.
- [x] **Licht**: eine gerichtete Lichtquelle als Sonne (`DirectionalLight` in `GlobeView`), damit die Kugel räumlich wirkt. Die Erde hat dafür ein beleuchtetes Material (`SimpleMaterial`).
- [x] **Hintergrund**: Schwarz. Ein Sternenhimmel kann später kommen.
- [ ] Läuft auf **iPhone und iPad**, im Hoch- und Querformat. Bisher nur auf dem iPhone im Hochformat getestet.
- [x] **Quellenangabe** in der App: „Daten: CelesTrak, Natural Earth · Bilder: NASA".
- [ ] **Ladezeit**: Das 8K-JPEG braucht im Simulator etwa 3 Sekunden, bis die Erde erscheint. Messen auf einem echten Gerät, eventuell vorkomprimierte Textur (ASTC/KTX) verwenden.
- [ ] **Speicher** auf einem echten Gerät messen (8K unkomprimiert ~134 MB).
- [ ] **Pole verschmiert**: Direkt an Nord- und Südpol ist die Textur sternförmig verzogen, weil dort die ganze oberste bzw. unterste Bildzeile in einen Punkt läuft. Prüfen, ob es mit Licht und Wolken (1b, 1c) noch auffällt. Sonst die Pole mit einer eigenen Kappe überdecken.

### Später

- [x] **Tag-Nacht-Grenze** nach dem echten Sonnenstand (`SunPositionCalculator`), Nachtseite mit Stadtlichtern (NASA Black Marble, `CityLightsImageMaker`, zweite Kugel knapp über der Erde). Die Sonne richtet sich nach derselben Uhrzeit wie die Satelliten. Noch auf dem iPhone prüfen, ob die Stadtlichter auf der Tagseite durchscheinen, weil sie ohne Licht gezeichnet werden. Im Simulator ist die Nachtseite noch fast so hell wie die Tagseite, die Tag-Nacht-Grenze ist kaum zu sehen. Vermutlich hellt das Umgebungslicht von RealityKit die ganze Kugel auf.
- [x] **Wolken**: eine zweite Kugel 0,8 % über der Erde mit durchsichtigem Wolkenbild (`CloudLayerBuilder`). Das Bild ist NASA Blue Marble Clouds (MODIS, 2001, gemeinfrei), verkleinert auf 4096 × 2048. Die Helligkeit sagt, wie deckend die Wolke ist. Die Wolken sind beleuchtet und werden nachts dunkel. Sie laden im Hintergrund nach, damit die Erde nicht auf sie wartet. Offen: Am Nordpol ist das Wolkenbild sternförmig verzogen, wie die Erdtextur (siehe „Pole verschmiert").
- [ ] **Live-Wetter**: aktuelle Wolken statt des festen Bildes, z. B. von NASA GIBS. Lizenz und Aktualisierung vorher prüfen.
- [x] **Atmosphäre** als leichter Leuchtrand (`AtmosphereGlowBuilder`). Eine flache Scheibe mit hellblauem Farbverlauf steht in der Erdmitte und dreht sich immer zur Kamera. Die Erde verdeckt ihre Mitte, sichtbar bleibt nur der Rand. Ein echtes Leuchten über die Erdoberfläche bräuchte einen eigenen Shader.
- [x] **Gitter** aus Längen- und Breitengraden (alle 15°) und **Ländergrenzen** (Natural Earth 1:50 Mio., nur Landgrenzen), beides im Menü unter „Anzeige" schaltbar (`MapLinesBuilder`). Standard: Grenzen an, Gitter aus. Die Linien liegen knapp über den Wolken.
- [x] **Eigener Standort** als blauer Punkt (`UserLocationTracker` in `Features`, `UserLocationMarker`). Standardmäßig aus. Erst beim Einschalten von „Mein Standort" fragt iOS nach der Erlaubnis („Beim Verwenden der App"). Der Standort wird nicht gespeichert und nicht verschickt. Den Text im Erlaubnis-Dialog setzt `INFOPLIST_KEY_NSLocationWhenInUseUsageDescription` im Projekt.
- [ ] **Schärfere Textur** (21600 × 10800) für nahes Zoomen. Muss in mindestens zwei Kacheln geteilt werden, weil die GPU höchstens 16.384 Pixel pro Seite lädt. `EarthSphereShape.patch` kann dafür schon Ausschnitte der Erde bauen.
- [ ] **Nahansicht mit MapKit**: Beim sehr nahen Zoom oder Tippen auf einen Ort (z. B. Raketenstartplatz) zu Apples Satellitenkarte wechseln. Die NASA-Karten sind dafür zu grob (beste Stufe 500 m pro Pixel).

### Umsetzung

- Kamerasteuerung: `GlobeCamera` speichert Breite, Länge und Abstand der Kamera und hält alle Grenzen ein. `GlobeView` gibt nur die Fingerbewegungen von `DragGesture` und `MagnifyGesture` weiter. Die Rechnung ist ohne Simulator getestet (`Tests/GlobeRendererTests`).
- Die Kamera bewegt sich, nicht die Erde. Ausgerichtet wird die Erde nur rechnerisch, siehe [Aufgabe 4](#4-in-erdkoordinaten-umrechnen).
- **Maßstab und Achsen** stehen in `ScenePositionConverter` (siehe [Berechnung und Darstellung](#berechnung-und-darstellung)).
- Die Kugel hat 128 × 64 Felder. Falls der Rand beim Zoomen eckig wirkt, mehr Felder nehmen.
- **Startansicht:** Nicht die Sprache verwenden: Deutsch gibt es in DE, AT und CH, Englisch fast überall. Die Region-Einstellung ist eindeutiger und braucht keine Erlaubnis. Das App-Store-Land (StoreKit `Storefront.current`) wäre auch möglich, ist aber oft falsch, z. B. bei einem US-Konto im Ausland. Die Mittelpunkte der Länder kommen aus Natural Earth (Feld `LABEL_X`/`LABEL_Y`, für Länder ohne offiziellen Code wie Frankreich `ISO_A2_EH`). Die Zeitzonen kommen aus `zone.tab` der Zeitzonen-Datenbank, dort steht zu jeder Zeitzone die Stadt, nach der sie benannt ist. Beide Tabellen liegen als JSON in `OrbitCore/Resources` und sind getestet (`StartLocationFinderTests`).
- **Kartendaten erzeugen:** `python3 Scripts/prepare-map-data.py` lädt Natural Earth und die Wolkenkarte und schreibt `country_centers.json`, `time_zone_positions.json`, `country_borders.json` und `clouds_4k.jpg`. Braucht Pillow (`pip3 install pillow`). Die NASA hat die Wolkenkarte offline genommen, das Skript lädt deshalb die Kopie aus dem Internet Archive.
- **Linien auf der Erde** (Gitter, Grenzen) sind wie die Bahnringe dünne Schläuche aus Dreiecken (`AdjustableTube`). Alle Linien einer Sorte stecken in einer einzigen Form, das ist für die Grafikkarte viel schneller als ein Objekt pro Linie.
- **3D-Modell mit SceneKit zeichnen:** Der Globus nutzt RealityKit, das Modell in der Detailansicht SceneKit. Grund: Zwei `RealityView` gleichzeitig behindern sich. Im Simulator blieb das Modell schwarz oder fror ein, solange der Globus dahinter lief. Deshalb keine zweite `RealityView` neben dem Globus einbauen.
- **Neue Dateien in `Resources` fehlen in der App?** Xcode lässt manchmal eine alte Kopie des Ressourcen-Pakets in der App. In der Konsole steht dann z. B. „Modell fehlt im App-Paket“. Abhilfe: **Product › Clean Build Folder** (⇧⌘K), dann neu starten.
- **3D-Modelle umwandeln:** Apples 3D-Bibliotheken lesen kein GLB, nur USDZ. `Scripts/convert-satellite-models.py` läuft in Blender (`/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python Scripts/convert-satellite-models.py -- <GLB-Ordner> <Zielordner>`). Es entfernt Modellierungsreste (bei der ISS schwebende Ringe), vereinfacht große Modelle auf höchstens 20.000 Flächen, entfernt doppelte Eckpunkte und packt alles mit Apples `usdzip` zu USDZ. Ergebnis: 9 Modelle, zusammen 12 MB (vorher 34 MB). In der App wird jedes Modell in die Mitte gerückt und nach seiner Raumdiagonale skaliert, damit es aus jeder Richtung ins Bild passt.
- **Linien nah an der Kamera dünner** (`CameraFittedTube`): Ein Schlauch mit fester Dicke wirkt aus der Nähe wie ein Balken. Bahnringe werden deshalb an den Stellen dünner, die nah an der Kamera vorbeilaufen (sonst sah man beim Start über Europa die GPS-Bahnen als dicke grüne Bänder). Gitter und Grenzen werden beim Heranzoomen dünner. Dafür wird die Form nicht neu gebaut, `AdjustableTube` verschiebt nur ihre Eckpunkte im Speicher der Grafikkarte (`LowLevelMesh`). Ein Neubau aller Ringe dauerte im Test über eine halbe Sekunde.
- **Höhen über der Erde:** Stadtlichter 1,001 · Wolken 1,008 · Gitter und Grenzen 1,012 · eigener Standort 1,015 Erdradien. Liegen zwei Schichten zu dicht, flackern sie ineinander.

### Fertig, wenn

Die texturierte Erde läuft auf einem echten iPhone mit 60 fps und lässt sich drehen und zoomen. Schaut man auf Längengrad 0, liegen Europa und Afrika an der richtigen Stelle.

---

## 2. Bahndaten holen

**Bereich:** Daten · **Modul:** `OrbitCore`

**Ziel:** Die App hat immer möglichst aktuelle Bahndaten. Sie lädt sie höchstens alle 3 Stunden und funktioniert auch ohne Internet.

Wir laden **keine Positionen**, sondern die Bahndaten. Die Positionen berechnet die App selbst (Aufgabe 3). Darum reicht ein Abruf alle paar Stunden.

### Muss

- [ ] **Schnittstelle `ElementsSource`** („gib mir die Bahndaten für Gruppe X"). So lässt sich die Quelle austauschen, und Tests nutzen eine Fake-Quelle statt des Internets. Noch nicht umgesetzt: `SatelliteGroupLoader` nutzt `OrbitDataDownloader` direkt, die Client-Tests ersetzen das Internet mit einem gefälschten Server (`StubURLProtocol`).
- [x] **`OrbitDataDownloader`** lädt `https://celestrak.org/NORAD/elements/gp.php?…&FORMAT=json` mit `URLSession` und gibt die Antwort an `OrbitDataDecoder`. Für einzelne Satelliten (`CATNR=25544`) und Gruppen (`GROUP=…`).
- [x] **Gruppen für den Start**: `stations`, `gps-ops`, `galileo`, `weather`, `science` (`SatelliteGroup`). `starlink` ist im Menü, aber ausgegraut bis Aufgabe 5. Geladen wird eine Gruppe erst, wenn sie eingeschaltet ist, mit eigener Cache-Datei pro Gruppe.
- [x] **Cache auf dem Gerät**: die JSON-Antwort pro Gruppe mit Zeitstempel speichern. Ort: Application Support, nicht Caches, denn den Caches-Ordner darf iOS jederzeit leeren.
- [x] **Abrufregel**: nur neu laden, wenn der Cache älter als **3 Stunden** ist. Geprüft wird beim App-Start und wenn die App wieder in den Vordergrund kommt (`MainScreen`, `scenePhase`). Kein Laden im Hintergrund. Beim Start prüft die App zuerst, ob sie Internet hat (`InternetConnectionMonitor`), und fragt dann nach dem Stand der gespeicherten Daten (`OrbitDataDownloader.needsUpdate`).
- [x] **Offline**: Ohne Internet fragt die App CelesTrak gar nicht erst, sondern zeigt die zuletzt gespeicherten Bahndaten, egal wie alt. Im Menü steht dann „Offline“. Sobald das Gerät wieder online ist, lädt die App veraltete Gruppen nach (`SatelliteGroupLoader.update`).
- [ ] **Erster Start ohne Internet**: ein mitgelieferter Datensatz im App-Bundle als Notlösung, mit Hinweis auf sein Alter.
- [x] **Fehler abfangen**: kein Netz, Zeitüberschreitung, Server-Fehler, Sperre durch CelesTrak (HTTP 403), kaputtes JSON. In allen Fällen bleiben die alten Daten erhalten, und Fehlerseiten werden nicht gespeichert. Bei fehlendem Netz zeigt das Menü einen Hinweis.
- [ ] **Hinweis bei Server-Fehlern**, wenn noch alte Daten angezeigt werden. Bisher gibt es ihn nur bei fehlendem Netz.
- [ ] **Fehlerhafte Einzeldatensätze überspringen**, statt die ganze Gruppe zu verwerfen. Der jetzige `OrbitDataDecoder` verwirft bei einem einzigen Fehler alles.
- [x] **Doppelte Satelliten** (die in mehreren Gruppen stehen) über die NORAD-ID zusammenführen. Es zählt die erste eingeschaltete Gruppe (`MainScreen.visibleSatellites`).
- [ ] **Veraltete Datensätze aussortieren**, z. B. mit einer Epoch älter als 30 Tage, weil die Berechnung dann unbrauchbar wird.
- [x] **Datenalter anzeigen**: In der Detailansicht steht „Stand der Bahndaten“, z. B. „vor 2 Stunden“ (`SatelliteDetailView`).

### Später

- [ ] **Satellitenkatalog (SATCAT)** von CelesTrak dazuladen: Betreiberland, Startdatum, Objekttyp (Nutzlast, Raketenstufe, Trümmer). Nötig für den Filter nach Land in Aufgabe 7.
- [ ] **Manuell aktualisieren** (Pull-to-Refresh), aber auch dann höchstens alle 2 Stunden.
- [ ] Alle aktiven Satelliten (`GROUP=active`) statt einzelner Gruppen. Hängt vom Performance-Test in Aufgabe 3 ab.

### Umsetzung

- Alles mit `async/await`, nichts auf dem Main Thread.
- Ob das Gerät online ist, meldet `InternetConnectionMonitor` (Apples `NWPathMonitor`): einmal sofort beim Start, danach bei jedem Wechsel. Getestet ist die Abrufregel in `OrbitDataDownloaderTests` ohne echtes Internet.
- Die aktuelle Uhrzeit von außen übergeben (z. B. als Parameter `now`). Dann können Tests die 3-Stunden-Regel prüfen, ohne 3 Stunden zu warten.
- Vor dem Release die Nutzungsbedingungen von CelesTrak prüfen.

### Fertig, wenn

Die App lädt beim Start echte Daten und fragt innerhalb von 3 Stunden nicht erneut an. Im Flugmodus startet sie mit den gespeicherten Daten. Die Tests für Cache-Regel und Fehlerfälle sind grün.

---

## 3. Positionen berechnen

**Bereich:** Bahnmechanik · **Modul:** `OrbitCore`

**Ziel:** Für jeden Satelliten zur aktuellen Uhrzeit Position und Geschwindigkeit berechnen, schnell genug für Tausende Objekte.

### Muss

- [x] **Pro Satellit einmal** `Satellite(elements:)` erzeugen und behalten. Das Erzeugen ist teurer als das Rechnen.
- [x] **Zeit umrechnen**: Minuten seit Epoch = (jetzt − Epoch des Datensatzes) in Minuten.
- [x] **Position** (km) und **Geschwindigkeit** (km/s) mit SatelliteKit (SGP4) berechnen (`SatelliteTracker`, `SatelliteDetails`).
- [ ] **Rechen-Engine im Hintergrund**, z. B. als `actor`. Sie gibt dem Renderer fertige Positionslisten und blockiert nie den Main Thread.
- [ ] **Taktung nach unserer Regel**: sichtbare Satelliten flüssig, verdeckte 1× pro Sekunde. Dafür braucht die Engine die Kameraposition vom Renderer.
- [x] **Verdeckt-Prüfung**: Liegt die Erde zwischen Kamera und Satellit? Rechnerisch: Schneidet die Linie Kamera → Satellit die Erdkugel? Fertig und getestet (`SatelliteTapFinder.isHiddenBehindEarth`), bisher nur beim Antippen genutzt. Die Taktung (Punkt darüber) nutzt sie noch nicht.
- [x] **Werte für die Detailansicht** (`SatelliteTracker.details(at:)` → `SatelliteDetails`): Breite, Länge, Höhe, Geschwindigkeit, Umlaufzeit, Bahnneigung, niedrigster und höchster Bahnpunkt, Bahnart (LEO/MEO/GEO/elliptisch), internationale Kennung, Startjahr, Alter der Bahndaten. Getestet mit echten ISS-Daten.
- [x] **Fehler pro Satellit abfangen**, z. B. bei bereits verglühten Objekten. Betroffene Satelliten ausblenden, nicht abstürzen (`SatelliteDrawer` blendet Punkt und Bahnring aus).
- [ ] **Performance-Test**: Wie viele Satelliten schafft das älteste iPhone mit iOS 18 pro Sekunde? Das Ergebnis entscheidet, wie viele wir maximal zeigen und wie oft sichtbare aktualisiert werden. Ergebnis in die README schreiben.

### Später

- [ ] **Zeitsteuerung**: Zeitraffer, vor- und zurückspulen. Die Engine rechnet dann einfach mit einer anderen Uhrzeit.
- [ ] **Überflug-Vorhersage**: Wann ist die ISS über meinem Standort zu sehen?

### Umsetzung

- Sichtbare Satelliten entweder in jedem Frame berechnen oder z. B. 10× pro Sekunde und dazwischen interpolieren. Entschieden wird nach dem Performance-Test.
- Die Engine kennt kein RealityKit. Sie liefert nur Zahlen (z. B. `[SIMD3<Float>]`), damit `OrbitCore` ohne UI testbar bleibt.

### Fertig, wenn

Die Engine hält alle geladenen Satelliten im Hintergrund aktuell. Die Ergebnisse des Performance-Tests stehen in der README. Die Tests für Zeitumrechnung und abgeleitete Werte sind grün.

---

## 4. In Erdkoordinaten umrechnen

**Bereich:** Bahnmechanik · **Modul:** `OrbitCore`

**Ziel:** Die berechneten Positionen so umrechnen, dass jeder Satellit über dem richtigen Punkt der Erde erscheint.

**Warum:** SGP4 rechnet im Koordinatensystem TEME, und das dreht sich nicht mit der Erde. Die Erde dreht sich aber einmal am Tag. Ohne Umrechnung stünde die ISS rechnerisch über Berlin, auf dem Bildschirm aber über dem Atlantik.

Ein Raster auf der Kugel ist dafür **nicht** nötig: Die Positionen sind genaue Koordinaten und werden direkt umgerechnet.

### Muss

- [x] **TEME → ECEF**: um die Erdachse drehen, und zwar um den Winkel der Erddrehung zur aktuellen Uhrzeit (Sternzeit, GMST, aus SatelliteKit). Die Polbewegung lassen wir weg, der Fehler bleibt unter 1 km (`EarthRotationCalculator`).
- [x] **ECEF → Breite, Länge, Höhe** (WGS84) für die Detailansicht. Kommt aus SatelliteKit (`eci2geo`), das die abgeplattete Erde berücksichtigt.
- [x] **ECEF → Szene**: km durch 6.371 teilen (Maßstab aus Aufgabe 1) und die Achsen anpassen. In ECEF zeigt z zum Nordpol, in RealityKit zeigt y nach oben.
- [x] **Passend zur Textur**: Längengrad 0 der Rechnung muss auf Greenwich der Textur liegen. Getestet gegen SatelliteKit (`eci2geo`) und im Simulator mit wheretheiss.at abgeglichen.
- [ ] **Tests gegen das Vallado-SGP4-Testset** für die SGP4-Positionen.
- [x] **Tests für die Umrechnung**: Beispiel TEME → ECEF aus Vallado et al. (2006), Abweichung unter 1 km.

### Umsetzung

- Zuerst prüfen, welche Hilfsfunktionen SatelliteKit für Sternzeit und Umrechnung mitbringt. Nur selbst schreiben, was fehlt.
- Empfehlung: Die Erde bleibt in der Szene fest, die Satelliten werden in ECEF gerechnet. Das ist für Kamera und Antippen einfacher als eine Erde, die sich dreht.
- Das Vallado-Testset liegt im TLE-Format vor. Für Tests ist das in Ordnung, die App selbst bleibt bei OMM.

### Fertig, wenn

Die berechnete Breite und Länge der ISS stimmt für einen festen Zeitpunkt auf wenige Kilometer mit einer Referenz überein (z. B. CelesTrak oder Heavens-Above). Alle Vallado-Tests sind grün.

---

## 5. Satelliten anzeigen

**Bereich:** 3D · **Modul:** `GlobeRenderer`

**Ziel:** Tausende Satelliten flüssig auf dem Globus zeigen.

### Muss

- [ ] **Alle Satelliten in einem Mesh** zeichnen, nicht jeden als eigenes 3D-Objekt. Tausende einzelne `ModelEntity`s sind zu langsam. Ab iOS 18 geht das mit `LowLevelMesh`, das die Positionen direkt in den Grafikspeicher schreibt.
- [x] **Punkte mit fester Bildschirmgröße**: Sie bleiben beim Zoomen gleich groß (`SatelliteDrawer.markerSize`). Wichtig für GPS und GEO, die sonst riesig vor der Kamera hängen.
- [x] **Farben nach Gruppe**: Stationen gelb, GPS grün, Galileo blau, Wetter cyan, Wissenschaft lila, Starlink orange. Dieselben Farben im Menü.
- [x] **Bahnringe für alle Satelliten**, halb durchsichtig in der Gruppenfarbe. Ferne Bahnen sind dicker, damit man sie aus der Entfernung noch sieht.
- [x] **Angedockte Objekte zusammenfassen**: CelesTrak führt z. B. Sojus, Progress und Dragon an der ISS als eigene Objekte mit derselben Bahn. Liegen zwei Objekte weniger als 10 km auseinander, wird daraus ein Punkt (`SatelliteTracker.mergingDocked`). Das Menü zeigt z. B. „9 Objekte · 11 angedockt“.
- [x] **ISS hervorheben**: größerer gelber Punkt mit kräftigerem Bahnring (`SatelliteDrawer`).
- [ ] **Name der ISS** direkt am Punkt auf dem Globus.
- [ ] **Flüssige Bewegung** mit 60 fps, ohne Springen.
- [ ] **Positionen übernehmen** aus den Aufgaben 3 und 4, ohne den Main Thread zu bremsen.
- [x] **Verdeckte Satelliten** werden von der Erde automatisch verdeckt.
- [ ] **Sichtbare Satelliten öfter** neu positionieren als verdeckte. Bisher werden alle 1× pro Sekunde neu positioniert.
- [x] **Zustände im Menü**: Pro Gruppe steht dort „lädt …“ oder „nicht geladen“.
- [ ] **Zustände auf dem Globus**: Ladeanzeige, solange keine Daten da sind, und ein Fehlertext, wenn das Laden scheitert.

### Später

- [ ] Größe nach Objekttyp, Trümmer dezent darstellen
- [ ] Leuchtspur in Flugrichtung
- [x] Bahnringe, die dicht an der Kamera vorbeilaufen, dünner zeichnen (`CameraFittedTube`). Beim Startabstand (4,5 Erdradien) steht die Kamera innerhalb der GPS- und geostationären Bahnen, deren Ringe sonst als breite Bänder quer durchs Bild liefen.
- [ ] Bahnringe abschaltbar machen, wenn viele Gruppen gleichzeitig an sind

### Fertig, wenn

Mindestens die Anzahl aus dem Performance-Test (Aufgabe 3) läuft flüssig auf einem echten iPhone, und die ISS wandert sichtbar über die Erde.

---

## 6. Antippen und Details

**Bereich:** UI/UX · **Modul:** `Features`, dazu `GlobeRenderer` für die Auswahl

**Ziel:** Einen Satelliten antippen und seine wichtigsten Daten live sehen.

### Muss

- [x] **Antippen**: Ausgewählt wird der Satellit, der dem Finger auf dem Bildschirm am nächsten ist (innerhalb von 44 Punkten, `SatelliteTapFinder`). Die kleinen Punkte direkt zu treffen wäre zu schwer. Hervorgehobene Satelliten (ISS) bekommen 12 Punkte Vorsprung, weil kleine Satelliten, die von der ISS ausgesetzt wurden, oft fast an derselben Stelle fliegen.
- [x] Nur **sichtbare** Satelliten sind antippbar, nicht die hinter der Erde (Rechnung: Trifft die Linie Kamera → Satellit vorher die Erdkugel?).
- [x] Der **ausgewählte Satellit** wird hervorgehoben: größerer Punkt mit weißem Schein, kräftiger Bahnring (`SatelliteDrawer`).
- [x] **Detailansicht** (`SatelliteDetailView`) mit drehbarem **3D-Modell** und den Werten: Gruppe, NORAD-Nummer, internationale Kennung, Startjahr, Breite/Länge, Höhe, Geschwindigkeit (km/s und km/h), Bahnart, Umlaufzeit, Bahnneigung, niedrigster/höchster Punkt, angedockte Raumschiffe, Stand der Bahndaten.
- [x] Die Werte **aktualisieren sich live** jede Sekunde.
- [x] **iPhone**: Karte von unten (Sheet, halbe oder volle Höhe), der Globus bleibt bei halber Höhe sichtbar und antippbar.
- [ ] **iPad**: als Fenster in der Mitte, darin Modell und Werte nebeneinander (ab 600 Punkten Breite). Eingebaut, aber noch nicht auf dem iPad getestet.
- [x] **Schließen** per Wischen nach unten, mit dem X oder durch Tippen ins Leere auf dem Globus.
- [ ] **Barrierefreiheit**: Die Werte stehen in `LabeledContent`, VoiceOver liest „Höhe, 420 km“. Dynamic Type kommt von SwiftUI. Noch nicht mit VoiceOver ausprobiert.
- [x] Zahlen im Format der Region, Einheiten km, km/s und km/h.

### Später

- [ ] Kamera **folgt** dem ausgewählten Satelliten. Bisher dreht sie sich einmal hin (Aufgabe 7) und bleibt dann stehen.
- [ ] Favoriten, Teilen
- [x] Bei Raumstationen die **angedockten Raumschiffe** auflisten (Abschnitt „Angedockt“).
- [x] **3D-Modell** des Satelliten in der Detailansicht (`SatelliteModelView`, `SatelliteModelScene`, `SatelliteModelCatalog`). Man kann es mit dem Finger drehen und zoomen. Modelle von [NASA 3D Resources](https://github.com/nasa/NASA-3D-Resources), frei nutzbar (nur ohne NASA-Logo und ohne den Eindruck, die NASA empfehle die App):
  - **Eigenes Modell:** ISS, Hubble, Swift, Fermi, TESS, CYGNSS (8 Satelliten), GOES 16–19, Suomi NPP
  - **Ähnliches Modell:** ältere GOES (EWS-G), NOAA 20/21 (JPSS, Bauart wie Suomi NPP). Unter dem Modell steht „Ähnliches Modell“.
  - **Beispielmodell** (aus dem NASA „Satellite Kit“) für alle anderen: GPS, Galileo, Meteosat, Metop, FengYun, Himawari, Meteor, Tiangong, Sojus, Dragon usw. Unter dem Modell steht „Beispielmodell“.
  - Für GPS, Galileo, Meteosat und Tiangong gibt es keine freien offiziellen Modelle. ESA bietet für Galileo keine Download-Modelle an, Händlerseiten (CGTrader, Free3D) haben andere Lizenzen.
- [x] Ausrichtung der Modelle: Die längste Seite liegt waagerecht (`SatelliteModelScene.layingFlat`).
- [ ] Eigenes Modell für die Raumstation **Tiangong** (bisher Beispielmodell, die NASA hat keins).
- [ ] Mehr Modelle, z. B. Landsat, Terra, Aqua, Aura, Jason/Sentinel-6, ICESat-2, TDRS, sobald diese Gruppen dazukommen (alle bei NASA 3D Resources vorhanden).

### Fertig, wenn

Man kann die ISS antippen, und die Karte zeigt Höhe, Geschwindigkeit und Umlaufzeit live, auf iPhone und iPad.

---

## 7. Filter, Suche, Bahnlinien

**Bereich:** UI/UX · **Modul:** `Features`, dazu `OrbitCore` und `GlobeRenderer`

**Ziel:** Gezielt Satelliten finden, ein- und ausblenden und ihre Bahn sehen.

### Muss

- [x] **Filter nach Gruppe**: jede Gruppe ein- und ausschaltbar, im Seitenmenü rechts (Knopf mit drei Strichen oben rechts, `SideMenu`).
- [x] **Gruppen aufklappen**: Tippen auf den Gruppennamen listet ihre Satelliten auf (Stationen mit angedockten Schiffen zuerst, dann nach Name). Fehlen die Bahndaten noch, lädt die Gruppe beim Aufklappen. Tippen auf einen Satelliten schaltet seine Gruppe ein, schließt das Menü und dreht den Globus weich dorthin, bis er **in der Bildmitte** steht (`GlobeCamera.centered`, 1 Sekunde, kürzester Weg). Der Zoom bleibt, nur bei hohen Bahnen (GPS, Galileo, geostationär) geht die Kamera weiter zurück. Eine Leiste unten zeigt den Namen und öffnet mit „Details“ die Detailansicht. Sie öffnet sich nicht von allein, weil sie die Bildmitte verdecken würde.
- [ ] **Filter nach Bahnhöhe**: LEO (bis 2.000 km), MEO, GEO (~35.786 km).
- [ ] **Suche** nach Name oder NORAD-ID. Ein Treffer wird ausgewählt, und die Kamera fliegt hin.
- [x] **Bahnlinie** für den ausgewählten Satelliten: Sein Bahnring (180 Punkte, eine Umlaufzeit) wird kräftig hervorgehoben (`SatelliteDrawer`). Gezeichnet wird er als dünner Schlauch mit `AdjustableTube`, weil RealityKit auf dem iPhone keine Linien kennt.
- [x] **Filter bleiben gespeichert**, auch nach einem Neustart (`@AppStorage`).
- [x] **Uhrzeit** oben in der Mitte, sekundengenau. Es ist dieselbe Uhrzeit, für die die Satelliten gezeichnet werden. Bei einer späteren Zeitsteuerung zeigt sie also automatisch die simulierte Zeit.

### Später

- [ ] **Bodenspur**: der Weg des Satelliten über die Erdoberfläche, als Alternative zur Bahnlinie
- [ ] **Filter nach Betreiberland und Objekttyp** (braucht SATCAT, siehe Aufgabe 2)
- [ ] **Favoritenliste**
- [ ] **Push-Benachrichtigung** vor einem Überflug

### Umsetzung

- In Erdkoordinaten (ECEF) schließt sich eine Bahn nicht zu einem Kreis, weil sich die Erde darunter weiterdreht. Für eine geschlossene Ellipse die Linie in TEME zeichnen. Was besser aussieht, beim Umsetzen ausprobieren.

### Fertig, wenn

Man kann nach „ISS" suchen, Starlink ausblenden und die Bahnlinie der ISS sehen.

---

## Offene Entscheidungen

| Frage | Wann entscheiden |
|---|---|
| Wechsel auf 21600 × 10800 und Zoomgrenze | nach Test auf einem echten iPhone (Aufgabe 1) |
| Wie viele Satelliten maximal gleichzeitig: alle oder nur gewählte Gruppen? | nach dem Performance-Test (Aufgabe 3) |
| Aktualisierungsrate der sichtbaren Objekte: jedes Frame oder mit Interpolation | nach dem Performance-Test (Aufgabe 3) |
| Endgültige Bundle-ID (aktuell Platzhalter `test.Orbittracker`) | vor dem ersten TestFlight-Build |
| Monetarisierung: kostenlos, Pro-Version oder Abo? | vor dem Release |
| Uhr in Ortszeit (aktuell) oder zusätzlich UTC | bei Aufgabe 6 |

---

# Teil B – Projektstand

## Bereits umgesetzt

Das Projektgerüst (Phase 0) ist fertig:

- [x] Xcode-Projekt für iPhone und iPad, Mindestversion iOS 18
- [x] Lokales Swift Package `OrbittrackerKit` mit den Modulen `OrbitCore`, `GlobeRenderer` und `Features`
- [x] SatelliteKit (SGP4) eingebunden
- [x] `OrbitDataDecoder` liest Bahndaten im OMM-Format, getestet mit echten ISS-Daten
- [x] Quellenhinweis „Daten: CelesTrak" in der App
- [x] Signing über xcconfig, ohne Team-ID im Projekt
- [x] `.gitignore`, gemeinsames Scheme
- [x] SwiftFormat, SwiftLint und CI eingerichtet. Auf GitHub scheitern Package-Tests und App-Build noch, weil die GitHub-Rechner höchstens Xcode 26.6 haben und das Projekt Xcode 27 braucht.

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
Scripts/                      → Hilfsskripte: Erdtextur, Kartendaten, Wolken, 3D-Modelle umwandeln
Packages/OrbittrackerKit/     → lokales Swift Package, hier liegt der eigentliche Code
├── Sources/OrbitCore         → Datenabruf, Cache, SGP4, Koordinaten, Startort
│   └── Resources             → Ländermittelpunkte, Zeitzonen (JSON)
├── Sources/GlobeRenderer     → Erde, Satelliten, Bahnlinien, Kamera (RealityKit)
│   └── Resources             → Erdbild, Stadtlichter, Wolken, Ländergrenzen, SatelliteModels (USDZ)
├── Sources/Features          → Screens, Filter, Suche, Detailansicht
├── Tests/OrbitCoreTests      → Unit-Tests für Daten und Bahnmechanik
└── Tests/GlobeRendererTests  → Unit-Tests für Kamera und Darstellung
```

Abhängigkeiten zeigen nur in eine Richtung: `Features → GlobeRenderer → OrbitCore`. `OrbitCore` kennt kein UI.

So läuft die App ab:

```
OrbittrackerApp.swift (@main)  →  MainScreen (Features)  →  GlobeView (GlobeRenderer)
                                                              ↑
                                         Positionen kommen aus OrbitCore
```

Es gibt bewusst **keinen Workspace**: Das lokale Package ist direkt im Projekt eingebunden. Das ist einfacher und hat dieselben Vorteile.

In Xcode erscheint `OrbittrackerKit` deshalb im Projektbaum neben dem App-Ordner. Unter **Package Dependencies** steht nur fremder Code (SatelliteKit).

## Standards

### Technik

| Thema | Entscheidung |
|---|---|
| Sprache / UI | Swift 6, SwiftUI |
| Mindestversion | iOS 18.0 |
| 3D | RealityKit für den Globus, SceneKit für das 3D-Modell in der Detailansicht (kein eigenes Metal-Rendering) |
| Bahnberechnung | [SatelliteKit](https://github.com/gavineadie/SatelliteKit) (SGP4, MIT-Lizenz) |
| Datenformat | **OMM als JSON**, kein TLE |
| Backend | keins |

### Daten

- Hauptquelle ist **CelesTrak**, Abruf im OMM-JSON-Format (`gp.php?…&FORMAT=json`).
- **Warum OMM:** Die NORAD-Katalognummern überschreiten 99.999. Das TLE-Format hat dafür nur fünf Stellen, OMM nicht. SatelliteKit liest OMM-JSON direkt (`Elements` ist `Decodable`). In unserem Code geht das über `OrbitDataDecoder` in `OrbitCore`.
- Abgerufen werden **Bahndaten, keine Positionen**. Die Positionen berechnet die App selbst mit SGP4.
- Jede Gruppe höchstens **alle 3 Stunden** abrufen, dazwischen den Cache nutzen. CelesTrak erlaubt frühestens alle 2 Stunden, wer öfter fragt, wird gesperrt.
- Die Quellen („Daten: CelesTrak, Natural Earth · Bilder: NASA") sind in der App sichtbar.
- **3D-Modelle:** NASA 3D Resources (frei nutzbar, kein NASA-Logo verwenden, keine Empfehlung durch die NASA andeuten). Die Detailansicht nennt die NASA als Quelle.
- **Kartendaten:** Natural Earth (gemeinfrei), Zeitzonen-Datenbank (gemeinfrei), NASA Blue Marble und Blue Marble Clouds (gemeinfrei, Credit: NASA Goddard Space Flight Center, Reto Stöckli).
- Datenzugriff liegt hinter einer Schnittstelle in `OrbitCore`, damit sich die Quelle austauschen lässt.
- Vor dem Release die Nutzungsbedingungen von CelesTrak prüfen.

### Berechnung und Darstellung

SGP4 berechnet aus den Bahndaten die Position eines Satelliten zu einem beliebigen Zeitpunkt. RealityKit zeichnet die Positionen.

**Szene:** Alles, was auf dem Globus liegt, wird mit `ScenePositionConverter` (in `OrbitCore`) platziert:

- **Maßstab:** Erdradius = 1 Szeneneinheit = 6.371 km
- **Achsen:** +Y zum Nordpol, +Z auf Breite 0° / Länge 0° (Greenwich), +X auf Länge 90° Ost
- Die Erde steht fest im Ursprung, nur die Kamera bewegt sich.

Damit es bei Tausenden Objekten flüssig bleibt, gilt:

- **Sichtbare Objekte** (auf der Seite der Erde, die zur Kamera zeigt, und im Bild) werden flüssig aktualisiert und richtig gerendert.
- **Objekte hinter der Erde** werden nur **einmal pro Sekunde** neu berechnet.
- Die Berechnung läuft im Hintergrund, nie auf dem Main Thread.
- **Bahnringe** werden nur alle 30 Minuten neu berechnet. Dazwischen dreht `EarthRotationCalculator.sceneRotation` sie mit der Erde mit, weil eine Bahn fast fest zu den Sternen steht.
- Wie genau die sichtbaren Objekte aktualisiert werden (jedes Frame oder mit Interpolation), entscheiden wir nach dem Performance-Test in [Aufgabe 3](#3-positionen-berechnen).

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
- Jeder Typ (`struct`, `class`, `enum`) bekommt über sich einen Doc-Kommentar: ein Satz, was er ist, dann kurze Stichpunkte, was er macht.
- **Namen sagen, was ein Typ macht**, z. B. `OrbitDataDownloader` statt `CelesTrakClient` oder `SunPositionCalculator` statt `SolarPosition`. Die Datei heißt wie der Typ darin.
- **Kommentare für Programmieranfänger**: Swift-Begriffe beim ersten Auftauchen in einer Datei kurz erklären (z. B. `async`/`await`, `guard`, `@State`) und bei jeder Rechnung sagen, was sie bedeutet.

### Git

- `main` ist immer baubar. Gearbeitet wird in Branches (`feature/…`, `fix/…`), gemergt über Pull Requests.
- Kleine Pull Requests: ein Thema pro PR, am besten eine Aufgabe oder ein Teil davon.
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
| 2026-11-04 | Positionen werden **lokal mit SGP4 berechnet**, nicht über eine API abgefragt |
| 2026-11-04 | Bahndaten **alle 3 Stunden** abrufen |
| 2026-11-04 | Aufgabenliste mit sieben Aufgaben (Teil A) |
| 2026-11-04 | Erdtextur: NASA Blue Marble NG (Juli), zunächst **8K**, später ggf. 21600 in Kacheln |
| 2026-11-04 | Maßstab **Erdradius = 1**, Achsen siehe `ScenePositionConverter` |
| 2026-11-04 | Erdkugel wird selbst gebaut (`EarthSphereShape`), nicht mit `generateSphere` |
| 2026-11-04 | Startansicht über dem Land des Nutzers, ermittelt aus der Region-Einstellung, **ohne Standortdaten** |
| 2026-11-04 | Eigene Kamerasteuerung statt `.orbit`: Kamera höchstens bis **80° Nord/Süd**, Zoom von 1,3 bis 25 Erdradien |
| 2026-11-04 | **ISS** als erstes Beispiel: gelber Punkt, Position 1× pro Sekunde |
| 2026-11-04 | Bahnlinie als **geschlossener Ring im Raum** (TEME, mit der aktuellen Erddrehung umgerechnet), nicht als Spur über dem Boden |
| 2026-11-04 | **Seitenmenü rechts** mit Schaltern pro Gruppe, Start nur mit Raumstationen |
| 2026-11-04 | **Bahnringe für alle Satelliten**, ISS kräftiger. Objekte unter 10 km Abstand werden zu einem Punkt zusammengefasst (angedockte Module und Raumschiffe) |
| 2026-11-04 | **Starlink** erst mit gemeinsamem Mesh (Aufgabe 5), bis dahin ausgegraut |
| 2026-11-25 | **Sonnenstand und Satelliten** nutzen dieselbe Uhrzeit aus `MainScreen`, keine eigene Taktung für das Licht |
| 2026-12-16 | Bahndaten werden **beim Start, bei Rückkehr in den Vordergrund und beim Wiederverbinden** geprüft, offline nur gespeicherte Daten |
| 2026-12-16 | Startansicht über dem Land aus **Region, sonst Zeitzone**, ohne Standortfreigabe. Wolken als festes NASA-Bild, Atmosphäre als Scheibe hinter der Erde statt Shader, Grenzen und Gitter schaltbar, eigener Standort nur nach Einschalten |
| 2026-12-16 | `SatelliteGroupMenu` → `SideMenu` (enthält jetzt auch die Anzeige-Schalter), `OrbitTubeShape` → `AdjustableTube` (baut jetzt auch Gitter und Grenzen und kann ihre Dicke ändern) |
| 2026-12-17 | Detailansicht als **Sheet** auf iPhone und iPad statt Seitenleiste auf dem iPad. Grund: Der Nutzer wollte Modell und Werte nebeneinander, dafür ist die schmale Seitenleiste zu eng. Auf dem iPad stehen sie im Fenster nebeneinander |
| 2026-12-17 | 3D-Modelle von **NASA 3D Resources**, für Satelliten ohne eigenes Modell ein gekennzeichnetes Beispielmodell. Modelle werden in Blender nach USDZ umgewandelt und auf 20.000 Flächen vereinfacht |
| 2026-12-23 | 3D-Modell in der Detailansicht mit **SceneKit** statt RealityKit. Grund: Zwei `RealityView` gleichzeitig frieren ein (gemessen: 1 bis 2 von 6 Bildern neu, mit SceneKit 6 von 6) |
| 2026-12-23 | Auswahl im Menü dreht den Globus zum Satelliten und zeigt nur eine **Leiste mit Namen**. Die Detailansicht öffnet erst „Details“, weil sie sonst die Bildmitte verdeckt |
| 2026-12-16 | Linien werden nah an der Kamera dünner, statt fester Dicke. Grund: GPS-Bahnen liefen beim Start über Europa als dicke Bänder durchs Bild |
| 2026-12-16 | Typen nach ihrer Aufgabe umbenannt (z. B. `RootView` → `MainScreen`, `SatelliteLayer` → `SatelliteDrawer`), Code für Anfänger kommentiert. Der Speichername `enabledCategories` bleibt, damit die Gruppenauswahl erhalten bleibt |
