#!/bin/sh
# Erzeugt die Erdtextur für GlobeRenderer aus NASA Blue Marble Next Generation.
#
# Quelle: https://science.nasa.gov/earth/earth-observatory/blue-marble-next-generation/base-map/
# Credit: NASA Earth Observatory
#
# Lädt die Monatskarte in 21600 × 10800 und verkleinert sie auf 8192 × 4096.
# Aufruf aus dem Projektordner:  sh Scripts/prepare-earth-texture.sh

set -eu

# Juli: wenig Schnee auf der Nordhalbkugel.
MONTH_NAME="july"
MONTH_NUMBER="07"

SOURCE_URL="https://assets.science.nasa.gov/content/dam/science/esd/eo/images/bmng/bmng-base/${MONTH_NAME}/world.2004${MONTH_NUMBER}.3x21600x10800.jpg"
TARGET="Packages/OrbittrackerKit/Sources/GlobeRenderer/Resources/earth_day_8k.jpg"

WORK_DIR=$(mktemp -d)
trap 'rm -rf "$WORK_DIR"' EXIT

echo "Lade $SOURCE_URL"
curl -fL --progress-bar -o "$WORK_DIR/source.jpg" "$SOURCE_URL"

mkdir -p "$(dirname "$TARGET")"
# sips erwartet zuerst die Höhe, dann die Breite.
sips -z 4096 8192 -s format jpeg -s formatOptions 90 "$WORK_DIR/source.jpg" --out "$TARGET" >/dev/null

echo "Fertig: $TARGET"
sips -g pixelWidth -g pixelHeight "$TARGET"
