# Graph Report - orbittracker  (2026-11-25)

## Corpus Check
- 37 files · ~12,391 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 9 file(s) not represented in the graph (top: (none) 3, .example 1, .xcconfig 1)

## Summary
- 383 nodes · 624 edges · 16 communities (13 shown, 3 thin omitted)
- Extraction: 92% EXTRACTED · 8% INFERRED · 0% AMBIGUOUS · INFERRED: 47 edges (avg confidence: 0.9)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `ffa5a6b7`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- SatelliteCategory
- TrackedSatellite
- Teil A – Aufgaben
- GlobeView
- MarkerColor
- steps
- OrbitCamera
- StubURLProtocol
- .decode
- Foundation
- .elements
- OrbittrackerTests
- .swiftlint.yml
- PackageDescription
- prepare-earth-texture.sh
- .tube

## God Nodes (most connected - your core abstractions)
1. `SatelliteCategory` - 26 edges
2. `TrackedSatellite` - 21 edges
3. `MarkerColor` - 17 edges
4. `OrbitCamera` - 16 edges
5. `GlobeSatellite` - 15 edges
6. `RootView` - 14 edges
7. `GlobeView` - 14 edges
8. `OrbitCore` - 12 edges
9. `SatelliteMenu` - 12 edges
10. `CelesTrakClient` - 12 edges

## Surprising Connections (you probably didn't know these)
- `Muss` --references--> `EarthRotation`  [INFERRED]
  README.md → Packages/OrbittrackerKit/Sources/OrbitCore/EarthRotation.swift
- `Muss` --references--> `TrackedSatellite`  [INFERRED]
  README.md → Packages/OrbittrackerKit/Sources/OrbitCore/TrackedSatellite.swift
- `Muss` --references--> `SatelliteCategory`  [INFERRED]
  README.md → Packages/OrbittrackerKit/Sources/Features/SatelliteCategory.swift
- `Muss` --references--> `SatelliteMenu`  [INFERRED]
  README.md → Packages/OrbittrackerKit/Sources/Features/SatelliteMenu.swift
- `Muss` --references--> `OrbitCamera`  [INFERRED]
  README.md → Packages/OrbittrackerKit/Sources/GlobeRenderer/OrbitCamera.swift

## Import Cycles
- None detected.

## Communities (16 total, 3 thin omitted)

### Community 0 - "SatelliteCategory"
Cohesion: 0.07
Nodes (22): OrbittrackerApp, .body, RootView, .body, .enabledCategories, .topBar, .visibleSatellites, SatelliteCatalog (+14 more)

### Community 1 - "TrackedSatellite"
Cohesion: 0.10
Nodes (9): LoadState, failed, loaded, loading, EarthRotation, TrackedSatellite, .id, .periodMinutes (+1 more)

### Community 2 - "Teil A – Aufgaben"
Cohesion: 0.05
Nodes (40): OMMDecoder, 2. Bahndaten holen, 3. Positionen berechnen, 4. In Erdkoordinaten umrechnen, 5. Satelliten anzeigen, 6. Antippen und Details, Berechnung und Darstellung, Bereits umgesetzt (+32 more)

### Community 3 - "GlobeView"
Cohesion: 0.07
Nodes (13): EarthMesh, GlobeView, .body, RenderState, SolarPosition, SceneCoordinates, SceneCoordinatesTests, 1. Erdkugel (+5 more)

### Community 4 - "MarkerColor"
Cohesion: 0.09
Nodes (13): GlobeSatellite, .id, MarkerColor, blue, .color, cyan, green, .material (+5 more)

### Community 5 - "steps"
Cohesion: 0.10
Nodes (24): runs-on, steps, concurrency, cancel-in-progress, group, jobs, app, lint (+16 more)

### Community 6 - "OrbitCamera"
Cohesion: 0.13
Nodes (5): .dragGesture, .zoomGesture, OrbitCamera, .position, OrbitCameraTests

### Community 8 - ".decode"
Cohesion: 0.16
Nodes (3): OMMDecoderTests, fixture(), TrackedSatelliteTests

### Community 9 - "Foundation"
Cohesion: 0.10
Nodes (14): Features, Foundation, GlobeRenderer, Observation, OrbitCore, os, EarthEntity, LoadError (+6 more)

### Community 10 - ".elements"
Cohesion: 0.10
Nodes (11): CoreGraphics, ImageIO, LoadError, contextCreationFailed, imageCouldNotBeLoaded, imageCreationFailed, textureMissing, NightLightsTexture (+3 more)

### Community 11 - "OrbittrackerTests"
Cohesion: 0.14
Nodes (4): Orbittracker, OrbittrackerTests, OrbittrackerUITests, XCTest

### Community 12 - ".swiftlint.yml"
Cohesion: 0.20
Nodes (9): disabled_rules, excluded, identifier_name, min_length, included, line_length, error, warning (+1 more)

### Community 15 - ".tube"
Cohesion: 0.17
Nodes (6): OrbitLineMesh, 7. Filter, Suche, Bahnlinien, Fertig, wenn, Muss, Später, Umsetzung

## Knowledge Gaps
- **39 isolated node(s):** `Features`, `Orbittracker`, `PackageDescription`, `.topBar`, `.enabledCategories` (+34 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 164 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **3 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `TrackedSatellite` connect `TrackedSatellite` to `SatelliteCategory`, `Teil A – Aufgaben`, `MarkerColor`, `.decode`, `Foundation`?**
  _High betweenness centrality (0.152) - this node is a cross-community bridge._
- **Are the 4 inferred relationships involving `OrbitCamera` (e.g. with `.longitudeWrapsAroundDateLine()` and `.zoomHalvesHeightAboveGround()`) actually correct?**
  _`OrbitCamera` has 4 INFERRED edges - model-reasoned connections that need verification._
- **What connects `Features`, `Orbittracker`, `PackageDescription` to the rest of the system?**
  _39 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `SatelliteCategory` be split into smaller, more focused modules?**
  _Cohesion score 0.07073170731707316 - nodes in this community are weakly interconnected._
- **Why does `GlobeSatellite` connect `MarkerColor` to `SatelliteCategory`, `Foundation`, `GlobeView`, `TrackedSatellite`?**
  _High betweenness centrality (0.112) - this node is a cross-community bridge._
- **Should `TrackedSatellite` be split into smaller, more focused modules?**
  _Cohesion score 0.09803921568627451 - nodes in this community are weakly interconnected._
- **Why does `SatelliteCategory` connect `SatelliteCategory` to `Foundation`, `Teil A – Aufgaben`, `MarkerColor`?**
  _High betweenness centrality (0.101) - this node is a cross-community bridge._