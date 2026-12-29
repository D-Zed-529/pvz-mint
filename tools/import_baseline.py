"""Copy baseline data and textures from the read-only Pygame project."""
import argparse
import ast
import json
from pathlib import Path
import struct
import sys

TARGET = Path(__file__).resolve().parents[1]
# Keep the original pixels, alpha and color interpretation in the Godot copy.
PNG_IMAGE_CHUNKS = {b"IHDR", b"PLTE", b"IDAT", b"IEND", b"tRNS", b"sRGB",
                    b"iCCP", b"cHRM", b"gAMA", b"sBIT", b"pHYs", b"bKGD"}


def png_without_editor_metadata(blob):
    output = [blob[:8]]
    offset = 8
    while offset < len(blob):
        length, chunk = struct.unpack_from(">I4s", blob, offset)
        end = offset + length + 12
        if chunk in PNG_IMAGE_CHUNKS:
            output.append(blob[offset:end])
        offset = end
    return b"".join(output)


def import_baseline(source):
    sys.dont_write_bytecode = True
    sys.path.insert(0, str(source))
    import settings
    import roguelike_data as roguelike

    # Read the static catalog rather than launching or importing the game.
    tree = ast.parse((source / "main.py").read_text(encoding="utf-8"))
    catalog = next(n.value for n in ast.walk(tree)
                   if isinstance(n, ast.Assign) and isinstance(n.targets[0], ast.Attribute)
                   and n.targets[0].attr == "plant_catalog")
    plants = {}
    for key, value in zip(catalog.keys, catalog.values):
        plant = key.value
        plants[plant] = {
            k.value: getattr(settings, v.attr) if isinstance(v, ast.Attribute) else v.value
            for k, v in zip(value.keys, value.values)
        }
        plants[plant]["health"] = getattr(settings, f"{plant.upper()}_MAX_HEALTH")
    tuning = {name: value for name, value in vars(settings).items() if name.isupper()}
    art_tree = ast.parse((source / "art_assets.py").read_text(encoding="utf-8"))
    recipes = next(ast.literal_eval(n.value) for n in art_tree.body if isinstance(n, ast.Assign)
                   and isinstance(n.targets[0], ast.Name) and n.targets[0].id == "BUFF_ICON_RECIPES")
    # Static enemy profiles use the same settings and weighted pool as Game.get_spawn_pool.
    base = settings.ZOMBIE_MAX_HEALTH
    enemies = {
        "normal": {"health": base, "coin": 1, "pool": (1, 10, 8)},
        "conehead": {"health": settings.CONEHEAD_ZOMBIE_MAX_HEALTH, "coin": 3, "pool": (3, 20, 3)},
        "imp": {"health": settings.IMP_MAX_HEALTH, "coin": 2,
                "speed": settings.IMP_SPEED_MULTIPLIER, "body": (34, 54), "pool": (5, 30, 2)},
        "pole_vault": {"health": base, "coin": 3, "speed": settings.POLE_VAULT_SPEED_MULTIPLIER,
                       "pool": (7, 30, 2)},
        "buckethead": {"health": settings.BUCKETHEAD_ZOMBIE_MAX_HEALTH, "coin": 10, "pool": (8, 30, 1)},
        "exploder": {"health": base * settings.EXPLODER_HEALTH_MULTIPLIER,
                     "speed": settings.EXPLODER_SPEED_MULTIPLIER, "coin": 3, "pool": (9, 30, 2)},
        "football": {"health": settings.BUCKETHEAD_ZOMBIE_MAX_HEALTH, "coin": 20,
                     "speed": settings.FOOTBALL_SPEED_MULTIPLIER, "pool": (12, 30, 1)},
        "newspaper": {"health": base, "coin": settings.NEWSPAPER_COIN_REWARD,
                      "pool": (settings.NEWSPAPER_FIRST_LEVEL, 30, 1)},
    }
    data = {
        "buff_icon_recipes": recipes,
        "enemies": enemies,
        "baseline": "1.3.0",
        "tuning": tuning,
        "plants": plants,
        "passives": roguelike.PASSIVES,
        "items": roguelike.ACTIVE_ITEMS,
        "passive_plants": roguelike.PASSIVE_PLANTS,
        "rarities": roguelike.RARITIES,
        "rarity_names": roguelike.RARITY_NAMES,
        "rarity_colors": roguelike.RARITY_COLORS,
        "rarity_weights": roguelike.RARITY_WEIGHTS,
        "passive_prices": roguelike.PASSIVE_PRICE_RANGES,
        "item_prices": roguelike.ITEM_PRICE_RANGES,
    }
    data_path = TARGET / "data" / "baseline.json"
    data_path.parent.mkdir(exist_ok=True)
    data_path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    textures = sorted((source / "assets").rglob("*.png"))
    for texture in textures:
        destination = TARGET / texture.relative_to(source)
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_bytes(png_without_editor_metadata(texture.read_bytes()))
    print(f"{len(plants)} plants, {len(roguelike.PASSIVES)} passives, "
          f"{len(roguelike.ACTIVE_ITEMS)} items, {len(textures)} textures")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("pygame_root", type=Path)
    import_baseline(parser.parse_args().pygame_root.resolve())


