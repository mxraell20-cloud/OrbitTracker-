# Graph Report - orbittracker  (2026-12-23)

## Corpus Check
- 62 files · ~33,523 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 18 file(s) not represented in the graph (top: .usdz 9, (none) 3, .example 1)

## Summary
- 688 nodes · 1352 edges · 27 communities (21 shown, 6 thin omitted)
- Extraction: 87% EXTRACTED · 13% INFERRED · 0% AMBIGUOUS · INFERRED: 179 edges (avg confidence: 0.88)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `2a32aeff`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- prepare-map-data.py
- SatelliteTracker
- Teil A – Aufgaben
- SatelliteOnGlobe
- AdjustableTube
- steps
- GlobeCamera
- .expect
- .patch
- Foundation
- OrbitDataDownloader
- OrbittrackerTests
- .swiftlint.yml
- PackageDescription
- prepare-earth-texture.sh
- Muss
- SideMenu
- SatelliteGroup
- SatelliteGroupLoader
- .body
- MainScreen
- OrbitClass
- SatelliteModel
- .nearestSatellite
- SatelliteDetailView
- OrbittrackerApp

## God Nodes (most connected - your core abstractions)
1. `SatelliteGroup` - 29 edges
2. `MainScreen` - 25 edges
3. `OrbitCore` - 23 edges
4. `SatelliteDetailView` - 21 edges
5. `GlobeCamera` - 21 edges
6. `GlobeView` - 20 edges
7. `SideMenu` - 19 edges
8. `SatelliteOnGlobe` - 19 edges
9. `simd` - 18 edges
10. `.body` - 18 edges

## Surprising Connections (you probably didn't know these)
- `Später` --references--> `CameraFittedTube`  [INFERRED]
  README.md → Packages/OrbittrackerKit/Sources/GlobeRenderer/AdjustableTube.swift
- `Muss` --references--> `EarthRotationCalculator`  [INFERRED]
  README.md → Packages/OrbittrackerKit/Sources/OrbitCore/EarthRotationCalculator.swift
- `Entscheidungen` --references--> `MainScreen`  [INFERRED]
  README.md → Packages/OrbittrackerKit/Sources/Features/MainScreen.swift
- `Muss` --references--> `MainScreen`  [INFERRED]
  README.md → Packages/OrbittrackerKit/Sources/Features/MainScreen.swift
- `Muss` --references--> `SatelliteDetailView`  [INFERRED]
  README.md → Packages/OrbittrackerKit/Sources/Features/SatelliteDetailView.swift

## Import Cycles
- None detected.

## Communities (27 total, 6 thin omitted)

### Community 0 - "prepare-map-data.py"
Cohesion: 0.09
Nodes (14): clean_up(), clear_scene(), export_usdz(), main(), remove_leftovers(), simplify(), cloud_image(), country_borders() (+6 more)

### Community 1 - "SatelliteTracker"
Cohesion: 0.07
Nodes (6): EarthRotationCalculator, SatelliteTracker, .id, .periodMinutes, EarthRotationCalculatorTests, ScenePositionConverterTests

### Community 2 - "Teil A – Aufgaben"
Cohesion: 0.05
Nodes (45): EarthSphereShape, OrbitDataDecoder, ScenePositionConverter, 1. Erdkugel, 3. Positionen berechnen, 4. In Erdkoordinaten umrechnen, 5. Satelliten anzeigen, 6. Antippen und Details (+37 more)

### Community 3 - "SatelliteOnGlobe"
Cohesion: 0.06
Nodes (18): GlobeView, .body, RenderMemory, OrbitRingTimestamp, SatelliteDrawer, SelectedOrbitMark, SatelliteColor, blue (+10 more)

### Community 4 - "AdjustableTube"
Cohesion: 0.11
Nodes (10): Metal, AdjustableTube, CameraFittedTube, Mode, eachPoint, wholeTube, Vertex, MapLinesBuilder (+2 more)

### Community 5 - "steps"
Cohesion: 0.10
Nodes (24): runs-on, steps, concurrency, cancel-in-progress, group, jobs, app, lint (+16 more)

### Community 6 - "GlobeCamera"
Cohesion: 0.08
Nodes (8): GlobeCamera, .position, .dragGesture, .zoomGesture, GeoCoordinate, StartLocationFinder, GlobeCameraTests, StartLocationFinderTests

### Community 7 - ".expect"
Cohesion: 0.07
Nodes (7): SatelliteModelCatalogTests, OrbitDataDecoderTests, OrbitDataDownloaderTests, StubURLProtocol, SatelliteDetailsTests, SatelliteTrackerTests, fixture()

### Community 8 - ".patch"
Cohesion: 0.06
Nodes (19): AtmosphereGlowBuilder, GlowError, drawingFailed, CityLightsImageMaker, LoadError, contextCreationFailed, imageCouldNotBeLoaded, imageCreationFailed (+11 more)

### Community 9 - "Foundation"
Cohesion: 0.08
Nodes (16): CoreGraphics, Features, Foundation, GlobeRenderer, ImageIO, Observation, OrbitCore, os (+8 more)

### Community 10 - "OrbitDataDownloader"
Cohesion: 0.22
Nodes (4): FetchError, badStatus, noCachedData, OrbitDataDownloader

### Community 11 - "OrbittrackerTests"
Cohesion: 0.14
Nodes (4): Orbittracker, OrbittrackerTests, OrbittrackerUITests, XCTest

### Community 12 - ".swiftlint.yml"
Cohesion: 0.20
Nodes (9): disabled_rules, excluded, identifier_name, min_length, included, line_length, error, warning (+1 more)

### Community 15 - "Muss"
Cohesion: 0.20
Nodes (7): Network, InternetConnectionMonitor, 2. Bahndaten holen, Fertig, wenn, Muss, Später, Umsetzung

### Community 17 - "SatelliteGroup"
Cohesion: 0.13
Nodes (12): SatelliteGroup, .celesTrakGroup, .color, galileo, gps, .id, .isAvailable, science (+4 more)

### Community 18 - "SatelliteGroupLoader"
Cohesion: 0.20
Nodes (7): .selectedSatellite, .visibleSatellites, LoadState, failed, loaded, loading, SatelliteGroupLoader

### Community 19 - ".body"
Cohesion: 0.28
Nodes (3): CoreLocation, .body, UserLocationTracker

### Community 20 - "MainScreen"
Cohesion: 0.21
Nodes (5): MainScreen, .enabledGroups, .isDetailOpen, .tappedSatelliteID, .topBar

### Community 21 - "OrbitClass"
Cohesion: 0.15
Nodes (8): OrbitClass, elliptical, geostationary, high, low, medium, .name, SatelliteDetails

### Community 22 - "SatelliteModel"
Cohesion: 0.06
Nodes (23): .modelArea, ModelPose, .orientation, Match, exact, generic, similar, Rule (+15 more)

### Community 24 - "SatelliteDetailView"
Cohesion: 0.26
Nodes (4): SatelliteDetailView, .body, .model, .valueList

## Knowledge Gaps
- **64 isolated node(s):** `Features`, `Orbittracker`, `PackageDescription`, `.topBar`, `.tappedSatelliteID` (+59 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 224 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **6 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `SatelliteModel` connect `SatelliteModel` to `SatelliteDetailView`, `Foundation`, `.expect`?**
  _High betweenness centrality (0.072) - this node is a cross-community bridge._
- **Are the 5 inferred relationships involving `MainScreen` (e.g. with `.body` and `SatelliteGroupLoader`) actually correct?**
  _`MainScreen` has 5 INFERRED edges - model-reasoned connections that need verification._
- **What connects `Features`, `Orbittracker`, `PackageDescription` to the rest of the system?**
  _64 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `prepare-map-data.py` be split into smaller, more focused modules?**
  _Cohesion score 0.08819345661450925 - nodes in this community are weakly interconnected._
- **Why does `MainScreen` connect `MainScreen` to `Teil A – Aufgaben`, `SatelliteOnGlobe`, `Foundation`, `Muss`, `SideMenu`, `SatelliteGroup`, `SatelliteGroupLoader`, `.body`, `OrbittrackerApp`?**
  _High betweenness centrality (0.064) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `SatelliteDetailView` (e.g. with `.body` and `Muss`) actually correct?**
  _`SatelliteDetailView` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Should `SatelliteTracker` be split into smaller, more focused modules?**
  _Cohesion score 0.0707070707070707 - nodes in this community are weakly interconnected._