#!/usr/bin/env python3
"""Draws the tutorial illustrations as light and dark SVGs.

Usage: Scripts/generate-tutorial-images.py [OUTPUT_DIR]

OUTPUT_DIR defaults to the DocC catalog's Resources folder. Each image is
written as NAME.svg and NAME~dark.svg; DocC picks the dark variant
automatically. The images look like pages of a diver's sketchbook: ink and
watercolor on cream paper for a day dive, and pencil and gouache on dark paper
for a night dive lit by the diver's flashlight. The numbers match the
tutorial's code, so update both together.

Section images are 1230x960 to match DocC's 410x320 section media box, so
canvas text at 40 renders at about 13 CSS pixels. The intro image is a wide
backdrop: DocC always uses its light variant, dims it, crops it to fill, and
places the title over the left half, so the subject sits on the right.
"""
import itertools
import math
import os
import random
import sys

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "..", "Sources", "DiveKit", "DiveKit.docc", "Resources")

THEMES = {
    "light": dict(
        night=False, paper="#F6F0E3", note="#FFFCF4", ink="#22313B", pencil="#5C6B72", edge="#0B3A50", grain="#3B2F1E",
        sky=("#C9DEE4", "#EFE3CB"), sea=("#8CC5CB", "#4A97AB", "#22617F"), strokes=("#2F7F98", "#6DB3BE", "#1B5674", "#A5D3D3"),
        shaft="#F3F8EE", shaft_opacity=0.34, far="#5E9FAE", mid="#377A90", near="#1F4F66", tint=0.88,
        suit="#4E6C7E", suit_far="#38525F", gear="#2B3B45", hull="#FBF7EC", hull_shade="#8DA3AC", window="#5B8597",
        gold="#E3B04B", green="#6BA583", red="#C8553D", blue="#3F8CA3", glass="#A9D3D9",
    ),
    "dark": dict(
        night=True, paper="#141F2A", note="#1D2C39", ink="#C6D6DD", pencil="#91A6B1", edge="#02080D", grain="#DCE8EE",
        sky=("#121D2B", "#2C3D51"), sea=("#23506A", "#143850", "#0A2134"), strokes=("#1C4A63", "#2C6078", "#0B2438", "#17405A"),
        shaft="#8FB6C6", shaft_opacity=0.09, far="#1D4459", mid="#143449", near="#0B2030", tint=0.24,
        suit="#3A576A", suit_far="#263E4D", gear="#17242D", hull="#8E9FA8", hull_shade="#495F6D", window="#F3C871",
        gold="#D9A441", green="#5E9A7A", red="#B94F3C", blue="#5FA9BE", glass="#8CC0CB",
    ),
}

CORAL = ("#D0583F", "#DB9242", "#B2567E", "#7E72A6", "#C9A648")
# Handwriting faces that ship with Apple platforms, Windows, and Android.
HAND = "'Bradley Hand', 'Segoe Print', 'Ink Free', cursive"
W, H = 1230, 960
ids = itertools.count()


# MARK: Primitives

def mix(a, b, amount):
    """Blends hex color `b` into `a`."""
    pairs = ((int(a[i:i + 2], 16), int(b[i:i + 2], 16)) for i in (1, 3, 5))
    return "#" + "".join(f"{round(x + (y - x) * amount):02X}" for x, y in pairs)


def gradient(name, *stops, coords='x1="0" y1="0" x2="0" y2="1"'):
    items = "".join(
        f'<stop offset="{offset}" stop-color="{color}" stop-opacity="{opacity}"/>' for offset, color, opacity in stops)
    return f'<linearGradient id="{name}" {coords}>{items}</linearGradient>\n'


def filters(t):
    """Paint and line effects.

    `wash` gives a shape the ragged, darker rim and uneven pigment of
    watercolor. `drawn` wobbles lines the way a hand does and adds tooth.
    """
    head = 'color-interpolation-filters="sRGB" x="-6%" y="-6%" width="112%" height="112%"'
    speck = 0.20 if t["night"] else 0.16
    return f'''<filter id="wash" {head}>
<feTurbulence type="fractalNoise" baseFrequency="0.013" numOctaves="4" seed="4" result="warp"/>
<feDisplacementMap in="SourceGraphic" in2="warp" scale="30" xChannelSelector="R" yChannelSelector="G" result="paint"/>
<feGaussianBlur in="paint" stdDeviation="5" result="soft"/>
<feComposite in="paint" in2="soft" operator="arithmetic" k2="1" k3="-1" result="rim"/>
<feFlood flood-color="{t["edge"]}" flood-opacity="0.75"/><feComposite in2="rim" operator="in" result="edge"/>
<feTurbulence type="fractalNoise" baseFrequency="0.009 0.014" numOctaves="3" seed="11"/>
<feColorMatrix values="0 0 0 0 {0.75 if t["night"] else 1} 0 0 0 0 {0.9 if t["night"] else 0.99} 0 0 0 0 {0.95} 2.6 0 0 0 -1.25"/>
<feComposite in2="paint" operator="in"/><feComponentTransfer result="bloom"><feFuncA type="linear" slope="{0.16 if t["night"] else 0.42}"/></feComponentTransfer>
<feTurbulence type="fractalNoise" baseFrequency="0.42" numOctaves="2" seed="7"/>
<feColorMatrix values="0 0 0 0 {int(t["edge"][1:3], 16) / 255:.2f} 0 0 0 0 {int(t["edge"][3:5], 16) / 255:.2f} 0 0 0 0 {int(t["edge"][5:], 16) / 255:.2f} 0 3 0 0 -1.5"/>
<feComposite in2="paint" operator="in"/><feComponentTransfer result="grain"><feFuncA type="linear" slope="0.24"/></feComponentTransfer>
<feMerge><feMergeNode in="paint"/><feMergeNode in="bloom"/><feMergeNode in="grain"/><feMergeNode in="edge"/></feMerge>
</filter>
<filter id="drawn" {head}>
<feTurbulence type="fractalNoise" baseFrequency="0.028" numOctaves="3" seed="9" result="warp"/>
<feDisplacementMap in="SourceGraphic" in2="warp" scale="7" xChannelSelector="R" yChannelSelector="G" result="mark"/>
<feTurbulence type="fractalNoise" baseFrequency="0.55" numOctaves="2" seed="3"/>
<feColorMatrix values="0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 -4.2 0 0 3.05" result="tooth"/>
<feComposite in="mark" in2="tooth" operator="in" result="dry"/>
<feComponentTransfer in="mark" result="base"><feFuncA type="linear" slope="0.80"/></feComponentTransfer>
<feMerge><feMergeNode in="base"/><feMergeNode in="dry"/></feMerge>
</filter>
<filter id="paper" color-interpolation-filters="sRGB" x="0" y="0" width="100%" height="100%">
<feTurbulence type="fractalNoise" baseFrequency="0.32 0.38" numOctaves="3" seed="21"/>
<feColorMatrix values="0 0 0 0 {int(t["grain"][1:3], 16) / 255:.2f} 0 0 0 0 {int(t["grain"][3:5], 16) / 255:.2f} 0 0 0 0 {int(t["grain"][5:], 16) / 255:.2f} 0 1.6 0 0 -0.72"/>
<feComponentTransfer><feFuncA type="linear" slope="{speck}"/></feComponentTransfer>
</filter>
'''


def svg(body, t, width=W, height=H, radius=36):
    defs = filters(t)
    defs += gradient("sky", (0, t["sky"][0], 1), (1, t["sky"][1], 1))
    defs += gradient("shaft", (0, t["shaft"], t["shaft_opacity"]), (0.5, t["shaft"], t["shaft_opacity"] * 0.8), (1, t["shaft"], 0))
    defs += gradient("sea", (0, t["sea"][0], 1), (0.42, t["sea"][1], 1), (1, t["sea"][2], 1))
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" '
        f'width="{width}" height="{height}" font-family="{HAND}">\n<defs>\n{defs}</defs>\n'
        f'<clipPath id="frame"><rect width="{width}" height="{height}" rx="{radius}"/></clipPath>\n'
        f'<g clip-path="url(#frame)">\n{rect(0, 0, width, height, t["paper"])}{body}'
        f'{rect(0, 0, width, height, "#000000", 0, FILTER.format("paper"))}</g>\n</svg>\n'
    )


FILTER = 'filter="url(#{})"'


def group(body, effect):
    return f'<g filter="url(#{effect})">\n{body}</g>\n'


def text(x, y, s, fill, size=46, anchor="start", weight=700):
    return f'<text x="{x:g}" y="{y:g}" font-size="{size}" font-weight="{weight}" fill="{fill}" text-anchor="{anchor}">{s}</text>\n'


def rect(x, y, w, h, fill, rx=0, extra=""):
    return f'<rect x="{x:g}" y="{y:g}" width="{w:g}" height="{h:g}" rx="{rx:g}" fill="{fill}" {extra}/>\n'


def shape(d, fill, extra=""):
    return f'<path d="{d}" fill="{fill}" {extra}/>\n'


def line(d, stroke, width, extra=""):
    return (
        f'<path d="{d}" fill="none" stroke="{stroke}" stroke-width="{width:g}" '
        f'stroke-linecap="round" stroke-linejoin="round" {extra}/>\n'
    )


def place(body, x, y, scale=1.0, angle=0):
    return f'<g transform="translate({x:g} {y:g}) rotate({angle:g}) scale({scale:g})">\n{body}</g>\n'


def box(x, y, w, h, r=0):
    """A rectangle as a path, so it can be drawn as a part."""
    if not r:
        return f"M {x} {y} H {x + w} V {y + h} H {x} Z"
    return (f"M {x + r} {y} H {x + w - r} Q {x + w} {y} {x + w} {y + r} V {y + h - r} Q {x + w} {y + h} {x + w - r} {y + h} "
            f"H {x + r} Q {x} {y + h} {x} {y + h - r} V {y + r} Q {x} {y} {x + r} {y} Z")


def disc(x, y, r):
    return f"M {x - r} {y} A {r} {r} 0 1 1 {x + r} {y} A {r} {r} 0 1 1 {x - r} {y} Z"


def hatch(d, bounds, color, gap=9, width=2.2, opacity=0.6, seed=1, slope=0.7):
    """Pencil hatching across `bounds`, kept inside the path `d`."""
    rng = random.Random(seed)
    x0, y0, x1, y1 = bounds
    name, marks, tall = f"c{next(ids)}", "", y1 - y0
    x = x0 - tall * slope
    while x < x1:
        a, b = rng.uniform(0, 0.12), rng.uniform(0.86, 1)
        marks += f"M{x + tall * slope * (1 - a):.0f} {y0 + tall * a:.0f}L{x + tall * slope * (1 - b) + rng.uniform(-3, 3):.0f} {y0 + tall * b:.0f}"
        x += gap * rng.uniform(0.7, 1.35)
    return f'<clipPath id="{name}"><path d="{d}"/></clipPath>\n<g clip-path="url(#{name})">' + line(marks, color, width, f'stroke-opacity="{opacity}"') + "</g>\n"


def part(d, fill, t, shade=None, width=3, gap=9, seed=1):
    """A filled shape with a restated ink outline, hatched across `shade`."""
    out = shape(d, fill)
    if shade:
        out += hatch(d, shade, mix(fill, "#05121B", 0.72), gap, seed=seed)
    out += line(d, t["ink"], width)
    return out + f'<g transform="translate(1.6 -1.8) rotate(0.35)">' + line(d, t["ink"], width * 0.45, 'stroke-opacity="0.55"') + "</g>\n"


# MARK: Scenery

def sea(t, width, height, surface, sun, seed=1, margin=34):
    """A graded wash with loose brushwork, stopping short of the paper's edge."""
    rng = random.Random(seed)
    left, right, bottom = margin, width - margin, height - margin
    body = ""
    if surface > 0:
        sky = rect(left, margin, right - left, surface - margin + 8, "url(#sky)")
        for _ in range(5):
            x, y, w = rng.uniform(0, width * 0.8), rng.uniform(margin, surface * 0.7), rng.uniform(200, 460)
            sky += f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{w / 2:.0f}" ry="{rng.uniform(10, 24):.0f}" fill="{t["paper"]}" fill-opacity="{0.10 if t["night"] else 0.5}"/>\n'
        body += group(sky, "wash")
        disc_color = "#EFE9D2" if t["night"] else "#F2C968"
        if surface > 120:
            body += group(shape(disc(sun, surface * 0.42, 34), disc_color), "wash")
        if t["night"]:
            stars = "".join(f"M{rng.randrange(60, width - 60)} {rng.randrange(50, max(60, int(surface * 0.75)))}h0.1" for _ in range(width // 34))
            body += line(stars, "#E8EEF0", 4, 'stroke-opacity="0.75"')
    top = surface if surface > 0 else margin
    paint = rect(left, top, right - left, bottom - top, "url(#sea)")
    # Loose, overlapping brush strokes.
    for i in range(int(width / 45)):
        depth = rng.random()
        y, w, h = top + 40 + depth * (bottom - top - 90), rng.uniform(200, 520), rng.uniform(14, 46)
        x = rng.uniform(left + 14, right - w - 30)
        paint += shape(
            f"M {x:.0f} {y:.0f} q {w * 0.3:.0f} {-h * 0.7:.0f} {w * 0.62:.0f} {-h * 0.2:.0f} t {w * 0.38:.0f} {h * 0.3:.0f} "
            f"q {-w * 0.3:.0f} {h * 0.7:.0f} {-w * 0.6:.0f} {h * 0.45:.0f} T {x:.0f} {y:.0f} Z",
            rng.choice(t["strokes"]), f'fill-opacity="{rng.uniform(0.14, 0.34):.2f}"')
    # Light shafts, lifted out of the wash.
    for i in range(7):
        lean, reach, wide = (i - 3) * 0.2 + rng.uniform(-0.05, 0.05), (bottom - top) * rng.uniform(0.45, 0.85), rng.uniform(16, 44)
        x = sun + (i - 3) * 66
        paint += shape(f"M {x - 8:.0f} {top + 12} H {x + 12:.0f} L {x + lean * reach + wide:.0f} {top + reach:.0f} H {x + lean * reach - wide:.0f} Z",
                       "url(#shaft)", f'fill-opacity="{rng.uniform(0.5, 1):.2f}"')
    name = f"c{next(ids)}"
    body += f'<clipPath id="{name}"><rect x="0" y="{top - 14 if surface > 0 else 0}" width="{width}" height="{height}"/></clipPath>\n<g clip-path="url(#{name})">\n' + group(paint, "wash") + "</g>\n"
    return body + group(pencil_strokes(t, left + 16, top + 16, right - 16, bottom - 16, rng), "drawn")


def pencil_strokes(t, x0, y0, x1, y1, rng):
    """Colored-pencil shading over the wash, in slanted patches like a hand makes."""
    out = ""
    for _ in range(int((x1 - x0) * (y1 - y0) / 5200)):
        color, depth = rng.choice(t["strokes"]), rng.random()
        cx, cy, count, tall = rng.uniform(x0, x1), y0 + depth * (y1 - y0), rng.randint(8, 18), rng.uniform(26, 62)
        d = ""
        for i in range(count):
            ax, ay = cx + i * 8 + rng.uniform(-2, 2), cy + rng.uniform(-7, 7)
            bx, by = ax + tall * 0.75, ay - tall
            if x0 < ax and bx < x1 and by > y0 and ay < y1:
                d += f"M{ax:.0f} {ay:.0f}q{tall * 0.3:.0f} {-tall * 0.55:.0f} {tall * 0.75:.0f} {-tall:.0f}"
        if d:
            out += line(d, color, rng.uniform(2.6, 4.4), f'stroke-opacity="{rng.uniform(0.22, 0.46):.2f}"')
    return out


def ripples(t, width, y, seed=2, margin=30):
    """A broken ink waterline with a few loose ripples under it."""
    rng = random.Random(seed)
    d, x = "", margin
    while x < width - margin - 40:
        step = rng.uniform(46, 120)
        d += f"M{x:.0f} {y + rng.uniform(-2, 2):.0f}q{step / 2:.0f} {rng.uniform(-12, -4):.0f} {step:.0f} 0"
        if rng.random() < 0.45:
            d += f"m{-step * 0.8:.0f} {rng.uniform(10, 24):.0f}q{step * 0.25:.0f} -6 {step * 0.5:.0f} 0"
        x += step * rng.uniform(0.95, 1.12)
    return line(d, t["ink"], 2.6, 'stroke-opacity="0.8"')


def ridge(t, width, height, base, rise, color, seed, margin=34, inked=False):
    """A craggy reef profile as one layer of wash."""
    rng = random.Random(seed)
    steps = max(8, int(width / 74))
    span = (width - 2 * margin) / steps
    y = lambda i: height - margin - base - rise * (math.sin(i / steps * math.tau * 1.3 + seed) * 0.5 + 0.5) - rng.uniform(0, rise * 0.4)
    points = [(margin + i * span, y(i)) for i in range(steps + 1)]
    crest = f"M {points[0][0]:.0f} {points[0][1]:.0f}"
    for (x1, y1), (x2, y2) in zip(points, points[1:]):
        crest += f" Q {x1 + (x2 - x1) * 0.3:.0f} {min(y1, y2) - rng.uniform(2, 18):.0f} {x2:.0f} {y2:.0f}"
    out = group(shape(crest + f" V {height - margin} H {margin} Z", color, 'fill-opacity="0.88"'), "wash")
    if inked:
        out += group(line(crest, t["ink"], 2.4, 'stroke-opacity="0.55" stroke-dasharray="90 14 40 22"'), "drawn")
    return out


def sea_fan(color, ink, seed, depth=6, spread=0.36):
    """A branching gorgonian about 190 tall, rooted at the origin."""
    rng = random.Random(seed)
    levels = [""] * (depth + 1)

    def grow(x, y, angle, length, level):
        nx, ny = x + math.sin(angle) * length, y - math.cos(angle) * length
        cx, cy = x + math.sin(angle * 0.7) * length * 0.5 + rng.uniform(-3, 3), y - math.cos(angle * 0.7) * length * 0.5
        levels[level] += f"M{x:.0f} {y:.0f}Q{cx:.0f} {cy:.0f} {nx:.0f} {ny:.0f}"
        if level < depth:
            for turn in (-spread, spread):
                grow(nx, ny, angle + turn * rng.uniform(0.5, 1.3), length * rng.uniform(0.7, 0.9), level + 1)

    grow(0, 8, rng.uniform(-0.1, 0.1), 46, 0)
    out = "".join(line(d, color, 15 * 0.76 ** i) for i, d in enumerate(levels))
    return out + "".join(line(d, ink, 1.7, 'stroke-opacity="0.6"') for d in levels[:4])


def table_coral(color, ink, seed):
    """Tiered plates of table coral about 130 tall."""
    rng = random.Random(seed)
    out = ""
    for y, wide in ((-22, 62), (-62, 98), (-104, 80)):
        x = rng.uniform(-22, 22)
        out += shape(f"M -9 10 L {x - 7:.0f} {y + 6} H {x + 7:.0f} L 9 10 Z", mix(color, "#02080E", 0.35))
        d = f"M {x - wide:.0f} {y - 6}"
        for _ in range(8):
            d += f" q {wide / 8:.1f} {-rng.uniform(5, 15):.0f} {wide / 4:.1f} {rng.uniform(-2, 2):.0f}"
        d += f" C {x + wide * 0.7:.0f} {y + 14} {x - wide * 0.7:.0f} {y + 14} {x - wide:.0f} {y - 6} Z"
        out += shape(d, color) + hatch(d, (x - wide, y - 10, x + wide, y + 14), ink, 11, 1.6, 0.45, seed) + line(d, ink, 2, 'stroke-opacity="0.65"')
    return out


def whips(color, ink, seed):
    """Tall sea whips about 230 tall."""
    rng = random.Random(seed)
    d = ""
    for i in range(7):
        x, h, lean = (i - 3) * 13, rng.uniform(120, 230), (i - 3) * 9 + rng.uniform(-14, 14)
        d += f"M {x} 8 C {x} {-h * 0.4:.0f} {x + lean * 0.4:.0f} {-h * 0.7:.0f} {x + lean:.0f} {-h:.0f} "
    return line(d, color, 8) + place(line(d, ink, 1.6, 'stroke-opacity="0.55"'), 3, 0)


def reef(items, t, lit=None):
    """Draws (x, y, scale, kind, seed, color) items, muted by the water.

    `lit` is mask content; the items' true colors show through it.
    """
    out = group("".join(place(kind(mix(t["mid"], color, t["tint"]), t["ink"] if not t["night"] else mix(t["mid"], t["ink"], 0.35), seed), x, y, scale)
                        for x, y, scale, kind, seed, color in items), "drawn")
    if lit:
        out += f'<mask id="lit" maskUnits="userSpaceOnUse" x="0" y="0" width="2400" height="1000">\n{lit}</mask>\n<g mask="url(#lit)">\n'
        out += group("".join(place(kind(mix(color, "#FFE0B0", 0.12), "#FFF0D0" if t["night"] else t["ink"], seed), x, y, scale) for x, y, scale, kind, seed, color in items), "drawn") + "</g>\n"
    return out


def school(x, y, count, spread, t, seed, scale=1.0):
    """Distant fish, each a couple of pen strokes."""
    rng = random.Random(seed)
    d = ""
    for _ in range(count):
        a, r = rng.uniform(0, math.tau), math.sqrt(rng.random())
        fx, fy, k = x + math.cos(a) * r * spread, y + math.sin(a) * r * spread * 0.4, scale * rng.uniform(0.7, 1.2)
        d += (f"M{fx + 17 * k:.1f} {fy:.1f}Q{fx:.1f} {fy - 10 * k:.1f} {fx - 19 * k:.1f} {fy + 6 * k:.1f}"
              f"M{fx + 17 * k:.1f} {fy:.1f}Q{fx:.1f} {fy + 10 * k:.1f} {fx - 19 * k:.1f} {fy - 6 * k:.1f}")
    return line(d, t["ink"], 2.3, f'stroke-opacity="{0.5 if t["night"] else 0.75}"')


def bubbles(seed, x, y, height, t, count=16, size=9):
    """Loose pen circles rising from (x, y)."""
    rng = random.Random(seed)
    d = ""
    for i in range(count):
        rise = (i / count) ** 1.2
        r = size * rng.uniform(0.35, 1) * (0.6 + rise * 0.7)
        bx, by = x + rng.gauss(0, 1) * size * (0.7 + rise * 2), y - rise * height
        d += f"M{bx - r:.1f} {by:.1f}A{r:.1f} {r * 0.92:.1f} 0 1 1 {bx + r * 0.2:.1f} {by + r * 0.9:.1f}"
    return line(d, "#FFFFFF" if not t["night"] else t["ink"], 2.6, 'stroke-opacity="0.9"')


# MARK: Diver

def cone(length, tilt, fill="#FFE9AE", opacity=0.5, strokes=True):
    """The flashlight beam, in the diver's coordinates, as wash and pencil."""
    rng = random.Random(length)
    s = length * 0.27
    name = f"beam{next(ids)}"
    out = gradient(name, (0, fill, opacity), (0.55, fill, opacity * 0.7), (1, fill, 0), coords=f'gradientUnits="userSpaceOnUse" x1="292" y1="0" x2="{292 + length}" y2="0"')
    body = f"<defs>{out}</defs>" + shape(f"M 292 40 L {292 + length} {47 - s:.0f} Q {292 + length * 1.1:.0f} 47 {292 + length} {47 + s:.0f} L 292 54 Z", f"url(#{name})")
    if strokes:
        for _ in range(26):
            a, near, far = rng.uniform(-0.25, 0.25), rng.uniform(0.04, 0.5) * length, rng.uniform(0.55, 0.98) * length
            body += line(f"M {292 + near:.0f} {47 + near * a:.0f} L {292 + far:.0f} {47 + far * a:.0f}", fill, rng.uniform(1.4, 3), f'stroke-opacity="{rng.uniform(0.15, 0.42):.2f}"')
    return f'<g transform="rotate({tilt} 292 47)">\n{body}</g>\n'


def diver(t, flashlight=0, tilt=0):
    """A diver about 700 long, swimming right. `flashlight` is the beam length, or 0 for no flashlight."""
    suit, far, gear, ink = t["suit"], t["suit_far"], t["gear"], t["ink"]
    # Far leg and arm.
    out = part("M -244 30 C -266 30 -278 36 -290 41 C -334 44 -380 42 -424 58 C -430 70 -424 84 -412 88 C -368 86 -328 76 -286 63 C -272 63 -256 62 -246 56 Z", mix(gear, "#000000", 0.2), t, (-430, 60, -244, 90))
    out += part("M -60 -8 C -104 0 -140 12 -168 24 C -198 32 -226 34 -252 34 L -252 55 C -222 62 -190 58 -158 50 C -120 42 -84 30 -58 20 Z", far, t, (-252, 0, -58, 62), gap=7)
    out += part("M 92 4 C 112 34 140 48 168 50 C 188 50 206 46 226 40 L 224 26 C 200 30 178 30 164 26 C 146 18 132 2 122 -14 Z", far, t)
    # Cylinder: yellow with a green band, as nitrox cylinders are marked.
    out += part(box(94, -74, 16, 13), t["hull_shade"], t) + part(box(108, -84, 11, 28, 3), gear, t)
    tank = box(-84, -88, 180, 46, 20)
    out += shape(tank, t["gold"]) + shape("M 28 -88 H 62 V -42 H 28 Z", t["green"])
    out += hatch(tank, (-84, -64, 96, -42), "#4A3208", 8, 2, 0.6, 3) + line("M -62 -78 C -20 -81 20 -80 60 -79", "#FFF6DC", 4, 'stroke-opacity="0.8"')
    out += line(tank, ink, 3) + line("M 28 -87 C 25 -72 25 -58 28 -43 M 62 -87 C 59 -72 59 -58 62 -43", ink, 2.2)
    # Near leg and fin.
    out += part("M -248 -56 C -270 -58 -282 -52 -294 -47 C -338 -54 -386 -70 -434 -66 C -442 -53 -440 -36 -428 -28 C -384 -21 -336 -21 -290 -23 C -276 -21 -262 -23 -254 -30 Z", gear, t)
    out += line("M -300 -40 C -344 -44 -388 -54 -426 -56 M -300 -34 C -344 -36 -386 -42 -424 -46 M -300 -29 C -344 -29 -386 -31 -424 -35", mix(gear, "#FFFFFF", 0.5), 2)
    leg = "M -56 -27 C -100 -32 -140 -28 -166 -25 C -200 -27 -228 -40 -254 -51 L -262 -30 C -236 -14 -204 2 -168 7 C -130 14 -90 19 -58 17 Z"
    out += part(leg, suit, t, (-262, -14, -58, 20), gap=8, seed=5) + line("M -172 -20 C -162 -12 -162 -4 -172 3 M -180 -18 C -172 -12 -172 -6 -180 0", ink, 2)
    # Torso, buoyancy compensator, and harness.
    out += part("M 122 -32 C 84 -46 10 -40 -72 -28 C -90 -12 -90 10 -74 18 C -20 31 60 37 106 25 C 128 14 134 -16 122 -32 Z", suit, t, (-90, 2, 130, 36), gap=8, seed=6)
    out += part("M 92 -44 C 40 -52 -20 -48 -62 -40 C -74 -30 -70 -18 -56 -16 C -14 -14 44 -14 84 -8 C 102 -12 106 -34 92 -44 Z", gear, t)
    out += line("M 84 -40 C 104 -22 104 4 90 28 M -34 -40 C -26 -16 -28 6 -36 26", gear, 9) + line("M 90 -36 C 109 -20 109 4 95 26 M -29 -38 C -21 -16 -23 6 -31 26", ink, 1.8)
    out += line("M 24 -52 V -38 M 32 -52 V -38 M -48 -50 V -36 M -40 -50 V -36", ink, 2.4)
    # Head, mask, regulator, and hose.
    out += part("M 106 -36 C 120 -52 142 -58 162 -53 C 184 -48 196 -30 190 -10 C 184 6 166 10 146 5 C 130 12 116 14 104 10 Z", suit, t, (106, -20, 180, 12), gap=8, seed=8)
    out += line("M 130 -34 L 172 -38", gear, 7)
    out += part("M 170 -48 C 184 -50 196 -44 198 -36 L 200 -20 C 196 -14 184 -13 174 -16 C 169 -26 168 -38 170 -48 Z", gear, t)
    out += shape("M 178 -43 C 186 -44 192 -40 193 -35 L 194 -23 C 190 -20 184 -20 179 -22 C 176 -29 176 -37 178 -43 Z", t["glass"]) + line("M 182 -26 L 189 -38", "#FFFFFF", 2)
    out += line("M 112 -66 C 158 -92 212 -58 196 -8", gear, 7) + line("M 113 -69 C 160 -96 216 -60 200 -10", ink, 1.8)
    out += part("M 178 -10 C 190 -16 206 -12 208 -2 C 208 8 196 12 184 8 Z", gear, t, width=2.4)
    # Near arm.
    arm = "M 80 -12 C 86 18 104 50 134 64 C 162 72 192 64 220 56 L 216 37 C 192 42 166 43 150 40 C 138 26 126 2 116 -18 Z"
    out += part(arm, suit, t, (84, 30, 220, 72), gap=7, seed=9) + line("M 112 34 C 120 32 128 28 132 22 M 116 42 C 126 40 134 36 138 30", ink, 2)
    out += place(part(box(-10, -11, 20, 22, 4), gear, t, width=2.2) + shape(box(-6, -6, 12, 11, 1), t["glass"]), 190, 48, angle=-10)
    if flashlight:
        out += f'<g transform="rotate({tilt * 0.6:g} 232 47)">\n' + part(box(222, 39, 52, 16, 3), gear, t, width=2.4) + part("M 270 38 L 288 33 V 61 L 270 56 Z", gear, t, width=2.4) + "</g>\n"
    return out + part("M 214 38 C 226 32 242 34 246 42 C 250 54 240 62 228 60 C 220 60 214 58 214 54 Z", gear, t, width=2.4)


def swim(t, x, y, scale, angle, flashlight=0, tilt=0):
    """Places the diver with the beam behind, and a lit lamp in front."""
    out = ""
    if flashlight:
        out += place(group(cone(flashlight, tilt), "drawn"), x, y, scale, angle)
    out += place(group(diver(t, flashlight, tilt), "drawn"), x, y, scale, angle)
    if flashlight:
        lamp = shape(disc(293, 47, 11), "#FFF6D6") + line("M 293 24 V 12 M 312 30 L 322 20 M 274 30 L 266 22", "#FFE9AE", 3)
        out += place(f'<g transform="rotate({tilt} 292 47)">{lamp}</g>', x, y, scale, angle)
    return out


def beam_mask(x, y, scale, angle, flashlight, tilt):
    return place(cone(flashlight, tilt, "#FFFFFF", 1.0, False) * 2, x, y, scale, angle)


# MARK: Boat

def boat(t):
    """A dive boat about 460 long, with its waterline at the origin."""
    ink = t["ink"]
    out = line("M -206 -62 V -92 H -96 M -170 -62 V -92 M -134 -62 V -92 M 116 -70 L 120 -98 L 222 -100 M 152 -72 L 154 -99 M 188 -74 L 189 -99 M 6 -164 V -226 M -6 -196 H 18", ink, 2.8)
    flag = "M 8 -224 C 22 -230 38 -218 54 -224 V -194 C 38 -188 22 -200 8 -194 Z"
    out += shape(flag, t["red"]) + line("M 10 -221 L 52 -197", "#FBF7EC", 9) + line(flag, ink, 2.6)
    for x in (-196, -178, -160, -142):
        out += part(box(x, -90, 13, 30, 5), t["gold"], t, width=2.2)
    out += part("M -92 -60 L -84 -122 H 62 L 112 -64 Z", t["hull"], t, (-92, -84, 112, -60), gap=10)
    out += part("M -100 -122 C -60 -134 40 -134 82 -122 L 78 -114 H -98 Z", t["hull_shade"], t)
    out += line("M -76 -128 L -70 -164 M 24 -164 L 44 -128", ink, 3) + part(box(-82, -172, 118, 9, 3), t["hull"], t, width=2.4)
    for d in ("M -72 -108 H -34 V -84 H -76 Z", "M -24 -108 H 12 V -84 H -24 Z", "M 22 -108 H 56 L 78 -84 H 22 Z"):
        out += part(d, t["window"], t, width=2.4)
    hull = "M -214 -62 C -120 -56 60 -56 240 -80 C 214 -34 188 6 160 22 H -192 C -206 -4 -212 -32 -214 -62 Z"
    out += part(hull, t["hull"], t, (-214, -26, 200, 0), gap=12, seed=4)
    out += shape("M -211 -44 C -110 -38 70 -38 224 -56 L 216 -44 C 70 -27 -110 -27 -210 -33 Z", t["blue"])
    out += shape("M -206 -6 C -100 -2 80 -2 184 -5 L 160 22 H -192 Z", t["gear"])
    return out + line("M -211 -44 C -110 -38 70 -38 224 -56", ink, 1.8)


# MARK: Notes

def note(t, x, y, w, h, body, angle=0.0, ruled=()):
    """A slip of paper with handwriting. `body` uses coordinates from the slip's corner."""
    d = box(0, 0, w, h, 5)
    out = place(shape(d, "#04121C", 'fill-opacity="0.28"'), 7, 10)
    out += shape(d, t["note"]) + "".join(line(f"M 26 {r} C {w * 0.3:.0f} {r - 3} {w * 0.7:.0f} {r + 3} {w - 26} {r}", t["blue"], 2, 'stroke-opacity="0.45"') for r in ruled)
    out += line(d, t["ink"], 2.8) + place(line(d, t["ink"], 1.3, 'stroke-opacity="0.5"'), 2, -2, angle=0.25)
    return f'<g transform="translate({x} {y}) rotate({angle} {w / 2:g} {h / 2:g})">\n' + group(out, "drawn") + body + "</g>\n"


# MARK: Images

def intro(t):
    # The subject stays between x 1330 and 2200, clear of the title and of the
    # crop at common window widths. The flashlight is lit in both variants,
    # since DocC dims this image until it reads as a night dive.
    width, height, surface = 2400, 1000, 140
    body = sea(t, width, height, surface, 1840, margin=-30)
    body += place(group(boat(t), "drawn"), 1490, surface - 8, 0.54) + ripples(t, width, surface, margin=-10)
    body += ridge(t, width, height, 170, 150, t["far"], 3, -30)
    body += school(1240, 640, 40, 210, t, 4, 0.95) + school(2080, 280, 26, 130, t, 6, 0.9)
    body += ridge(t, width, height, 70, 120, t["mid"], 8, -30, True)
    at = (1690, 430, 0.86, 14)
    body += reef((
        (110, 985, 1.3, sea_fan, 3, CORAL[2]), (330, 990, 1.0, table_coral, 1, CORAL[1]), (560, 990, 1.1, whips, 2, CORAL[4]),
        (800, 990, 1.2, sea_fan, 5, CORAL[0]), (1080, 990, 1.0, table_coral, 1, CORAL[3]), (1330, 990, 1.35, sea_fan, 8, CORAL[2]),
        (1560, 990, 1.1, whips, 4, CORAL[4]), (1770, 985, 1.2, table_coral, 1, CORAL[1]), (2090, 975, 1.65, sea_fan, 11, CORAL[0]),
        (1940, 985, 1.1, whips, 6, CORAL[4]), (2320, 975, 1.5, sea_fan, 14, CORAL[2])), t, beam_mask(*at, 540, 44))
    body += swim(t, *at, 540, 44) + bubbles(3, 1868, 430, 270, t, 20, 10)
    body += ridge(t, width, height, 12, 44, t["near"], 14, -30)
    return svg(body, t, width, height, radius=0)


def chapter(t):
    # Shown about 190 CSS pixels wide, so only large shapes.
    body = sea(t, W, H, 0, 420)
    body += ridge(t, W, H, 170, 150, t["far"], 5) + school(960, 190, 18, 150, t, 6, 1.6)
    body += ridge(t, W, H, 60, 110, t["mid"], 9, inked=True)
    at = (535, 385, 1.12, 8)
    light = 390 if t["night"] else 0
    body += reef((
        (185, 880, 1.7, sea_fan, 3, CORAL[2]), (430, 885, 1.4, table_coral, 1, CORAL[1]), (680, 885, 1.5, whips, 2, CORAL[4]),
        (975, 880, 1.9, sea_fan, 11, CORAL[0]), (830, 888, 1.2, table_coral, 2, CORAL[1])), t, beam_mask(*at, 390, 34) if light else None)
    body += swim(t, *at, light, 34) + bubbles(8, 772, 385, 300, t, 16, 15)
    body += ridge(t, W, H, 26, 40, t["near"], 14)
    return svg(body, t)


def set_up(t):
    surface = 300
    body = sea(t, W, H, surface, 890)
    body += ridge(t, W, H, 130, 110, t["far"], 5)
    body += line("M 440 300 C 437 480 443 660 440 835", t["ink"], 3)
    body += place(group(boat(t), "drawn"), 370, surface - 20, 1.08) + ripples(t, W, surface)
    body += school(590, 470, 18, 90, t, 4, 1.0) + ridge(t, W, H, 40, 80, t["mid"], 9, inked=True)
    at = (235, 545, 0.5, 34)
    light = 620 if t["night"] else 0
    body += reef((
        (140, 892, 1.0, sea_fan, 3, CORAL[2]), (270, 896, 0.9, table_coral, 1, CORAL[1]), (530, 892, 1.3, sea_fan, 11, CORAL[0]),
        (690, 896, 0.9, whips, 2, CORAL[4]), (870, 896, 1.0, table_coral, 1, CORAL[3]), (1060, 892, 1.1, sea_fan, 8, CORAL[2])), t, beam_mask(*at, 620, 12) if light else None)
    body += group(part("M 416 866 L 426 834 H 454 L 464 866 Z", t["gear"], t), "drawn")
    body += swim(t, *at, light, 12) + bubbles(5, 318, 595, 230, t, 14, 7)
    body += ridge(t, W, H, 18, 30, t["near"], 21)
    rows = (("Units", "metric"), ("Water", "salt"), ("Depth", "30 m"), ("Time", "25 min"))
    writing = "".join(text(34, 72 + i * 90, a, t["pencil"], 46) + text(416, 72 + i * 90, b, t["ink"], 50, "end") for i, (a, b) in enumerate(rows))
    body += note(t, 715, 385, 450, 380, writing, 1.2, [92 + i * 90 for i in range(4)])
    return svg(body, t)


def check_gas(t):
    # Depth 0-40 m maps to y 80-900.
    top, scale = 80, 20.5
    y = lambda d: top + d * scale
    body = sea(t, W, H, top, 480) + school(980, 215, 22, 150, t, 6, 1.1)
    # Water past the maximum operating depth.
    limit = y(33.75)
    deep = box(34, round(limit), W - 68, round(H - 34 - limit))
    body += group(shape(deep, t["red"], 'fill-opacity="0.82"'), "wash")
    body += group(hatch(deep, (34, limit, W - 34, H - 34), mix(t["red"], "#2A0606", 0.65), 17, 2.6, 0.5, 8) + line(f"M 34 {limit:g} C 400 {limit - 5:g} 800 {limit + 5:g} {W - 34} {limit:g}", t["ink"], 3.4), "drawn")
    body += ripples(t, W, top)
    ruler, pale = f"M 196 {y(0) + 8:g} C 193 {y(14):g} 199 {y(27):g} 196 {y(40):g}", "#FFFDF4"
    for d in range(2, 41, 2):
        ruler += f" M {164 if d % 10 == 0 else 180} {y(d):g} H 196"
        if d % 10 == 0:
            body += text(152, y(d) + 15, f"{d} m", pale, 46, "end")
    body += line(ruler, pale, 3.2)
    # The air dive with the same nitrogen load, as a faint diver above.
    ead = y(24.43)
    body += '<g opacity="0.42">\n' + swim(t, 425, ead - 12, 0.48, 0) + "</g>\n"
    body += line(f"M 200 {ead:g} H 615 L 648 390", pale, 3, 'stroke-dasharray="14 11"')
    body += line(f"M 200 {y(30):g} H 615 L 648 590", t["gold"], 4.5)
    body += swim(t, 425, y(30) - 12, 0.48, 0, 230 if t["night"] else 0, 10) + bubbles(4, 523, y(30) - 24, 320, t, 16, 7)
    for cy, title, detail, color, angle in (
            (385, "Equivalent air depth", "24.4 m", t["blue"], -0.7), (585, "Planned depth", "30 m, ppO₂ 1.28", mix(t["gold"], t["ink"], 0.1 if t["night"] else 0.45), 0.6),
            (limit + 78, "Max operating depth", "33.75 m, ppO₂ 1.4", mix(t["red"], "#FFFFFF", 0.35) if t["night"] else t["red"], -0.4)):
        body += note(t, 648, round(cy - 64), 530, 128, text(28, 54, title, color, 46) + text(28, 105, detail, t["ink"], 44), angle)
    return svg(body, t)


def gauge(t):
    """A submersible pressure gauge about 320 across, reading 200 bar."""
    point = lambda bar, r: (
        math.cos(math.radians(140 + bar)) * r, math.sin(math.radians(140 + bar)) * r)
    out = part(disc(0, 0, 164), t["gear"], t, (-164, 40, 164, 164), gap=10) + shape(disc(0, 0, 138), t["note"]) + line(disc(0, 0, 138), t["ink"], 2.6)
    (x1, y1), (x2, y2) = point(0, 112), point(66.7, 112)
    out += line(f"M {x1:.1f} {y1:.1f} A 112 112 0 0 1 {x2:.1f} {y2:.1f}", t["red"], 15, 'stroke-opacity="0.85"')
    for bar in range(0, 261, 10):
        major = bar % 50 == 0
        (ax, ay), (bx, by) = point(bar, 126), point(bar, 102 if major else 114)
        out += line(f"M {ax:.1f} {ay:.1f} L {bx:.1f} {by:.1f}", t["ink"], 3.6 if major else 2)
    (nx, ny), (tx, ty) = point(200, 104), point(200, -26)
    return out + line(f"M {tx:.1f} {ty:.1f} L {nx:.1f} {ny:.1f}", t["red"], 7) + shape(disc(0, 0, 12), t["ink"])


def gas_supply(t):
    # A study on bare paper, with a loose wash behind the cylinder.
    blot = "M 60 300 C 40 120 260 50 430 90 C 660 40 900 60 1090 110 C 1200 240 1130 380 1010 430 C 800 500 620 420 520 560 C 520 760 540 900 380 915 C 200 930 60 900 64 720 Z"
    body = group(shape(blot, t["sea"][0], f'fill-opacity="{0.55 if not t["night"] else 0.75}"') + shape("M 90 520 C 80 400 200 360 440 420 C 520 600 500 820 420 880 C 260 920 110 880 100 780 Z", t["sea"][1], 'fill-opacity="0.5"'), "wash")
    # Cylinder interior: 2,400 l maps to y 200-880.
    left, right, top, bottom = 130, 410, 200, 880
    y = lambda liters: bottom - liters * (bottom - top) / 2400
    outline = f"M {left} 350 C {left} 262 196 226 232 200 H 308 C 344 226 {right} 262 {right} 350 V 852 Q {right} 880 382 880 H 158 Q {left} 880 {left} 852 Z"
    hose = "M 330 136 C 520 60 540 330 700 262"
    art = line(hose, t["ink"], 20) + line(hose, t["gear"], 14) + line("M 336 130 C 516 58 540 320 700 256", mix(t["gear"], "#FFFFFF", 0.45), 2.4)
    art += part(box(240, 108, 60, 96, 4), t["hull_shade"], t, (270, 108, 300, 204), gap=8) + part(box(298, 118, 46, 34, 4), t["hull_shade"], t)
    art += part(box(186, 116, 56, 38, 8), t["gear"], t) + line("M 200 120 V 150 M 212 120 V 150 M 224 120 V 150", t["pencil"], 2.6)
    paint = rect(left, top - 10, 280, y(1066.7) - top + 10, t["gold"]) + rect(left, y(1066.7), 280, y(800) - y(1066.7), t["green"]) + rect(left, y(800), 280, bottom - y(800), t["red"])
    body += f'<clipPath id="tank"><path d="{outline}"/></clipPath>\n' + group(art, "drawn") + f'<g clip-path="url(#tank)">{group(paint, "wash")}{line(outline, t["paper"], 1)}</g>\n'
    dark = "#2B2110"
    ink = hatch(outline, (352, 200, right, bottom), dark, 11, 2.6, 0.55, 4, 0.35) + hatch(outline, (372, 200, right, bottom), dark, 9, 2.4, 0.5, 5, -0.3)
    ink += line("M 168 330 C 164 480 166 640 168 830 M 184 318 C 181 400 182 480 183 560", "#FFFBEA", 6, 'stroke-opacity="0.75"')
    ink += line(f"M {left} {y(1066.7):g} C 220 {y(1066.7) + 12:g} 320 {y(1066.7) + 12:g} {right} {y(1066.7):g} M {left} {y(800):g} C 220 {y(800) + 12:g} 320 {y(800) + 12:g} {right} {y(800):g}", dark, 3)
    ink += line(outline, t["ink"], 4.5) + place(line(outline, t["ink"], 1.8, 'stroke-opacity="0.55"'), 3, -3, angle=0.2)
    ink += part(box(122, 862, 296, 32, 8), t["gear"], t)
    body += group(ink, "drawn") + text(262, 440, "Nitrox", dark, 72, "middle") + text(262, 512, "32", dark, 72, "middle")
    body += place(group(gauge(t), "drawn") + text(0, 72, "200", t["ink"], 58, "middle") + text(0, 108, "bar", t["pencil"], 40, "middle"), 850, 250, 1.05)
    # Handwritten margin notes.
    for liters, cy, title, detail, color in ((1733, 550, "Needed", "1,333 l", t["gold"]), (933, 690, "Spare", "267 l", t["green"]), (400, 830, "Reserve", "800 l", t["red"])):
        arrow = f"M 545 {cy - 14} C 500 {cy - 30} 470 {y(liters):g} {right + 16} {y(liters):g} m 20 -12 l -20 12 l 21 11"
        body += group(line(arrow, t["ink"], 3) + line(f"M 566 {cy + 26} C 740 {cy + 18} 960 {cy + 33} 1140 {cy + 24}", color, 11, 'stroke-opacity="0.8"'), "drawn")
        body += text(570, cy + 8, title, t["ink"], 60) + text(1136, cy + 8, detail, t["ink"], 62, "end")
    return svg(body, t)


def present(t):
    body = sea(t, W, H, 0, 1000)
    body += ridge(t, W, H, 190, 150, t["far"], 5) + school(140, 330, 16, 90, t, 4, 1.1) + school(1105, 560, 14, 80, t, 9, 1.1)
    body += ridge(t, W, H, 60, 110, t["mid"], 9, inked=True)
    body += reef(((140, 890, 1.0, sea_fan, 3, CORAL[2]), (1092, 890, 1.0, sea_fan, 11, CORAL[0])), t)
    body += ridge(t, W, H, 22, 30, t["near"], 14)
    x, y, w = 235, 70, 760
    left, right, ink, muted = x + 62, x + w - 62, t["ink"], t["pencil"]
    y0, y30 = 282, 462
    x0 = left + 124
    profile = f"M {x0} {y0} C {x0 + 26} {y0 + 60} {x0 + 36} {y30} {x0 + 66} {y30} C {x0 + 150} {y30 + 5} {x0 + 250} {y30 - 5} {x0 + 330} {y30} C {x0 + 372} {y30} {x0 + 384} {y0 + 32} {x0 + 416} {y0 + 32} H {x0 + 462} L {x0 + 486} {y0}"
    case = part(box(x, y, w, 1050, 84), t["gear"], t, width=4) + shape(box(x + 24, y + 24, w - 48, 1000, 62), t["note"]) + line(box(x + 24, y + 24, w - 48, 1000, 62), ink, 2.8)
    case += shape(box(x + w // 2 - 84, y + 44, 168, 36, 18), t["gear"])
    body += place(shape(box(x, y, w, 1050, 84), "#04121C", 'fill-opacity="0.3"'), 12, 14) + group(case, "drawn")
    body += group(shape(profile + " Z", t["sea"][1], 'fill-opacity="0.75"'), "wash")
    chart = hatch(profile + " Z", (x0, y0, x0 + 490, y30), t["ink"], 20, 1.8, 0.35, 3) + line(profile, ink, 4)
    chart += line(f"M {left + 100} {y0} H {right}", muted, 2.2) + line(f"M {left + 100} {y30} H {right}", muted, 2, 'stroke-dasharray="10 10"')
    rows = (("Maximum depth", "33.75 m"), ("Breathing rate", "13.3 l/min"), ("Gas needed", "1,333 l"))
    writing = text(left, 218, "Nitrox 32", ink, 66) + text(right, 218, "30 m, 25 min", muted, 48, "end")
    writing += text(left, y0 + 15, "0 m", muted, 44) + text(left, y30 + 15, "30 m", muted, 44)
    for i, (label, value) in enumerate(rows):
        ry = 592 + i * 118
        chart += line(f"M {left} {ry + 34} C {left + 200} {ry + 30} {right - 200} {ry + 38} {right} {ry + 33}", t["blue"], 2.4, 'stroke-opacity="0.6"')
        writing += text(left, ry, label, muted, 50) + text(right, ry, value, ink, 56, "end")
    return svg(body + group(chart, "drawn") + writing, t)


def invalid_input(t):
    body = sea(t, W, H, 0, 900)
    body += ridge(t, W, H, 110, 140, t["far"], 5) + ridge(t, W, H, 20, 80, t["mid"], 9, inked=True)
    # A wrist dive computer.
    strap = "".join(part(f"M {a} 312 C {(a + b) / 2} 304 {(a + b) / 2} 304 {b} 312 V 652 C {(a + b) / 2} 660 {(a + b) / 2} 660 {a} 652 Z", t["suit_far"], t, (a, 500, b, 660)) for a, b in ((26, 110), (1120, 1204)))
    case, face = box(74, 150, 1082, 664, 78), box(134, 212, 962, 540, 26)
    art = strap + place(shape(case, "#04121C", 'fill-opacity="0.32"'), 12, 16) + part(case, t["suit"], t, (74, 640, 1156, 814), width=4.5, gap=13, seed=7)
    art += hatch(case, (1040, 150, 1156, 814), mix(t["suit"], "#05121B", 0.7), 12, seed=3) + part(face, t["note"], t, width=3.6)
    for cx, cy in ((106, 240), (1124, 240), (106, 724), (1124, 724)):
        art += part(disc(cx, cy, 11), t["hull_shade"], t, width=2.4) + line(f"M {cx - 6} {cy - 5} L {cx + 6} {cy + 5}", t["ink"], 2.4)
    alert = mix(t["red"], "#FFFFFF", 0.35) if t["night"] else t["red"]
    field = box(726, 352, 324, 122, 12)
    art += line("M 172 316 C 400 312 800 320 1058 315 M 172 530 C 400 534 800 526 1058 531", t["blue"], 2.6, 'stroke-opacity="0.6"')
    art += shape(field, t["red"], 'fill-opacity="0.22"') + line(field, alert, 5) + place(line(field, alert, 2, 'stroke-opacity="0.6"'), 3, -4, angle=0.3)
    body += group(art, "drawn")
    body += text(172, 288, "Gas 1", t["pencil"], 50) + text(1058, 288, "Nitrox", t["pencil"], 50, "end")
    body += text(172, 432, "Oxygen fraction", t["ink"], 58) + text(1014, 440, "32", t["ink"], 88, "end")
    body += text(172, 612, "Enter the oxygen fraction as a", alert, 54) + text(172, 682, "decimal, such as 0.32 for 32%.", alert, 54)
    return svg(body, t)


# MARK: Localize a Dive App

def arrow(t, x1, y1, x2, y2, bend=-60, width=5):
    """A loose pen arrow, bowed by `bend`."""
    mx, my = (x1 + x2) / 2, (y1 + y2) / 2 + bend
    a = math.atan2(y2 - my, x2 - mx)
    tip = "".join(f"M {x2 - 34 * math.cos(a + turn):.0f} {y2 - 34 * math.sin(a + turn):.0f} L {x2} {y2} " for turn in (-0.5, 0.5))
    return group(line(f"M {x1} {y1} Q {mx:.0f} {my:.0f} {x2} {y2} {tip}", t["ink"], width), "drawn")


def page(t, x, y, w, h, title, rows, color, angle):
    """A notebook page with a title, ruled `rows`, and punched holes."""
    body = text(78, 82, title, color, 54)
    body += "".join(text(78, 172 + i * 78, row, t["ink"], 50) for i, row in enumerate(rows))
    holes = "".join(line(disc(34, cy, 11), t["ink"], 2.4) for cy in range(60, h - 30, 90))
    return note(t, x, y, w, h, group(holes, "drawn") + body, angle, [104 + i * 78 for i in range((h - 90) // 78)])


def handset(t, x, y, w, h, rows, seed=3):
    """A phone showing (label, value) `rows`."""
    out = place(shape(box(0, 0, w, h, 60), "#04121C", 'fill-opacity="0.3"'), x + 10, y + 12)
    case = part(box(0, 0, w, h, 60), t["gear"], t, width=4) + shape(box(20, 20, w - 40, h - 40, 42), t["note"]) + line(box(20, 20, w - 40, h - 40, 42), t["ink"], 2.6)
    case += shape(box(w // 2 - 60, 36, 120, 28, 14), t["gear"])
    writing = ""
    for i, (label, value) in enumerate(rows):
        cy = 170 + i * (h - 170) // len(rows)
        writing += text(50, cy, label, t["pencil"], 54) + text(50, cy + 92, value, t["ink"], 72)
        case += line(f"M 50 {cy + 126} C {w * 0.35:.0f} {cy + 122} {w * 0.65:.0f} {cy + 130} {w - 50} {cy + 125}", t["blue"], 2.4, 'stroke-opacity="0.6"')
    return out + place(group(case, "drawn") + writing, x, y)


def seabed(t, seed=5):
    """The shared backdrop for the paper and phone scenes."""
    return sea(t, W, H, 0, 700) + ridge(t, W, H, 110, 120, t["far"], seed) + ridge(t, W, H, 20, 80, t["mid"], seed + 4, inked=True)


def localize_intro(t):
    # The same crop and title limits as `intro` apply.
    width, height, surface = 2400, 1000, 140
    body = sea(t, width, height, surface, 1840, margin=-30) + ripples(t, width, surface, margin=-10)
    body += ridge(t, width, height, 170, 150, t["far"], 6, -30) + school(1180, 700, 30, 190, t, 4, 0.95)
    body += ridge(t, width, height, 70, 120, t["mid"], 11, -30, True)
    body += reef((
        (130, 990, 1.1, whips, 2, CORAL[4]), (360, 985, 1.3, sea_fan, 5, CORAL[0]), (640, 990, 1.1, table_coral, 1, CORAL[3]),
        (900, 990, 1.2, sea_fan, 3, CORAL[2]), (1140, 990, 1.1, whips, 4, CORAL[4]), (1400, 990, 1.2, table_coral, 2, CORAL[1]),
        (1680, 985, 1.4, sea_fan, 11, CORAL[0]), (1920, 985, 1.1, whips, 6, CORAL[4]), (2150, 980, 1.5, sea_fan, 8, CORAL[2]),
        (2340, 985, 1.2, table_coral, 1, CORAL[1])), t)
    for x, y, words, angle in ((1700, 215, "18.5 meters", -3), (1440, 590, "18,5 metros", 2.5)):
        body += note(t, x, y, 440, 130, text(220, 88, words, t["ink"], 74, "middle"), angle)
    body += swim(t, 1560, 425, 0.52, 6) + bubbles(3, 1668, 425, 250, t, 16, 8)
    body += swim(t, 2010, 520, 0.52, 10) + bubbles(7, 2118, 525, 300, t, 16, 8)
    body += ridge(t, width, height, 12, 44, t["near"], 14, -30)
    return svg(body, t, width, height, radius=0)


def localize_chapter(t):
    # Shown about 190 CSS pixels wide, so only large shapes and words.
    body = seabed(t) + swim(t, 640, 235, 1.0, 5, 330 if t["night"] else 0, 24)
    for x, y, words, angle in ((90, 430, "18.5 meters", -3), (340, 675, "18,5 metros", 2)):
        body += note(t, x, y, 800, 210, text(400, 142, words, t["ink"], 128, "middle"), angle)
    return svg(body, t)


def copy_strings(t):
    rows = ("depth", "volume", "pressure", "mass", "errors")
    body = seabed(t) + page(t, 80, 110, 470, 620, "DiveKit", rows, t["blue"], -2.5)
    body += page(t, 680, 230, 470, 620, "DiveLog", rows, mix(t["gold"], t["ink"], 0.1 if t["night"] else 0.45), 2)
    return svg(body + arrow(t, 400, 150, 860, 205, -110), t)


def use_the_catalog(t):
    body = seabed(t) + page(t, 70, 180, 470, 540, "DiveLog", ("depth", "volume", "pressure", "mass"), mix(t["gold"], t["ink"], 0.1 if t["night"] else 0.45), -2)
    body += handset(t, 670, 130, 480, 700, (("Depth", "18.5 meters"), ("Volume", "1,680 l")))
    return svg(body + arrow(t, 470, 200, 660, 250, -80), t)


def change_a_string(t):
    body = seabed(t)
    red = mix(t["red"], "#FFFFFF", 0.3) if t["night"] else t["red"]
    words = text(90, 330, "1,680", t["ink"], 220) + text(710, 330, "l", t["ink"], 220) + text(840, 330, "L", red, 240)
    marks = group(line("M 692 350 C 716 290 744 230 776 160 M 690 180 C 716 240 744 300 778 344", red, 13) + line("M 836 372 C 890 360 940 364 990 370", red, 9), "drawn")
    body += note(t, 90, 210, 1050, 480, text(90, 100, "Gas used", t["pencil"], 64) + words + marks, -1.2, [410])
    return svg(body, t)


def add_a_language(t):
    body = seabed(t) + school(615, 90, 14, 120, t, 4, 1.0)
    body += handset(t, 70, 150, 510, 700, (("Depth", "18.5 meters"), ("Volume", "1,680 L")))
    body += handset(t, 650, 150, 510, 700, (("Profundidad", "18,5 metros"), ("Volumen", "1680 L")))
    return svg(body, t)


def choose_a_locale(t):
    body = seabed(t) + handset(t, 70, 130, 510, 700, (("Profundidad", "18,5 metros"), ("Volumen", "1680 L")))
    writing = text(40, 84, "Export", t["blue"], 56) + text(40, 180, "18.5 m", t["ink"], 72) + text(40, 280, "1,680 L", t["ink"], 72)
    body += note(t, 740, 370, 400, 330, writing, 2.5, [106, 202, 302])
    return svg(body + arrow(t, 600, 330, 880, 350, -100), t)


# MARK: Track Oxygen Exposure

def oxygen_intro(t):
    # The same crop and title limits as `intro` apply.
    width, height, surface = 2400, 1000, 140
    body = sea(t, width, height, surface, 1840, margin=-30) + ripples(t, width, surface, margin=-10)
    body += ridge(t, width, height, 170, 150, t["far"], 9, -30) + school(1200, 330, 30, 190, t, 5, 0.95)
    body += ridge(t, width, height, 70, 120, t["mid"], 13, -30, True)
    at = (1700, 400, 0.8, 8)
    body += reef((
        (150, 985, 1.2, table_coral, 1, CORAL[1]), (420, 985, 1.4, sea_fan, 8, CORAL[2]), (700, 990, 1.1, whips, 2, CORAL[4]),
        (980, 990, 1.2, table_coral, 2, CORAL[3]), (1260, 985, 1.3, sea_fan, 5, CORAL[0]), (1540, 990, 1.1, whips, 4, CORAL[4]),
        (1830, 985, 1.4, sea_fan, 3, CORAL[2]), (2100, 990, 1.2, table_coral, 1, CORAL[1]), (2310, 980, 1.5, sea_fan, 11, CORAL[0])), t, beam_mask(*at, 480, 40))
    body += swim(t, *at, 480, 40) + bubbles(3, 1868, 385, 230, t, 18, 9)
    for x, y, words, angle in ((1400, 610, "37 OTU", -3), (1800, 660, "CNS 14%", 2)):
        body += note(t, x, y, 340, 130, text(170, 88, words, t["ink"], 74, "middle"), angle)
    body += ridge(t, width, height, 12, 44, t["near"], 14, -30)
    return svg(body, t, width, height, radius=0)


def oxygen_chapter(t):
    # Shown about 190 CSS pixels wide, so only large shapes and words.
    body = seabed(t, 7) + swim(t, 600, 270, 1.1, 6, 330 if t["night"] else 0, 24) + bubbles(8, 830, 260, 190, t, 12, 13)
    body += note(t, 250, 540, 730, 250, text(365, 172, "CNS 14%", t["ink"], 150, "middle"), -2)
    return svg(body, t)


def oxygen_profile(t):
    # 0-32 min maps to x 150-950 and 0-30 m to y 190-590, inside the note.
    x, y = lambda minutes: 150 + minutes * 25, lambda depth: 190 + depth * 400 / 30
    points = ((0, 0), (2, 30), (25, 30), (28, 5), (31, 5), (32, 0))
    profile = "M " + " L ".join(f"{x(a):g} {y(b):g}" for a, b in points)
    wash = group(shape(profile + " Z", t["sea"][1], 'fill-opacity="0.75"'), "wash")
    chart = hatch(profile + " Z", (x(0), y(0), x(32), y(30)), t["ink"], 20, 1.8, 0.35, 3) + line(profile, t["ink"], 5)
    chart += line(f"M {x(0) - 10:g} {y(0):g} H {x(32) + 40:g}", t["pencil"], 2.4)
    writing = text(50, 95, "Nitrox 32", t["ink"], 66) + text(1010, 95, "32 min", t["pencil"], 54, "end")
    writing += text(130, y(0) + 15, "0 m", t["pencil"], 44, "end") + text(130, y(30) + 15, "30 m", t["pencil"], 44, "end")
    writing += text(x(13.5), y(30) + 68, "23 min", t["ink"], 54, "middle") + text(x(28) + 12, y(5) + 68, "5 m", t["ink"], 50) + text(x(28) + 12, y(5) + 128, "3 min", t["ink"], 50)
    return svg(seabed(t) + note(t, 75, 120, 1080, 710, wash + group(chart, "drawn") + writing, -0.8), t)


def oxygen_exposure(t):
    body = seabed(t, 6) + school(980, 120, 18, 130, t, 4, 1.0)
    body += note(t, 100, 130, 720, 270, text(44, 88, "Pulmonary dose", t["pencil"], 58) + text(44, 208, "37 OTU", t["ink"], 112), -1.5)
    # The bar's full width is the exposure limit.
    left, wide = 44, 902
    bar, used = box(left, 260, wide, 80, 10), box(left, 260, round(wide * 0.14), 80)
    meter = group(shape(used, t["gold"]), "wash") + group(line(bar, t["ink"], 4) + line(f"M {left + wide * 0.14:.0f} 252 V 348", t["ink"], 3), "drawn")
    writing = text(44, 88, "Central nervous system", t["pencil"], 58) + text(44, 208, "14%", t["ink"], 112)
    writing += text(left + wide, 208, "of the limit", t["pencil"], 54, "end")
    return svg(body + note(t, 120, 470, 990, 385, meter + writing, 0.8), t)


def oxygen_undefined(t):
    # Depth 0-30 ft maps to y 80-896.
    top, scale = 80, 27.2
    y = lambda d: top + d * scale
    body = sea(t, W, H, top, 480) + school(420, 240, 18, 130, t, 6, 1.0)
    # Water past the end of the normal NOAA limits: (1.6 - 1) x 33 ft.
    limit = y(19.8)
    deep = box(34, round(limit), W - 68, round(H - 34 - limit))
    body += group(shape(deep, t["red"], 'fill-opacity="0.82"'), "wash")
    body += group(hatch(deep, (34, limit, W - 34, H - 34), mix(t["red"], "#2A0606", 0.65), 17, 2.6, 0.5, 8) + line(f"M 34 {limit:g} C 400 {limit - 5:g} 800 {limit + 5:g} {W - 34} {limit:g}", t["ink"], 3.4), "drawn")
    body += ripples(t, W, top)
    ruler, pale = f"M 196 {y(0) + 8:g} C 193 {y(10):g} 199 {y(20):g} 196 {y(30):g}", "#FFFDF4"
    for d in range(2, 31, 2):
        ruler += f" M {164 if d % 10 == 0 else 180} {y(d):g} H 196"
        if d % 10 == 0:
            body += text(152, y(d) + 15, f"{d} ft", pale, 46, "end")
    body += line(ruler, pale, 3.2)
    body += swim(t, 425, y(20) - 12, 0.48, 0, 230 if t["night"] else 0, 10) + bubbles(4, 523, y(20) - 24, 320, t, 16, 7)
    alert = mix(t["red"], "#FFFFFF", 0.35) if t["night"] else t["red"]
    for cy, title, detail, color, angle in (
            (limit - 150, "Normal limits end", "19.8 ft, ppO₂ 1.6", t["blue"], -0.7), (limit + 130, "Oxygen stop", "20 ft, ppO₂ 1.606", alert, 0.6)):
        body += note(t, 648, round(cy - 64), 530, 128, text(28, 54, title, color, 46) + text(28, 105, detail, t["ink"], 44), angle)
    return svg(body, t)


def oxygen_custom_limit(t):
    alert = mix(t["red"], "#FFFFFF", 0.35) if t["night"] else t["red"]
    body = seabed(t, 8) + school(980, 130, 16, 120, t, 4, 1.0)
    for x, y, title, value, color, angle in ((70, 130, "Baker's model", "undefined", alert, -2), (530, 530, "Extended model", "22%", t["ink"], 1.5)):
        writing = text(44, 82, title, t["pencil"], 56) + text(44, 160, "Oxygen, 20 ft, 10 min", t["pencil"], 44) + text(44, 262, f"CNS {value}", color, 72)
        body += note(t, x, y, 620, 320, writing, angle)
    return svg(body + arrow(t, 720, 290, 900, 505, -110), t)


# MARK: Test with Mocks

def check_mark(t, x, y, size, width=11):
    return group(line(f"M {x} {y} q {size * 0.18:.0f} {size * 0.16:.0f} {size * 0.32:.0f} {size * 0.42:.0f} q {size * 0.2:.0f} {-size * 0.62:.0f} {size * 0.68:.0f} {-size * 0.98:.0f}", t["green"], width), "drawn")


def mocks_intro(t):
    # The same crop and title limits as `intro` apply.
    width, height, surface = 2400, 1000, 140
    body = sea(t, width, height, surface, 1840, margin=-30) + ripples(t, width, surface, margin=-10)
    body += ridge(t, width, height, 170, 150, t["far"], 4, -30) + school(1220, 360, 30, 190, t, 7, 0.95)
    body += ridge(t, width, height, 70, 120, t["mid"], 10, -30, True)
    at = (1720, 390, 0.8, 8)
    body += reef((
        (120, 985, 1.4, sea_fan, 11, CORAL[0]), (400, 990, 1.1, table_coral, 2, CORAL[3]), (680, 985, 1.3, sea_fan, 5, CORAL[2]),
        (960, 990, 1.1, whips, 4, CORAL[4]), (1240, 990, 1.2, table_coral, 1, CORAL[1]), (1520, 985, 1.4, sea_fan, 8, CORAL[0]),
        (1800, 990, 1.1, whips, 2, CORAL[4]), (2070, 985, 1.4, sea_fan, 3, CORAL[2]), (2310, 990, 1.2, table_coral, 1, CORAL[3])), t, beam_mask(*at, 480, 40))
    body += swim(t, *at, 480, 40) + bubbles(3, 1888, 375, 220, t, 18, 9)
    for x, y, w, words, angle in ((1370, 600, 400, "Given 30 m", -3), (1790, 670, 420, "Called once", 2)):
        body += note(t, x, y, w, 130, text(w / 2, 88, words, t["ink"], 70, "middle"), angle)
    body += ridge(t, width, height, 12, 44, t["near"], 14, -30)
    return svg(body, t, width, height, radius=0)


def mocks_chapter(t):
    # Shown about 190 CSS pixels wide, so only large shapes and words.
    body = seabed(t, 6) + swim(t, 600, 260, 1.1, 6, 330 if t["night"] else 0, 24) + bubbles(8, 830, 250, 180, t, 12, 13)
    writing = text(60, 168, "Called once", t["ink"], 126) + check_mark(t, 800, 120, 110, 16)
    return svg(body + note(t, 130, 540, 960, 250, writing, -2), t)


def mocks_prepare(t):
    body = seabed(t, 5) + school(1010, 150, 16, 110, t, 4, 1.0)
    body += note(t, 330, 110, 560, 220, text(280, 82, "accepts any calculator", t["pencil"], 46, "middle") + text(280, 168, "DivePlanner", t["ink"], 80, "middle"), -1)
    for x, y, w, title, name, color, angle in (
            (60, 560, 510, "In the app", "GasCalculator", t["ink"], -2), (610, 590, 560, "In tests", "GasCalculatorMock", t["blue"], 1.5)):
        body += note(t, x, y, w, 230, text(40, 78, title, t["pencil"], 52) + text(40, 172, name, color, 56), angle)
    return svg(body + arrow(t, 290, 535, 480, 350, -30) + arrow(t, 900, 560, 740, 350, -20), t)


def mocks_choose_a_result(t):
    alert = mix(t["red"], "#FFFFFF", 0.35) if t["night"] else t["red"]
    body = seabed(t, 8) + school(980, 150, 16, 120, t, 4, 1.0)
    body += note(t, 80, 110, 560, 290, text(44, 86, "Given limit", t["pencil"], 58) + text(44, 222, "30 m", t["ink"], 124), -2)
    rows = text(44, 112, "30 m", t["ink"], 72) + text(270, 112, "suitable", t["ink"], 64) + check_mark(t, 580, 86, 64)
    rows += text(44, 246, "31 m", t["ink"], 72) + text(270, 246, "too deep", alert, 64)
    rows += group(line("M 588 196 L 634 246 M 636 194 L 590 248", alert, 10), "drawn")
    body += note(t, 420, 540, 700, 310, rows, 1.2, [150])
    return svg(body + arrow(t, 660, 250, 850, 515, -90), t)


def mocks_verify(t):
    body = seabed(t, 9) + page(t, 80, 110, 640, 540, "Recorded call", ("oxygen: 1.4", "gas: nitrox 32", "result: 30 m"), t["blue"], -2)
    writing = text(44, 118, "Called once", t["ink"], 82) + check_mark(t, 545, 88, 74, 12)
    return svg(body + note(t, 480, 660, 670, 180, writing, 1.8), t)


def mocks_error(t):
    alert = mix(t["red"], "#FFFFFF", 0.35) if t["night"] else t["red"]
    body = seabed(t, 7) + school(1000, 160, 16, 110, t, 5, 1.0)
    for x, y, title, value, color, angle in ((80, 130, "First call", "error", alert, -2), (560, 530, "Second call", "30 m", t["ink"], 1.5)):
        body += note(t, x, y, 570, 290, text(44, 86, title, t["pencil"], 58) + text(44, 216, value, color, 116), angle)
    return svg(body + arrow(t, 670, 280, 890, 505, -100), t)


def mocks_real_results(t):
    body = seabed(t, 6) + school(1000, 160, 16, 110, t, 7, 1.0)
    body += note(t, 80, 130, 600, 290, text(44, 100, "Nitrox 32", t["ink"], 80) + text(44, 216, "no given result", t["pencil"], 62), -2)
    body += note(t, 500, 530, 640, 290, text(44, 86, "Calculated limit", t["pencil"], 58) + text(44, 216, "33.75 m", t["ink"], 116), 1.5)
    return svg(body + arrow(t, 700, 280, 900, 505, -100), t)


def mocks_model(t):
    # The bar's full width is the exposure limit.
    left, wide = 44, 902
    mark = left + wide * 0.8
    bar, used = box(left, 260, wide, 80, 10), box(left, 260, round(wide * 0.9), 80)
    meter = group(shape(used, t["gold"]), "wash") + group(line(bar, t["ink"], 4) + line(f"M {mark:.0f} 244 V 356", t["ink"], 5), "drawn")
    writing = text(44, 88, "Given CNS exposure", t["pencil"], 58) + text(66, 208, "90%", t["ink"], 112) + text(mark, 224, "80%", t["pencil"], 54, "middle")
    alert = mix(t["red"], "#FFFFFF", 0.35) if t["night"] else t["red"]
    body = seabed(t, 5) + school(1010, 640, 16, 110, t, 4, 1.0) + note(t, 100, 110, 990, 390, meter + writing, -1)
    return svg(body + note(t, 190, 610, 720, 190, text(360, 124, "Show a warning", alert, 88, "middle"), 1.5), t)


# MARK: Convert Between Units

def convert_intro(t):
    # The same crop and title limits as `intro` apply.
    width, height, surface = 2400, 1000, 140
    body = sea(t, width, height, surface, 1840, margin=-30) + ripples(t, width, surface, margin=-10)
    body += ridge(t, width, height, 170, 150, t["far"], 7, -30) + school(1210, 350, 30, 190, t, 6, 0.95)
    body += ridge(t, width, height, 70, 120, t["mid"], 12, -30, True)
    at = (1710, 395, 0.8, 8)
    body += reef((
        (140, 985, 1.3, sea_fan, 5, CORAL[2]), (410, 990, 1.1, whips, 4, CORAL[4]), (690, 990, 1.2, table_coral, 1, CORAL[1]),
        (970, 985, 1.4, sea_fan, 3, CORAL[0]), (1250, 990, 1.1, table_coral, 2, CORAL[3]), (1530, 985, 1.3, sea_fan, 11, CORAL[2]),
        (1810, 990, 1.1, whips, 6, CORAL[4]), (2080, 985, 1.4, sea_fan, 8, CORAL[0]), (2310, 990, 1.2, table_coral, 1, CORAL[1])), t, beam_mask(*at, 480, 40))
    body += swim(t, *at, 480, 40) + bubbles(3, 1878, 380, 225, t, 18, 9)
    for x, y, words, angle in ((1400, 605, "100 ft", -3), (1800, 665, "30.48 m", 2)):
        body += note(t, x, y, 340, 130, text(170, 88, words, t["ink"], 74, "middle"), angle)
    body += ridge(t, width, height, 12, 44, t["near"], 14, -30)
    return svg(body, t, width, height, radius=0)


def convert_chapter(t):
    # Shown about 190 CSS pixels wide, so only large shapes and words.
    body = seabed(t, 8) + swim(t, 640, 235, 1.0, 5, 330 if t["night"] else 0, 24)
    for x, y, words, angle in ((90, 430, "100 ft", -3), (470, 675, "30.48 m", 2)):
        body += note(t, x, y, 670, 210, text(335, 142, words, t["ink"], 128, "middle"), angle)
    return svg(body, t)


def convert_entered_depth(t):
    body = seabed(t, 5) + school(1000, 160, 16, 110, t, 4, 1.0)
    for x, y, title, value, angle in ((80, 130, "Entered", "100 ft", -2), (560, 530, "Planned", "30.48 m", 1.5)):
        body += note(t, x, y, 590, 290, text(44, 86, title, t["pencil"], 58) + text(44, 216, value, t["ink"], 124), angle)
    return svg(body + arrow(t, 690, 280, 900, 505, -100), t)


def convert_depth_limit(t):
    red = mix(t["red"], "#FFFFFF", 0.3) if t["night"] else t["red"]
    writing = text(60, 120, "33.75 m is 110.7 ft", t["ink"], 78)
    writing += text(60, 360, "111 ft", t["ink"], 150) + text(570, 360, "110 ft", t["ink"], 150)
    marks = line("M 52 372 C 170 340 330 280 462 236", red, 13) + line("M 572 420 C 700 408 850 414 990 422", t["green"], 11)
    return svg(seabed(t, 9) + school(990, 130, 16, 120, t, 5, 1.0) + note(t, 85, 240, 1060, 470, writing + group(marks, "drawn"), -1.2, [160]), t)


def convert_breathing_rate(t):
    body = seabed(t, 6) + page(t, 70, 110, 500, 480, "Logged dive", ("60 ft", "45 min", "2,000 psi"), t["blue"], -2)
    writing = text(44, 86, "Breathing rate", t["pencil"], 58) + text(44, 200, "11.5 l/min", t["ink"], 92) + text(44, 312, "0.41 cu ft/min", t["ink"], 80)
    return svg(body + note(t, 500, 500, 650, 360, writing, 1.5, [230]) + arrow(t, 590, 270, 850, 475, -110), t)


def convert_one_system(t):
    # A close view: depth 33.2-34.3 m maps to y 60-896.
    y = lambda d: 60 + (d - 33.2) * 760
    body = sea(t, W, H, 0, 480) + school(420, 190, 18, 130, t, 6, 1.0)
    # Water past the metric limit.
    limit = y(33.75)
    deep = box(34, round(limit), W - 68, round(H - 34 - limit))
    body += group(shape(deep, t["red"], 'fill-opacity="0.82"'), "wash")
    body += group(hatch(deep, (34, limit, W - 34, H - 34), mix(t["red"], "#2A0606", 0.65), 17, 2.6, 0.5, 8) + line(f"M 34 {limit:g} C 400 {limit - 5:g} 800 {limit + 5:g} {W - 34} {limit:g}", t["ink"], 3.4), "drawn")
    ruler, pale = f"M 262 {y(33.2):g} C 259 {y(33.5):g} 265 {y(33.9):g} 262 {y(34.3):g}", "#FFFDF4"
    for tenth in range(332, 344):
        depth = tenth / 10
        ruler += f" M {230 if tenth % 5 == 0 else 246} {y(depth):g} H 262"
        if tenth % 5 == 0:
            body += text(218, y(depth) + 15, f"{depth:g} m", pale, 46, "end")
    body += line(ruler, pale, 3.2)
    at = y(33.95)
    body += line(f"M 266 {at:g} H 640", pale, 3, 'stroke-dasharray="14 11"')
    body += swim(t, 474, at - 12, 0.48, 0, 230 if t["night"] else 0, 10) + bubbles(4, 572, at - 24, 320, t, 16, 7)
    alert = mix(t["red"], "#FFFFFF", 0.35) if t["night"] else t["red"]
    for cy, title, detail, color, angle in (
            (limit - 110, "Metric limit", "33.75 m, ppO₂ 1.4", t["blue"], -0.7), (at + 20, "Converted from feet", "33.95 m, ppO₂ 1.406", alert, 0.6)):
        body += note(t, 648, round(cy - 64), 530, 128, text(28, 54, title, color, 46) + text(28, 105, detail, t["ink"], 44), angle)
    return svg(body, t)


IMAGES = {
    "nitrox-dive-intro": intro,
    "nitrox-dive-chapter": chapter,
    "nitrox-dive-set-up": set_up,
    "nitrox-dive-check-the-gas": check_gas,
    "nitrox-dive-gas-supply": gas_supply,
    "nitrox-dive-present-the-plan": present,
    "nitrox-dive-invalid-input": invalid_input,
    "oxygen-dive-intro": oxygen_intro,
    "oxygen-dive-chapter": oxygen_chapter,
    "oxygen-dive-profile": oxygen_profile,
    "oxygen-dive-exposure": oxygen_exposure,
    "oxygen-dive-undefined": oxygen_undefined,
    "oxygen-dive-custom-limit": oxygen_custom_limit,
    "localize-dive-intro": localize_intro,
    "localize-dive-chapter": localize_chapter,
    "localize-dive-copy-strings": copy_strings,
    "localize-dive-use-the-catalog": use_the_catalog,
    "localize-dive-change-a-string": change_a_string,
    "localize-dive-add-a-language": add_a_language,
    "localize-dive-choose-a-locale": choose_a_locale,
    "mock-dive-intro": mocks_intro,
    "mock-dive-chapter": mocks_chapter,
    "mock-dive-prepare": mocks_prepare,
    "mock-dive-choose-a-result": mocks_choose_a_result,
    "mock-dive-verify": mocks_verify,
    "mock-dive-error": mocks_error,
    "mock-dive-real-results": mocks_real_results,
    "mock-dive-model": mocks_model,
    "convert-dive-intro": convert_intro,
    "convert-dive-chapter": convert_chapter,
    "convert-dive-entered-depth": convert_entered_depth,
    "convert-dive-depth-limit": convert_depth_limit,
    "convert-dive-breathing-rate": convert_breathing_rate,
    "convert-dive-one-system": convert_one_system,
}

for name, draw in IMAGES.items():
    for theme, t in THEMES.items():
        ids = itertools.count()
        suffix = "" if theme == "light" else "~dark"
        with open(os.path.join(OUT, f"{name}{suffix}.svg"), "w", encoding="utf-8") as f:
            f.write(draw(t))
print(f"wrote {len(IMAGES) * 2} files")
