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
        **{f"damage_{i}": (x, 1210, right, 1425)
           for i, (x, right) in enumerate(zip(
               [62, 190, 288, 405, 517, 632, 746, 861, 976, 1087],
               [190, 288, 405, 517, 632, 746, 861, 976, 1087, 1202]))},
        "plus": (1221, 1230, 1350, 1400), "minus": (1350, 1250, 1470, 1400),
        "miss": (1890, 1210, 2210, 1405), "level_up": (2235, 1160, 2650, 1460),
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
        "large_hp_potion": (255, 52, 460, 342), "large_mana_potion": (680, 52, 878, 342),
        "coin": (900, 50, 1110, 340), "crystal": (1538, 40, 1780, 345),
        "coin_stack": (1110, 75, 1330, 342), "coin_pouch": (1330, 75, 1540, 342),
        "iron_key": (1780, 95, 1965, 320), "gold_key": (1960, 77, 2173, 320),
        "cabbage": (2170, 108, 2420, 319), "soup": (2420, 62, 2650, 324),
        **{f"chest_{i}": (i * 445, 365, (i + 1) * 445, 790) for i in range(4)},
        "boss_meter": (1792, 385, 2650, 617), "boss_fill": (1867, 617, 2570, 759),
        **{f"cat_{i}": (left, 818, right, 1120)
           for i, (left, right) in enumerate(zip(
               [64, 372, 670, 1005, 1335, 1680, 1985, 2352],
               [345, 651, 985, 1335, 1680, 1985, 2340, 2640]))},
        "victory": (948, 1120, 1502, 1512),
        "defeat": (1506, 1140, 2066, 1485),
        "stage_clear": (2080, 1120, 2655, 1512),
        "inventory_panel": (40, 1160, 930, 1490),
    },
    "fantasy_rpg_ui_hud_and_skill_icons": {
        "panel": (40, 45, 1350, 760), "square_frame": (1400, 80, 2090, 750),
        "round_frame": (2130, 140, 2600, 650),
        "hp_frame": (45, 785, 1000, 1030), "mp_frame": (1000, 785, 1980, 1030),
        "meter_empty": (1980, 841, 2655, 980),
        "hp_fill": (207, 1032, 904, 1160),
        "mp_fill": (1165, 1034, 1870, 1154),
        "xp_fill": (2013, 1034, 2620, 1130),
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
                             "region": (box[0]+alpha_box[0], box[1]+alpha_box[1],
                                        box[0]+alpha_box[2], box[1]+alpha_box[3]),
                             "path": str(target.relative_to(ROOT)),
                             "size": cropped.size, "pivot": [0.5, 0.5]})
    (DEST / "regions.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")
    print(f"Extracted {len(manifest)} assets")

if __name__ == "__main__":
    main()
