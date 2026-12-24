#!/usr/bin/env python3
"""Erzeugt die Kartendaten für die App: Ländermittelpunkte, Zeitzonen, Ländergrenzen und Wolken.

Quellen:
- Natural Earth 1:50 Mio., gemeinfrei: https://www.naturalearthdata.com
  (Kopie auf GitHub: https://github.com/nvkelso/natural-earth-vector)
- Zeitzonen-Datenbank (tz), gemeinfrei: die Datei zone.tab, die auf jedem Mac liegt
- NASA Blue Marble Clouds, gemeinfrei, Credit: NASA Goddard Space Flight Center, Reto Stöckli.
  Die NASA hat die Datei offline genommen, deshalb laden wir die Kopie aus dem Internet Archive.

Aufruf aus dem Projektordner:  python3 Scripts/prepare-map-data.py
Braucht Pillow für das Wolkenbild:  pip3 install pillow
"""

import json
import tempfile
import urllib.request
from pathlib import Path

from PIL import Image

NATURAL_EARTH = "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson"
COUNTRIES_URL = f"{NATURAL_EARTH}/ne_50m_admin_0_countries.geojson"
BORDERS_URL = f"{NATURAL_EARTH}/ne_50m_admin_0_boundary_lines_land.geojson"
CLOUDS_URL = (
    "https://web.archive.org/web/2016id_/"
    "https://eoimages.gsfc.nasa.gov/images/imagerecords/57000/57747/cloud_combined_8192.tif"
)
ZONE_TAB = Path("/usr/share/zoneinfo/zone.tab")

PACKAGE = Path("Packages/OrbittrackerKit/Sources")
CORE_RESOURCES = PACKAGE / "OrbitCore/Resources"
GLOBE_RESOURCES = PACKAGE / "GlobeRenderer/Resources"

# Unterhalb dieser Helligkeit ist im Wolkenbild nur Dunst: ganz durchsichtig.
# Ab CLOUD_SOLID ist die Wolke ganz deckend. Dazwischen wird es langsam dichter.
CLOUD_CLEAR = 40
CLOUD_SOLID = 220


def download(url: str, target: Path) -> Path:
    print(f"Lade {url}")
    request = urllib.request.Request(url, headers={"User-Agent": "Orbittracker-Datenskript"})
    with urllib.request.urlopen(request) as response, open(target, "wb") as file:
        file.write(response.read())
    return target


def write_json(data, target: Path) -> None:
    target.parent.mkdir(parents=True, exist_ok=True)
    # Ohne Leerzeichen, damit die Dateien klein bleiben.
    target.write_text(json.dumps(data, separators=(",", ":"), sort_keys=True))
    print(f"Fertig: {target} ({target.stat().st_size // 1024} KB)")


def country_centers(countries_file: Path) -> dict:
    """Ländercode (ISO, z. B. "DE") → [Breite, Länge] des Punktes, an dem Natural Earth den Namen beschriftet."""
    features = json.loads(countries_file.read_text())["features"]
    centers = {}
    # Erst die offiziellen Codes, dann die Ersatzcodes (`_EH`), z. B. für Frankreich und Norwegen,
    # die bei Natural Earth keinen offiziellen Code haben.
    for field in ("ISO_A2", "ISO_A2_EH"):
        for feature in features:
            properties = feature["properties"]
            code = properties[field]
            if code and code != "-99" and code not in centers:
                centers[code] = [round(properties["LABEL_Y"], 2), round(properties["LABEL_X"], 2)]
    return centers


def zone_tab_degrees(text: str, degree_digits: int) -> float:
    """Wandelt z. B. "+5230" (52° 30') oder "-0012345" in Grad um."""
    sign = -1 if text[0] == "-" else 1
    digits = text[1:]
    degrees = int(digits[:degree_digits])
    minutes = int(digits[degree_digits:degree_digits + 2])
    seconds = int(digits[degree_digits + 2:] or 0)
    return sign * (degrees + minutes / 60 + seconds / 3600)


def time_zone_positions() -> dict:
    """Zeitzone (z. B. "Europe/Berlin") → [Breite, Länge] der Stadt, nach der sie benannt ist."""
    positions = {}
    for line in ZONE_TAB.read_text().splitlines():
        if line.startswith("#") or not line.strip():
            continue
        _, coordinates, zone = line.split("\t")[:3]
        # Koordinaten wie "+5230+01322": Breite mit 2 Ziffern für Grad, Länge mit 3.
        split = max(coordinates.rfind("+"), coordinates.rfind("-"))
        latitude = zone_tab_degrees(coordinates[:split], 2)
        longitude = zone_tab_degrees(coordinates[split:], 3)
        positions[zone] = [round(latitude, 2), round(longitude, 2)]
    return positions


def country_borders(borders_file: Path) -> list:
    """Alle Landgrenzen als Linien. Jede Linie ist eine flache Liste [Länge, Breite, Länge, Breite, …]."""
    lines = []
    for feature in json.loads(borders_file.read_text())["features"]:
        geometry = feature["geometry"]
        parts = [geometry["coordinates"]] if geometry["type"] == "LineString" else geometry["coordinates"]
        for part in parts:
            # Auf 2 Nachkommastellen (≈ 1 km) runden reicht und spart viel Platz.
            lines.append([round(value, 2) for point in part for value in point[:2]])
    return lines


def cloud_image(source: Path, target: Path) -> None:
    """Graustufenbild, in dem die Helligkeit sagt, wie deckend die Wolke ist (weiß = deckend)."""
    image = Image.open(source).convert("L").resize((4096, 2048), Image.Resampling.LANCZOS)
    span = CLOUD_SOLID - CLOUD_CLEAR
    curve = [min(max((value - CLOUD_CLEAR) * 255 // span, 0), 255) for value in range(256)]
    image.point(curve).save(target, quality=85)
    print(f"Fertig: {target} ({target.stat().st_size // 1024} KB)")


def main() -> None:
    with tempfile.TemporaryDirectory() as folder:
        work = Path(folder)
        countries = download(COUNTRIES_URL, work / "countries.geojson")
        borders = download(BORDERS_URL, work / "borders.geojson")
        clouds = download(CLOUDS_URL, work / "clouds.tif")

        write_json(country_centers(countries), CORE_RESOURCES / "country_centers.json")
        write_json(time_zone_positions(), CORE_RESOURCES / "time_zone_positions.json")
        write_json(country_borders(borders), GLOBE_RESOURCES / "country_borders.json")
        cloud_image(clouds, GLOBE_RESOURCES / "clouds_4k.jpg")


if __name__ == "__main__":
    main()
