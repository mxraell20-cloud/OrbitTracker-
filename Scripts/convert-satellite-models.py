"""Wandelt die 3D-Modelle der NASA (GLB) in USDZ um, das Format, das Apples 3D-Bibliotheken lesen können.

Läuft in Blender, nicht mit normalem Python:

    /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup \
        --python Scripts/convert-satellite-models.py -- <Ordner mit GLB-Dateien> <Zielordner>

Die GLB-Dateien kommen aus https://github.com/nasa/NASA-3D-Resources (Ordner "3D Models"):

    iss.glb        International Space Station (ISS) (B)
    goes.glb       Geostationary Operational Environmental Satellites
    suomi_npp.glb  Suomi National Polar-orbiting Partnership (Suomi NPP)
    cygnss.glb     Cyclone Global Navigation Satellite System (CYGNSS)
    hubble.glb     Hubble Space Telescope (A)
    swift.glb      Swift
    fermi.glb      Fermi Gamma-ray Large Area Space Telescope
    tess.glb       Transiting Exoplanet Survey Satellite (TESS) (A)
    kit_body.glb, kit_wings.glb, kit_radio.glb   Satellite Kit (body 2, wings 2, radio 2)

Die drei Teile des Satellite Kit werden zu einem Ersatzmodell zusammengesetzt (generic.usdz). Das zeigt die App
für alle Satelliten, für die es kein eigenes Modell gibt.

Was das Skript macht:
1. Jede GLB-Datei in eine leere Blender-Szene laden.
2. Reste aus der Modellierung entfernen, die nicht zum Satelliten gehören (LEFTOVER_PARTS).
   Zu feine Modelle vereinfachen: höchstens MAX_FACES Flächen, sonst ruckelt die Ansicht auf älteren iPhones
   und die App wird unnötig groß. Fermi hat z. B. 170.000 Flächen.
   Danach doppelte und lose Eckpunkte entfernen. GLB speichert viele Punkte mehrfach, und das Vereinfachen lässt
   Punkte ohne Fläche zurück. Ohne diesen Schritt war Fermi trotz weniger Flächen 5 MB groß.
3. Als USD mit Texturen speichern. UV-Koordinaten nur, wenn es Texturen gibt (die meisten Modelle haben nur Farben).
4. Mit Apples `usdzip --arkitAsset` zu einer einzigen USDZ-Datei packen, die SceneKit direkt laden kann.
"""

import pathlib
import subprocess
import sys
import tempfile

import bpy

# Einzelne Modelle: Dateiname ohne Endung, gleich für GLB und USDZ.
SINGLE_MODELS = ["iss", "goes", "suomi_npp", "cygnss", "hubble", "swift", "fermi", "tess"]
# Teile, aus denen das Ersatzmodell zusammengesetzt wird.
GENERIC_PARTS = ["kit_body", "kit_wings", "kit_radio"]
# Teile, die nicht zum Satelliten gehören und weggelassen werden: Modell → Anfänge der Teilnamen.
# Im ISS-Modell schweben sieben kleine Ringe 15 m über der Station, Reste aus der Modellierung. Sie würden
# den Rahmen um das Modell vergrößern, dann säße die Station in der App klein und schief im Bild.
LEFTOVER_PARTS = {"iss": ["bendedtru", "pCylinder"]}
# Höchstens so viele Flächen pro Modell. Genug für eine Detailansicht auf dem Handy.
MAX_FACES = 20_000


def clear_scene():
    """Löscht alles aus der Szene, auch die Würfel, Kamera und Lampe, die Blender von selbst anlegt."""
    bpy.ops.wm.read_factory_settings(use_empty=True)


def remove_leftovers(name: str):
    """Löscht Teile, die laut LEFTOVER_PARTS nicht zum Modell gehören."""
    prefixes = LEFTOVER_PARTS.get(name, [])
    for obj in list(bpy.data.objects):
        if any(obj.name.startswith(prefix) for prefix in prefixes):
            bpy.data.objects.remove(obj, do_unlink=True)


def simplify():
    """Vereinfacht alle Formen gleichmäßig, bis das ganze Modell höchstens MAX_FACES Flächen hat.

    Der "Decimate"-Modifier von Blender fasst benachbarte Flächen zusammen, die Form bleibt dabei erkennbar.
    """
    meshes = [obj for obj in bpy.data.objects if obj.type == "MESH"]
    faces = sum(len(obj.data.polygons) for obj in meshes)
    if faces <= MAX_FACES:
        return
    ratio = MAX_FACES / faces
    for obj in meshes:
        modifier = obj.modifiers.new(name="Simplify", type="DECIMATE")
        modifier.ratio = ratio
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    print(f"vereinfacht: {faces} -> {sum(len(obj.data.polygons) for obj in meshes)} Flächen")


def clean_up():
    """Entfernt doppelte Eckpunkte und Punkte, die zu keiner Fläche gehören."""
    for obj in [obj for obj in bpy.data.objects if obj.type == "MESH"]:
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.remove_doubles(threshold=0.00001)
        bpy.ops.mesh.delete_loose()
        bpy.ops.object.mode_set(mode="OBJECT")


def export_usdz(target: pathlib.Path):
    """Speichert die Szene als USD und packt sie zu einer USDZ-Datei."""
    with tempfile.TemporaryDirectory() as folder:
        usd = pathlib.Path(folder) / (target.stem + ".usdc")
        bpy.ops.wm.usd_export(
            filepath=str(usd),
            export_textures=True,
            relative_paths=True,
            generate_preview_surface=True,
            export_materials=True,
            export_uvmaps=len(bpy.data.images) > 0,
        )
        target.unlink(missing_ok=True)
        subprocess.run(["usdzip", "--arkitAsset", str(usd), str(target)], check=True)


def main():
    # Alles nach "--" sind die Argumente für dieses Skript, davor stehen die von Blender.
    arguments = sys.argv[sys.argv.index("--") + 1:]
    source, target = pathlib.Path(arguments[0]), pathlib.Path(arguments[1])
    target.mkdir(parents=True, exist_ok=True)

    for name in SINGLE_MODELS:
        clear_scene()
        bpy.ops.import_scene.gltf(filepath=str(source / f"{name}.glb"))
        remove_leftovers(name)
        simplify()
        clean_up()
        export_usdz(target / f"{name}.usdz")

    clear_scene()
    for part in GENERIC_PARTS:
        bpy.ops.import_scene.gltf(filepath=str(source / f"{part}.glb"))
    clean_up()
    export_usdz(target / "generic.usdz")


main()
