# Orbittracker

iOS-App für iPhone und iPad: eine interaktive 3D-Erde, um die echte Satelliten (ISS, Starlink …) in Echtzeit kreisen. Satelliten lassen sich filtern, zoomen und antippen, um Höhe, Geschwindigkeit und Umlaufzeit zu sehen.

> **Stand:** Das Projektgerüst steht (siehe [Teil B](#teil-b--projektstand)). Die Erde mit NASA-Textur lässt sich drehen und zoomen ([Aufgabe 1](#1-erdkugel)). Raumstationen, GPS, Galileo, Wetter- und Wissenschaftssatelliten fliegen live um die Erde und lassen sich über das Menü oben rechts ein- und ausschalten. Jeder Satellit hat seinen Bahnring, die ISS einen kräftigeren. Angedockte Module und Raumschiffe zählen als ein Punkt mit ihrer Station. Oben in der Mitte steht die Uhrzeit.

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
| 6 | [Antippen und Details](#6-antippen-und-details) | UI/UX | Features | 5 | offen |
| 7 | [Filter, Suche, Bahnlinien](#7-filter-suche-bahnlinien) | UI/UX | Features | 6 | begonnen (Menü) |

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

**Bereich:** 3D · **Modul:** `GlobeRenderer` · **Dateien:** `GlobeView.swift`, `EarthEntity.swift`, `EarthMesh.swift`

**Ziel:** Eine realistische Erde, die man mit den Fingern drehen und zoomen kann und die flüssig läuft.

Umgesetzt wird in Stufen, jede für sich lauffähig:

| Stufe | Inhalt | Status |
|---|---|---|
| 1a | Kugel mit 8K-Textur, Drehen, Zoomen | Kugel, Drehen und Zoomen mit Grenzen fertig. Offen: Nachschwingen, Doppeltippen, Startansicht |
| 1b | Sonnenlicht nach Datum und Uhrzeit, Tag-Nacht-Grenze mit Stadtlichtern | fertig |
| 1c | Wolken, glänzende Ozeane, Relief | Wolken und Relief fertig, glänzende Ozeane keine Ahnung |
| 1d | Ländergrenzen als Linien ([Natural Earth](https://www.naturalearthdata.com), gemeinfrei) | fertig |
| 1e | Atmosphäre als Leuchtrand | fertig |

### Muss

- [x] **Erdtextur**: NASA Blue Marble Next Generation, Juli, von 21600 × 10800 auf 8192 × 4096 verkleinert. Erzeugt mit `Scripts/prepare-earth-texture.sh`.
- [x] **Textur richtig ausgerichtet**: Längengrad 0 (Greenwich) und der Nordpol liegen an der richtigen Stelle. Die Kugel wird dafür selbst gebaut (`EarthMesh`) und nutzt dieselbe Rechnung wie später die Satelliten (`SceneCoordinates`).
- [x] **Drehen** per Wischgeste. Dabei kreist die Kamera um die Erde, die Erde selbst bleibt fest. Die Erdoberfläche folgt dem Finger, nah herangezoomt dreht sie sich langsamer.
- [x] **Eigene Kamerasteuerung** (`OrbitCamera`, `GlobeView`) statt `realityViewCameraControls(.orbit)`, weil `.orbit` keine Grenzen kennt.
- [x] **Senkrecht begrenzt**: Die Kamera kommt höchstens bis 80° Nord oder Süd. So kann die Erde nicht über den Pol kippen und auf dem Kopf stehen.
- [ ] **Nachschwingen**: Nach dem Loslassen dreht die Ansicht kurz weiter und bremst ab.
- [x] **Zoomen** per Pinch, mit Grenzen: frühestens 1,3 Erdradien vom Mittelpunkt (~1.900 km über dem Boden), höchstens 25 Erdradien, damit geostationäre Satelliten (~36.000 km Höhe) im Hochformat ins Bild passen. Die Grenzen stehen in `OrbitCamera` und werden nach dem Test auf einem echten iPhone feinjustiert.
- [ ] **Startansicht über dem Land des Nutzers**, ohne Standortfreigabe. Die App erkennt das Land aus den Geräteeinstellungen und dreht die Kamera beim Start darüber (z. B. Deutschland bei Region „DE"). Reihenfolge:
  1. Region-Einstellung des Geräts (`Locale.current.region`, z. B. `DE`) → Mittelpunkt des Landes
  2. Falls keine Region gesetzt ist: Zeitzone (`TimeZone.current`, z. B. `Europe/Berlin`) → grobe Position
  3. Sonst: Breite 0° / Länge 0° wie bisher
- [ ] **Doppeltippen** setzt die Ansicht zurück, und zwar auf diese Startansicht.
- [x] **Licht**: eine gerichtete Lichtquelle als Sonne, damit die Kugel räumlich wirkt. Bis dahin zeigt `UnlitMaterial` die Textur ohne Licht.
- [x] **Hintergrund**: Schwarz. Ein Sternenhimmel kann später kommen.
- [ ] Läuft auf **iPhone und iPad**, im Hoch- und Querformat. Bisher nur auf dem iPhone im Hochformat getestet.
- [x] **Quellenangabe** für die Textur in der App („Bild: NASA Earth Observatory").
- [ ] **Ladezeit**: Das 8K-JPEG braucht im Simulator etwa 3 Sekunden, bis die Erde erscheint. Messen auf einem echten Gerät, eventuell vorkomprimierte Textur (ASTC/KTX) verwenden.
- [ ] **Speicher** auf einem echten Gerät messen (8K unkomprimiert ~134 MB).
- [ ] **Pole verschmiert**: Direkt an Nord- und Südpol ist die Textur sternförmig verzogen, weil dort die ganze oberste bzw. unterste Bildzeile in einen Punkt läuft. Prüfen, ob es mit Licht und Wolken (1b, 1c) noch auffällt. Sonst die Pole mit einer eigenen Kappe überdecken.

### Später

- [x] **Tag-Nacht-Grenze** nach dem echten Sonnenstand, Nachtseite mit Stadtlichtern (NASA Black Marble)
- [x] **Wolken und Wetter**: eine zweite, etwas größere Kugel mit durchsichtiger Wolkentextur. Zuerst ein festes Bild, später live (z. B. NASA GIBS). Lizenz und Aktualisierung vorher prüfen.
- [x] **Atmosphäre** als leichter Leuchtrand
- [x] **Gitter** aus Längen- und Breitengraden, **Ländergrenzen**, beides ein- und ausblendbar
- [ ] **Eigener Standort** als Markierung (braucht die Standortfreigabe)
- [ ] **Schärfere Textur** (21600 × 10800) für nahes Zoomen. Muss in mindestens zwei Kacheln geteilt werden, weil die GPU höchstens 16.384 Pixel pro Seite lädt. `EarthMesh.patch` kann dafür schon Ausschnitte der Erde bauen.
- [ ] **Nahansicht mit MapKit**: Beim sehr nahen Zoom oder Tippen auf einen Ort (z. B. Raketenstartplatz) zu Apples Satellitenkarte wechseln. Die NASA-Karten sind dafür zu grob (beste Stufe 500 m pro Pixel).

### Umsetzung

- Kamerasteuerung: `OrbitCamera` speichert Breite, Länge und Abstand der Kamera und hält alle Grenzen ein. `GlobeView` gibt nur die Fingerbewegungen von `DragGesture` und `MagnifyGesture` weiter. Die Rechnung ist ohne Simulator getestet (`Tests/GlobeRendererTests`).
- Die Kamera bewegt sich, nicht die Erde. Ausgerichtet wird die Erde nur rechnerisch, siehe [Aufgabe 4](#4-in-erdkoordinaten-umrechnen).
- **Maßstab und Achsen** stehen in `SceneCoordinates` (siehe [Berechnung und Darstellung](#berechnung-und-darstellung)).
- Die Kugel hat 128 × 64 Felder. Falls der Rand beim Zoomen eckig wirkt, mehr Felder nehmen.
- **Startansicht:** Nicht die Sprache verwenden: Deutsch gibt es in DE, AT und CH, Englisch fast überall. Die Region-Einstellung ist eindeutiger und braucht keine Erlaubnis. Das App-Store-Land (StoreKit `Storefront.current`) wäre auch möglich, ist aber oft falsch, z. B. bei einem US-Konto im Ausland. Die Mittelpunkte der Länder kommen aus Natural Earth (Feld `LABEL_X`/`LABEL_Y`), das wir für die Ländergrenzen (Stufe 1d) ohnehin brauchen. Die Funktion „Land → Breite/Länge" gehört nach `OrbitCore` und bekommt Tests.

### Fertig, wenn

Die texturierte Erde läuft auf einem echten iPhone mit 60 fps und lässt sich drehen und zoomen. Schaut man auf Längengrad 0, liegen Europa und Afrika an der richtigen Stelle.

---

## 2. Bahndaten holen

**Bereich:** Daten · **Modul:** `OrbitCore`

**Ziel:** Die App hat immer möglichst aktuelle Bahndaten. Sie lädt sie höchstens alle 3 Stunden und funktioniert auch ohne Internet.

Wir laden **keine Positionen**, sondern die Bahndaten. Die Positionen berechnet die App selbst (Aufgabe 3). Darum reicht ein Abruf alle paar Stunden.

### Muss

- [ ] **Schnittstelle `ElementsSource`** („gib mir die Bahndaten für Gruppe X"). So lässt sich die Quelle austauschen, und Tests nutzen eine Fake-Quelle statt des Internets.
- [ ] **`CelesTrakClient`** lädt `https://celestrak.org/NORAD/elements/gp.php?…&FORMAT=json` mit `URLSession` und gibt die Antwort an `OMMDecoder`. Fertig für einzelne Satelliten (`CATNR=25544`), Gruppen (`GROUP=…`) fehlen noch.
- [x] **Gruppen für den Start**: `stations`, `gps-ops`, `galileo`, `weather`, `science` (`SatelliteCategory`). `starlink` ist im Menü, aber ausgegraut bis Aufgabe 5. Geladen wird eine Gruppe erst, wenn sie eingeschaltet ist, mit eigener Cache-Datei pro Gruppe.
- [x] **Cache auf dem Gerät**: die JSON-Antwort pro Gruppe mit Zeitstempel speichern. Ort: Application Support, nicht Caches, denn den Caches-Ordner darf iOS jederzeit leeren.
- [ ] **Abrufregel**: nur neu laden, wenn der Cache älter als **3 Stunden** ist. Geprüft wird beim App-Start und wenn die App wieder in den Vordergrund kommt. Kein Laden im Hintergrund. Beim App-Start fertig, beim Zurückkehren in den Vordergrund noch nicht.
- [ ] **Erster Start ohne Internet**: ein mitgelieferter Datensatz im App-Bundle als Notlösung, mit Hinweis auf sein Alter.
- [ ] **Fehler abfangen**: kein Netz, Zeitüberschreitung, Server-Fehler, Sperre durch CelesTrak (HTTP 403), kaputtes JSON. In allen Fällen die alten Daten behalten, einen Hinweis zeigen und nie abstürzen. Alte Daten behalten und Fehlerseiten nicht speichern ist fertig und getestet, der Hinweis in der App fehlt noch.
- [ ] **Fehlerhafte Einzeldatensätze überspringen**, statt die ganze Gruppe zu verwerfen. Der jetzige `OMMDecoder` verwirft bei einem einzigen Fehler alles.
- [ ] **Doppelte Satelliten** (die in mehreren Gruppen stehen) über die NORAD-ID zusammenführen.
- [ ] **Veraltete Datensätze aussortieren**, z. B. mit einer Epoch älter als 30 Tage, weil die Berechnung dann unbrauchbar wird.
- [ ] **Datenalter anzeigen** („Stand: vor 2 Std.").

### Später

- [ ] **Satellitenkatalog (SATCAT)** von CelesTrak dazuladen: Betreiberland, Startdatum, Objekttyp (Nutzlast, Raketenstufe, Trümmer). Nötig für den Filter nach Land in Aufgabe 7.
- [ ] **Manuell aktualisieren** (Pull-to-Refresh), aber auch dann höchstens alle 2 Stunden.
- [ ] Alle aktiven Satelliten (`GROUP=active`) statt einzelner Gruppen. Hängt vom Performance-Test in Aufgabe 3 ab.

### Umsetzung

- Alles mit `async/await`, nichts auf dem Main Thread.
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
- [ ] **Position** (km) und **Geschwindigkeit** (km/s) mit SatelliteKit (SGP4) berechnen. Position fertig (`TrackedSatellite`), Geschwindigkeit fehlt noch.
- [ ] **Rechen-Engine im Hintergrund**, z. B. als `actor`. Sie gibt dem Renderer fertige Positionslisten und blockiert nie den Main Thread.
- [ ] **Taktung nach unserer Regel**: sichtbare Satelliten flüssig, verdeckte 1× pro Sekunde. Dafür braucht die Engine die Kameraposition vom Renderer.
- [ ] **Verdeckt-Prüfung**: Liegt die Erde zwischen Kamera und Satellit? Rechnerisch: Schneidet die Linie Kamera → Satellit die Erdkugel?
- [ ] **Werte für die Detailansicht**: Höhe, Geschwindigkeit, Umlaufzeit (= 1440 ÷ Umläufe pro Tag, in Minuten).
- [ ] **Fehler pro Satellit abfangen**, z. B. bei bereits verglühten Objekten. Betroffene Satelliten ausblenden, nicht abstürzen.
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

- [x] **TEME → ECEF**: um die Erdachse drehen, und zwar um den Winkel der Erddrehung zur aktuellen Uhrzeit (Sternzeit, GMST, aus SatelliteKit). Die Polbewegung lassen wir weg, der Fehler bleibt unter 1 km (`EarthRotation`).
- [ ] **ECEF → Breite, Länge, Höhe** (WGS84) für die Detailansicht.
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
- [x] **Punkte mit fester Bildschirmgröße**: Sie bleiben beim Zoomen gleich groß (`SatelliteLayer.markerSize`). Wichtig für GPS und GEO, die sonst riesig vor der Kamera hängen.
- [x] **Farben nach Gruppe**: Stationen gelb, GPS grün, Galileo blau, Wetter cyan, Wissenschaft lila, Starlink orange. Dieselben Farben im Menü.
- [x] **Bahnringe für alle Satelliten**, halb durchsichtig in der Gruppenfarbe. Ferne Bahnen sind dicker, damit man sie aus der Entfernung noch sieht.
- [x] **Angedockte Objekte zusammenfassen**: CelesTrak führt z. B. Sojus, Progress und Dragon an der ISS als eigene Objekte mit derselben Bahn. Liegen zwei Objekte weniger als 10 km auseinander, wird daraus ein Punkt (`TrackedSatellite.mergingDocked`). Das Menü zeigt z. B. „9 Objekte · 11 angedockt“.
- [ ] **ISS hervorheben**: größer und mit Namen. Bisher ist die ISS ein größerer gelber Punkt mit kräftigerem Bahnring (`SatelliteLayer`), noch ohne Namen.
- [ ] **Flüssige Bewegung** mit 60 fps, ohne Springen.
- [ ] **Positionen übernehmen** aus den Aufgaben 3 und 4, ohne den Main Thread zu bremsen.
- [ ] **Verdeckte Satelliten** werden von der Erde automatisch verdeckt und nur 1× pro Sekunde neu positioniert.
- [ ] **Zustände anzeigen**: Ladeanzeige, solange keine Daten da sind, und ein Fehlertext, wenn das Laden scheitert. Im Menü steht pro Gruppe „lädt …“ oder „nicht geladen“. Auf dem Globus selbst fehlt noch ein Hinweis.

### Später

- [ ] Größe nach Objekttyp, Trümmer dezent darstellen
- [ ] Leuchtspur in Flugrichtung
- [ ] Bahnringe, die dicht an der Kamera vorbeilaufen, ausblenden oder dünner zeichnen. Beim Startabstand (4,5 Erdradien) steht die Kamera innerhalb der geostationären Bahnen (6,6 Erdradien), deren Ringe dann quer durchs Bild laufen.
- [ ] Bahnringe abschaltbar machen, wenn viele Gruppen gleichzeitig an sind

### Fertig, wenn

Mindestens die Anzahl aus dem Performance-Test (Aufgabe 3) läuft flüssig auf einem echten iPhone, und die ISS wandert sichtbar über die Erde.

---

## 6. Antippen und Details

**Bereich:** UI/UX · **Modul:** `Features`, dazu `GlobeRenderer` für die Auswahl

**Ziel:** Einen Satelliten antippen und seine wichtigsten Daten live sehen.

### Muss

- [ ] **Antippen**: Ausgewählt wird der Satellit, der dem Finger auf dem Bildschirm am nächsten ist (innerhalb von etwa 44 Punkten). Die kleinen Punkte direkt zu treffen wäre zu schwer.
- [ ] Nur **sichtbare** Satelliten sind antippbar, nicht die hinter der Erde.
- [ ] Der **ausgewählte Satellit** wird hervorgehoben.
- [ ] **Detailkarte** mit Name, NORAD-ID, Höhe, Geschwindigkeit, Umlaufzeit, Breite/Länge, Bahnneigung und Datenalter.
- [ ] Die Werte in der Karte **aktualisieren sich live**.
- [ ] **iPhone**: Karte von unten (Sheet). **iPad**: Seitenleiste.
- [ ] **Schließen** per Wischen oder Tippen daneben.
- [ ] **Barrierefreiheit**: VoiceOver liest die Werte vor, die Schrift passt sich an die Systemgröße an (Dynamic Type).
- [ ] Zahlen im Format der Region, Einheiten km und km/s.

### Später

- [ ] Kamera folgt dem ausgewählten Satelliten
- [ ] Favoriten, Teilen
- [ ] Bei Raumstationen die **angedockten Raumschiffe** auflisten (steht schon in `TrackedSatellite.dockedNames`).
- [ ] **Bild oder 3D-Modell** des Satelliten in der Detailkarte. Kostenlose Modelle: [NASA 3D Resources](https://github.com/nasa/NASA-3D-Resources) (u. a. ISS als GLB, ohne Copyright, NASA-Richtlinien beachten), [ESA Scifleet](https://www.cosmos.esa.int/web/esac-csa/scifleet) (Lizenz vorher prüfen). Für RealityKit nach USDZ umwandeln (Reality Converter). Auf dem Globus selbst nur sehr nah herangezoomt und stark vergrößert sinnvoll, weil die ISS (109 m) im Maßstab winzig ist.

### Fertig, wenn

Man kann die ISS antippen, und die Karte zeigt Höhe, Geschwindigkeit und Umlaufzeit live, auf iPhone und iPad.

---

## 7. Filter, Suche, Bahnlinien

**Bereich:** UI/UX · **Modul:** `Features`, dazu `OrbitCore` und `GlobeRenderer`

**Ziel:** Gezielt Satelliten finden, ein- und ausblenden und ihre Bahn sehen.

### Muss

- [x] **Filter nach Gruppe**: jede Gruppe ein- und ausschaltbar, im Seitenmenü rechts (Knopf mit drei Strichen oben rechts, `SatelliteMenu`).
- [ ] **Filter nach Bahnhöhe**: LEO (bis 2.000 km), MEO, GEO (~35.786 km).
- [ ] **Suche** nach Name oder NORAD-ID. Ein Treffer wird ausgewählt, und die Kamera fliegt hin.
- [ ] **Bahnlinie** für den ausgewählten Satelliten: eine Umlaufzeit vorausberechnen (z. B. 200 Punkte) und als Linie zeichnen. Für die ISS schon da: 180 Punkte, als dünner Schlauch (`OrbitLineMesh`), weil RealityKit auf dem iPhone keine Linien kennt.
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
| Welche Gruppen beim Start geladen werden | Aufgabe 2 |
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
- [x] `OMMDecoder` liest Bahndaten im OMM-Format, getestet mit echten ISS-Daten
- [x] Quellenhinweis „Daten: CelesTrak" in der App
- [x] Signing über xcconfig, ohne Team-ID im Projekt
- [x] `.gitignore`, gemeinsames Scheme
- [x] SwiftFormat, SwiftLint und CI eingerichtet (die CI ist auf GitHub noch nicht getestet)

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
Scripts/                      → Hilfsskripte, z. B. Erdtextur erzeugen
Packages/OrbittrackerKit/     → lokales Swift Package, hier liegt der eigentliche Code
├── Sources/OrbitCore         → Datenabruf, Cache, SGP4, Koordinaten
├── Sources/GlobeRenderer     → Erde, Satelliten, Bahnlinien, Kamera (RealityKit)
│   └── Resources             → Texturen
├── Sources/Features          → Screens, Filter, Suche, Detailansicht
├── Tests/OrbitCoreTests      → Unit-Tests für Daten und Bahnmechanik
└── Tests/GlobeRendererTests  → Unit-Tests für Kamera und Darstellung
```

Abhängigkeiten zeigen nur in eine Richtung: `Features → GlobeRenderer → OrbitCore`. `OrbitCore` kennt kein UI.

So läuft die App ab:

```
OrbittrackerApp.swift (@main)  →  RootView (Features)  →  GlobeView (GlobeRenderer)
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
| 3D | RealityKit (kein eigenes Metal-Rendering) |
| Bahnberechnung | [SatelliteKit](https://github.com/gavineadie/SatelliteKit) (SGP4, MIT-Lizenz) |
| Datenformat | **OMM als JSON**, kein TLE |
| Backend | keins |

### Daten

- Hauptquelle ist **CelesTrak**, Abruf im OMM-JSON-Format (`gp.php?…&FORMAT=json`).
- **Warum OMM:** Die NORAD-Katalognummern überschreiten 99.999. Das TLE-Format hat dafür nur fünf Stellen, OMM nicht. SatelliteKit liest OMM-JSON direkt (`Elements` ist `Decodable`). In unserem Code geht das über `OMMDecoder` in `OrbitCore`.
- Abgerufen werden **Bahndaten, keine Positionen**. Die Positionen berechnet die App selbst mit SGP4.
- Jede Gruppe höchstens **alle 3 Stunden** abrufen, dazwischen den Cache nutzen. CelesTrak erlaubt frühestens alle 2 Stunden, wer öfter fragt, wird gesperrt.
- Die Quelle („Daten: CelesTrak") ist in der App sichtbar.
- Datenzugriff liegt hinter einer Schnittstelle in `OrbitCore`, damit sich die Quelle austauschen lässt.
- Vor dem Release die Nutzungsbedingungen von CelesTrak prüfen.

### Berechnung und Darstellung

SGP4 berechnet aus den Bahndaten die Position eines Satelliten zu einem beliebigen Zeitpunkt. RealityKit zeichnet die Positionen.

**Szene:** Alles, was auf dem Globus liegt, wird mit `SceneCoordinates` (in `OrbitCore`) platziert:

- **Maßstab:** Erdradius = 1 Szeneneinheit = 6.371 km
- **Achsen:** +Y zum Nordpol, +Z auf Breite 0° / Länge 0° (Greenwich), +X auf Länge 90° Ost
- Die Erde steht fest im Ursprung, nur die Kamera bewegt sich.

Damit es bei Tausenden Objekten flüssig bleibt, gilt:

- **Sichtbare Objekte** (auf der Seite der Erde, die zur Kamera zeigt, und im Bild) werden flüssig aktualisiert und richtig gerendert.
- **Objekte hinter der Erde** werden nur **einmal pro Sekunde** neu berechnet.
- Die Berechnung läuft im Hintergrund, nie auf dem Main Thread.
- **Bahnringe** werden nur alle 30 Minuten neu berechnet. Dazwischen dreht `EarthRotation.sceneRotation` sie mit der Erde mit, weil eine Bahn fast fest zu den Sternen steht.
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
| 2026-11-04 | Maßstab **Erdradius = 1**, Achsen siehe `SceneCoordinates` |
| 2026-11-04 | Erdkugel wird selbst gebaut (`EarthMesh`), nicht mit `generateSphere` |
| 2026-11-04 | Startansicht über dem Land des Nutzers, ermittelt aus der Region-Einstellung, **ohne Standortdaten** |
| 2026-11-04 | Eigene Kamerasteuerung statt `.orbit`: Kamera höchstens bis **80° Nord/Süd**, Zoom von 1,3 bis 25 Erdradien |
| 2026-11-04 | **ISS** als erstes Beispiel: gelber Punkt, Position 1× pro Sekunde |
| 2026-11-04 | Bahnlinie als **geschlossener Ring im Raum** (TEME, mit der aktuellen Erddrehung umgerechnet), nicht als Spur über dem Boden |
| 2026-11-04 | **Seitenmenü rechts** mit Schaltern pro Gruppe, Start nur mit Raumstationen |
| 2026-11-04 | **Bahnringe für alle Satelliten**, ISS kräftiger. Objekte unter 10 km Abstand werden zu einem Punkt zusammengefasst (angedockte Module und Raumschiffe) |
| 2026-11-04 | **Starlink** erst mit gemeinsamem Mesh (Aufgabe 5), bis dahin ausgegraut |
