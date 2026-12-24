"""Run from Leerpret with tree-sitter, tree-sitter-swift, Pillow and openstep-parser."""
from pathlib import Path
import json
from PIL import Image
from openstep_parser import OpenStepDecoder
from tree_sitter import Parser, Language
import tree_sitter_swift

with open("Leerpret.xcodeproj/project.pbxproj", encoding="utf-8") as file:
    project = OpenStepDecoder.ParseFromFile(file)
objects = project["objects"]
root = objects[project["rootObject"]]
target = objects[root["targets"][0]]
assert target["name"] == "Leerpret"
parser = Parser(Language(tree_sitter_swift.language()))
for obj in objects.values():
    for field in ("buildConfigurationList", "mainGroup", "productRefGroup", "fileRef", "productReference"):
        if field in obj:
            assert obj[field] in objects
    for field in ("children", "buildPhases", "buildConfigurations", "targets", "files"):
        for ref in obj.get(field, []):
            assert ref in objects
for phase in target["buildPhases"]:
    phase = objects[phase]
    paths = {objects[objects[ref]["fileRef"]]["path"] for ref in phase["files"]}
    if phase["isa"] == "PBXSourcesBuildPhase":
        assert paths == {"Leerpret.swift", "Model.swift", "Play.swift", "Studio.swift", "Books.swift"}
    if phase["isa"] == "PBXResourcesBuildPhase":
        assert paths == {"course.json", "words.json", "sentences.json", "Assets.xcassets", "Engine.js", "Luisteren", "Atelier"}
    for name in paths:
        path = Path("App") / name
        assert path.exists()
        if path.suffix == ".swift":
            assert not parser.parse(path.read_bytes()).root_node.has_error, path
icons = Path("App/Assets.xcassets/AppIcon.appiconset")
icon = json.loads((icons / "Contents.json").read_text())["images"][0]
with Image.open(icons / icon["filename"]) as logo:
    assert logo.size == (1024, 1024) and logo.mode == "RGB"
    logo.verify()
print("Xcode references, Swift syntax and icon OK (no compilation)")

for ref in objects[target["buildConfigurationList"]]["buildConfigurations"]:
    settings = objects[ref]["buildSettings"]
    assert settings["TARGETED_DEVICE_FAMILY"] == "1,2"
    assert len(settings["INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad"].split()) == 4
    assert settings["MARKETING_VERSION"] == "1.3"
assert len(list(Path("App/Atelier").glob("*.m4a"))) == 51
assert Path("App/Atelier/index.html").exists()
print("iPhone and iPad settings and studio resources OK")
