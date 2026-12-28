"""Paint the meadow's afternoon, dusk and night versions from the day picture (page/scene.png).

usage: python scripts/paint_scenes.py    (needs Pillow; rerun after changing scene.png or a palette)
Every version keeps the same dots, so they can cross-fade and the companion stands in the same place.
"""
import math, os, random, shutil
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
PAGE, HERDR = os.path.join(ROOT, "Sources/CWebView2/page"), os.path.join(ROOT, "integrations/herdr/poke-card")
DAY = Image.open(os.path.join(PAGE, "scene.png")).convert("RGB")
W, H = DAY.size
BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
rgb = lambda h: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
SKY = {rgb(c) for c in ("6fb7d6", "86c6dc", "a0d4e0", "bde1e0")}
# Day colours by part: cloud, cloud base; far ridge edge/fill, near ridge edge/fill; tree lit/dark;
# grass far to near; tuft dark/light; clearing rim/fill; flower.
KEYS = ("eef6ec c6dfe2 98c5b1 7fb3a6 74b08c 5c9b81 438a58 2f6b4c 5fa450 69b056 74bb5c 7fc664 4d9147 97d873 a6d97c b9e58c f5e9a8").split()
LOOKS = {
    "afternoon": dict(sky="78b4cc 98c5cc bcd3bf dedcae f3df9f f9e6ae",
        land="fff3d2 ecd0a4 c3c08e a7ac82 a3aa62 85955a 7d9144 4b6a3a 88a043 98ab49 a7b850 b6c458 6b8638 d0d870 d3dc79 e6eb92 fff2b0"),
    "dusk": dict(sky="4a4a86 7a5795 b4648f e27a78 f69a62 fdc26a",
        land="ffb48c c66f86 b0668a 8a5480 85506e 693f62 8a4a55 45304e 5f6146 727047 878149 9c924d 474a3c c9aa5e bda857 d6c068 ffd98a"),
    "night": dict(sky="0d1433 121c44 192858 22376b 2f4a7e 41628f",
        land="4a5f8c 33476f 3a5578 2b4266 27465c 1d364d 24504f 11283a 1b4443 1f4d49 24564e 296054 143638 3d7f68 3f7d69 549580 c9d9b0"),
}


def paint(name):
    look = LOOKS[name]
    land = {rgb(k): rgb(v) for k, v in zip(KEYS, look["land"].split(), strict=True)}
    bands = [rgb(c) for c in look["sky"].split()]
    im, sky = Image.new("RGB", (W, H)), set()
    for y in range(H):
        for x in range(W):
            c = DAY.getpixel((x, y))
            if c in SKY:
                sky.add((x, y))
                # Flat bands with a two-row dither where they meet, like the day sky.
                p = min(y / 61, 1) ** 0.85 * len(bands); i = min(int(p), len(bands) - 1)
                if i + 1 < len(bands) and p - i > .8 and (x + y) % 2:
                    i += 1
                im.putpixel((x, y), bands[i])
            else:
                im.putpixel((x, y), land[c])

    def disc(cx, cy, r, color, dither=1.0):
        for y in range(int(cy - r) - 1, int(cy + r) + 2):
            for x in range(int(cx - r) - 1, int(cx + r) + 2):
                if (x, y) in sky and math.hypot(x - cx, y - cy) <= r and (BAYER[x % 4 + 4 * (y % 4)] + .5) / 16 < dither:
                    im.putpixel((x, y), rgb(color))

    if name == "afternoon":
        # Only the glow where the sun will set: a second sun would show while this fades into dusk.
        disc(97, 56, 24, "fbeaa8", .3); disc(97, 56, 17, "fdf0b8", .55); disc(97, 56, 10, "fff6cf", .85)
    if name == "dusk":
        disc(97, 53, 19, "fdb465", .3); disc(97, 53, 14, "ffd07a", .5); disc(97, 53, 10, "ffe08c", .75)
        disc(97, 53, 7.5, "fff3c0")
    if name in ("afternoon", "dusk"):  # low sun behind the trees: shadows reach over the grass
        trees, grass = {rgb("438a58"), rgb("2f6b4c")}, {rgb("5fa450"): 0, rgb("69b056"): 1, rgb("74bb5c"): 2}
        shade = [rgb(c) for c in (("728c3b", "829741", "92a549") if name == "afternoon" else ("484a40", "565642", "676545"))]
        for x in range(W):
            tall = sum(DAY.getpixel((x, y)) in trees for y in range(58, 72))
            for d in range(round(tall * (1.0 if name == "afternoon" else 1.7))):
                sx, sy = x + round(d * (x - 92) / 60), 72 + d
                if 0 <= sx < W and DAY.getpixel((sx, sy)) in grass:
                    im.putpixel((sx, sy), shade[grass[DAY.getpixel((sx, sy))]])
    if name == "night":
        rnd = random.Random(7)
        for _ in range(95):
            x, y = rnd.randrange(W), rnd.randrange(60)
            if (x, y) in sky:
                im.putpixel((x, y), rgb(rnd.choice(("8fa5d6", "b9c8ee", "6b80b8", "fff6d8"))))
        for x, y in ((14, 8), (47, 33), (97, 50), (102, 9), (150, 12), (196, 30), (122, 54)):  # bright ones twinkle in a cross
            for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                if (x + dx, y + dy) in sky:
                    im.putpixel((x + dx, y + dy), rgb("fffbe6" if dx == dy == 0 else "7f95cb"))
        disc(82, 29, 14, "22376b", .35); disc(82, 29, 10.5, "3a5288", .6); disc(82, 29, 7.4, "f6f1d2")
        for cx, cy, r in ((79, 27, 1.6), (84, 32, 2.1), (85, 26, 1.1)):
            disc(cx, cy, r, "d9d3b4")
    return im


if __name__ == "__main__":
    for name in LOOKS:
        im = paint(name)
        n = len(im.getcolors(99999))
        im.quantize(n, dither=Image.Dither.NONE).save(os.path.join(PAGE, f"scene-{name}.png"), optimize=True)
        assert Image.open(os.path.join(PAGE, f"scene-{name}.png")).convert("RGB").tobytes() == im.tobytes(), name
        print(name, n, "colours", os.path.getsize(os.path.join(PAGE, f"scene-{name}.png")), "bytes")
    for f in ["scene.png"] + [f"scene-{n}.png" for n in LOOKS]:
        shutil.copyfile(os.path.join(PAGE, f), os.path.join(HERDR, f))
