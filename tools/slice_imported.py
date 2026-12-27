"""Extract reviewed regions from the five supplied sheets without altering originals."""
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets/imported"
DEST = ROOT / "assets/sliced"
# Coordinates refer to the supplied 2688x1512 and 2048x2048 sheets.
REGIONS = {
    "combat_magic_circle_and_damage_numbers": {
        **{f"circle_{i}": (i * 672, 70, (i + 1) * 672, 580) for i in range(4)},
        **{f"impact_{i}": (i * 448, 645, (i + 1) * 448, 1110) for i in range(6)},
        "damage_digits": (55, 1200, 1200, 1450),
        "critical": (1490, 1200, 1880, 1450),
    },
    "megumin_expression_portraits": {
        "confident": (0, 0, 1024, 1024), "charged": (1024, 0, 2048, 1024),
        "tired": (0, 1024, 1024, 2048), "sad": (1024, 1024, 2048, 2048),
    },
    "magic_portal_and_world_props": {
        **{f"portal_{i}": (i * 448, 0, (i + 1) * 448, 515) for i in range(6)},
        **{f"obelisk_{i}": (450 + i * 450, 530, 900 + i * 450, 1035) for i in range(4)},
        "sign_right": (390, 1080, 710, 1490), "sign_left": (780, 1080, 1100, 1490),
        "sign_cross": (1170, 1060, 1510, 1490), "stone": (1570, 1090, 1860, 1500),
        "notice_board": (1870, 1060, 2350, 1500),
    },
    "inventory_chests_items_cat_and_results": {
        "hp_potion": (50, 45, 240, 330), "mana_potion": (480, 45, 675, 330),
        "coin": (900, 50, 1080, 340), "crystal": (1520, 40, 1780, 345),
        **{f"chest_{i}": (i * 445, 365, (i + 1) * 445, 790) for i in range(4)},
        **{f"cat_{i}": (i * 380, 825, (i + 1) * 380, 1170) for i in range(7)},
        "inventory_panel": (40, 1160, 930, 1490),
    },
    "fantasy_rpg_ui_hud_and_skill_icons": {
        "panel": (40, 45, 1350, 760), "square_frame": (1400, 80, 2090, 750),
        "round_frame": (2130, 140, 2600, 650),
        "hp_frame": (45, 785, 1000, 1030), "mp_frame": (1000, 785, 1980, 1030),
        **{f"skill_icon_{i}": (i * 335, 1210, (i + 1) * 335, 1500) for i in range(8)},
    },
}

def main():
    DEST.mkdir(parents=True, exist_ok=True)
    manifest = []
    for sheet, regions in REGIONS.items():
        original = Image.open(SOURCE / (sheet + ".png")).convert("RGBA")
        for name, box in regions.items():
            cropped = original.crop(box)
            alpha_box = cropped.getchannel("A").getbbox()
            if alpha_box is None:
                raise ValueError(f"Empty region {sheet}/{name}")
            cropped = cropped.crop(alpha_box)
            target = DEST / sheet / (name + ".png")
            target.parent.mkdir(exist_ok=True)
            cropped.save(target)
            manifest.append({"source": sheet + ".png", "name": name,
                             "region": box, "path": str(target.relative_to(ROOT)),
                             "size": cropped.size, "pivot": [0.5, 0.5]})
    (DEST / "regions.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")
    print(f"Extracted {len(manifest)} assets")

if __name__ == "__main__":
    main()
