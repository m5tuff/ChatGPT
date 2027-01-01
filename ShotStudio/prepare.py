"""Assemble an independent Godot project from the current game checkout."""
from pathlib import Path
import shutil
import sys
import subprocess

here = Path(__file__).resolve().parent
game = here.parent / "GodotRacers"
out = Path(sys.argv[1]).resolve()
out.mkdir(parents=True, exist_ok=True)
for path in ["tracks/beach.glb", "tracks/beach.gd", "tracks/regatta.svg", "tracks/octopus.gd",
             "tracks/sunberry_palm.obj", "canopy.gdshader", "island_boughs.png",
             "tracks/cove.gd", "tracks/bubble.gdshader", "tracks/staghorn.gd", "tracks/reef.gdshader", "tracks/surf.png", "landmarks_bay_flags.png",
             "tracks/lagoon.gdshader", "road/beach.json", "road/grid_marks.svg", "road/grid_glow.gdshader", "ripples.png",
             "summer.jpg", "seascape.gdshader", "kart.gd", "item_art.gd", "track.gd", "karts",
             "type", "export_presets.cfg"]:
    if (game/path).is_dir():
        shutil.copytree(game/path, out/path, dirs_exist_ok=True)
    else:
        (out/path).parent.mkdir(exist_ok=True)
        for source in (game/path).parent.glob((game/path).name+"*"):
            shutil.copy(source, (out/path).parent)

# Keep the lighting and starting paint in sync without including race systems.
main = (game/"main.gd").read_text()
def block(start, end):
    return main[main.index(start):main.index(end,main.index(start))]
env = block("\tvar world := WorldEnvironment.new()", "\tif report.is_valid():")
grid = block("func grid_slot(", "func start(")
(out/"set.gd").write_text("""extends Node3D
var track = preload("res://tracks/beach.gd").new()
var sun := DirectionalLight3D.new()
var atmosphere: Environment
var race_lod := 1.0
var cars := []
const beach = true
""" + "".join(l+"\n" for l in main.splitlines() if l.startswith("const GRID_"))+
"func light():\n"+env+"\tsun.directional_shadow_max_distance = 360.0\n\tget_viewport().mesh_lod_threshold = race_lod * 0.55\n\n"+block("func forward(", "func place(")+grid)
subprocess.run([sys.argv[2],"--headless","--script",str(here/"defaults.gd"),"--",str(out/"defaults.json")],cwd=game,check=True)
for p in (here/"app").iterdir():
    if p.is_file(): shutil.copy(p,out/p.name)
preset = out/"export_presets.cfg"
preset.write_text(preset.read_text().replace('road/*.json','defaults.json,road/*.json'))
