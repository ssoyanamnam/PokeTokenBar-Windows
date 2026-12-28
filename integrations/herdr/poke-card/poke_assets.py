"""Art for the poke-card Herdr mod: PokeTokenBar's cached sprites and the meadow, enlarged to whole
screen pixels for this display and zoom so the dots stay sharp. No network.

usage: poke_assets.py <herdr-app home> <sprite dir> <json [sprite, [{"src","kind"}], "day"|"afternoon"|"dusk"|"night"]>
prints JSON: {"scene": {...}, "sprite": {...}|null, "next": {...}|null, "error": str|null}; sizes in layout px
"""
import ctypes, io, json, math, os, sys

import numpy as np
from PIL import Image, ImageSequence

home, sprites, (sprite, evo, look) = sys.argv[1], sys.argv[2], json.loads(sys.argv[3])
out_dir = os.path.join(home, "data", "poke-card")
result = {"scene": None, "sprite": None, "next": None, "error": None}


def upscale_exact(data, out, scale):
    """Nearest-neighbour upscale keeping every pixel's exact color (no quantizing) and every frame."""
    im = Image.open(io.BytesIO(data))
    if getattr(im, "n_frames", 1) <= 1:
        rgba = im.convert("RGBA")
        rgba.resize((rgba.width * scale, rgba.height * scale), Image.NEAREST).save(out)
        return
    frames, durations = [], []
    for f in ImageSequence.Iterator(im):  # Pillow hands back each frame fully composited
        frames.append(np.asarray(f.convert("RGBA").resize((im.width * scale, im.height * scale), Image.NEAREST)))
        durations.append(f.info.get("duration", im.info.get("duration", 100)))
    stack = np.stack(frames)
    opaque = stack[..., 3] >= 128
    colors = sorted({tuple(c) for c in stack[..., :3][opaque].reshape(-1, 3).tolist()})
    if len(colors) > 255:
        raise ValueError(f"{len(colors)} colors: too many for an exact GIF palette")
    index = {c: i + 1 for i, c in enumerate(colors)}  # 0 = transparent
    palette = [0, 0, 0] + [v for c in colors for v in c]
    palette += [0] * (768 - len(palette))
    out_frames = []
    for fr, op in zip(stack, opaque):
        idx = np.zeros(fr.shape[:2], dtype=np.uint8)
        rgb = fr[..., :3]
        for c, i in index.items():
            idx[op & np.all(rgb == c, axis=-1)] = i
        p = Image.fromarray(idx, mode="P")
        p.putpalette(palette)
        out_frames.append(p)
    out_frames[0].save(out, save_all=True, append_images=out_frames[1:], duration=durations,
                       loop=im.info.get("loop", 0), disposal=2, transparency=0, optimize=False)


def factor():
    """Screen pixels per layout px: display scaling times Herdr's zoom."""
    user32 = ctypes.windll.user32
    try:
        ctypes.windll.shcore.SetProcessDpiAwareness(2)
        dpi = user32.GetDpiForSystem()
    except (AttributeError, OSError):
        dpi = 96
    try:
        zoom = float(json.load(open(os.path.join(home, "settings.json"), encoding="utf-8")).get("zoom", 1))
    except (OSError, ValueError):
        zoom = 1
    return dpi / 96 * zoom


def read(name):
    return open(os.path.join(sprites, os.path.basename(name)), "rb").read()


try:
    os.makedirs(out_dir, exist_ok=True)
    f, keep = factor(), set()
    # The meadow must span the sidebar (up to 480 px at its widest, 360 as shipped).
    n = max(1, math.ceil(360 * f / 220 - 0.01))
    im = Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "scene.png" if look == "day" else f"scene-{look}.png")).convert("RGB")
    name = f"scene-{n}-{look}.png"; keep.add(name)
    im.resize((im.width * n, im.height * n), Image.NEAREST).save(os.path.join(out_dir, name))
    # padX/padY: where the companion stands, in the scene's own dots (52 from the left, 15 up).
    result["scene"] = {"file": name, "w": im.width * n / f, "h": im.height * n / f, "padX": 52 * n / f, "padY": 15 * n / f}
    if sprite:
        data = read(sprite); im = Image.open(io.BytesIO(data)); egg = sprite == "egg.png"
        k = n
        # Room above the feet in the 200 px meadow (STRIP in main.js); empty rows on top do not count.
        tall = im.height - min((b[1] for b in (x.convert("RGBA").getchannel("A").getbbox() for x in ImageSequence.Iterator(im)) if b), default=0)
        while k > 1 and not egg and tall * k / f > 204 - 15 * n / f:  # up to 4 px of the tip may be cut
            k -= 1
        name = f"sprite-{k}-{os.path.basename(sprite)}"; keep.add(name)
        if not os.path.exists(os.path.join(out_dir, name)):
            upscale_exact(data, os.path.join(out_dir, name), k)
        # The egg image has 32 empty rows under the egg.
        result["sprite"] = {"file": name, "w": im.width * k / f, "h": im.height * k / f, "air": 32 * k / f if egg else 0}
    future = [e for e in evo if e["kind"] == "future"]
    if future:
        src = os.path.basename(future[0]["src"])
        try:
            im = Image.open(io.BytesIO(read(src))).convert("RGBA")
            im = im.crop(im.getbbox() or (0, 0) + im.size)
            flat = Image.new("RGBA", im.size, (124, 142, 134, 255)); flat.putalpha(im.getchannel("A"))
            k = max(1, round(f)); w, h = im.width * k / f, im.height * k / f
            name = f"evo-{k}-{src}.png"; keep.add(name)
            flat.resize((im.width * k, im.height * k), Image.NEAREST).save(os.path.join(out_dir, name))
            r = min(1, 42 / h, 64 / w)
            result["next"] = {"file": name, "w": w * r, "h": h * r, "more": len(future) - 1}
        except OSError as x:
            result["error"] = f"next form {src}: {x}"
    elif evo:  # last form: the bar fills towards the Pokédex entry
        im = Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "dex.png")).convert("RGBA")
        k = max(1, round(f * 1.4)); name = f"evo-{k}-dex.png"; keep.add(name)
        im.resize((im.width * k, im.height * k), Image.NEAREST).save(os.path.join(out_dir, name))
        result["next"] = {"file": name, "w": im.width * k / f, "h": im.height * k / f, "more": 0}
    for old in os.listdir(out_dir):  # art for earlier companions or zooms
        if old.startswith(("scene-", "sprite-", "evo-")) and old not in keep:
            try:
                os.remove(os.path.join(out_dir, old))
            except OSError:
                pass
except Exception as x:
    result["error"] = str(x)
print(json.dumps(result))
