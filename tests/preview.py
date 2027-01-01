import io
import math
import re
import json
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = Path(__file__).parent.parent
OUT_DIR = Path(__file__).parent / "preview"
LUCIDE_DIR = Path(__file__).parent / "lucide"
LUCIDE_ALIASES = {"home": "house", "check-circle": "circle-check", "x-circle": "circle-x", "alert-triangle": "triangle-alert"}
_icons = {}
FONT_DIR = Path("/usr/share/fonts/dejavu")
SS = 2

DEFAULTS = {
    "Size": (0, 0, 0, 0), "Position": (0, 0, 0, 0), "AnchorPoint": (0, 0),
    "BackgroundTransparency": 0, "BackgroundColor3": (163, 162, 165),
    "BorderSizePixel": 1, "BorderColor3": (27, 42, 53), "Visible": True,
    "ClipsDescendants": False, "AutomaticSize": "None", "Text": "",
    "TextColor3": (27, 42, 53), "TextSize": 14, "Font": "SourceSans",
    "TextXAlignment": "Center", "LayoutOrder": 0, "ZIndex": 1, "Name": "",
    "FillDirection": "Vertical", "SortOrder": "Name", "Padding": (0, 0),
    "HorizontalAlignment": "Left", "VerticalAlignment": "Top",
    "CornerRadius": (0, 8), "Thickness": 1, "Color": (0, 0, 0),
    "ScrollBarThickness": 12, "Rotation": 0, "Enabled": True, "ScrollBarImageColor3": (0, 0, 0),
    "AutomaticCanvasSize": "None", "TextWrapped": False, "TextTruncate": "None", "TextYAlignment": "Center",
    "PlaceholderText": "", "PlaceholderColor3": (120, 120, 140), "TextEditable": True, "PaddingTop": (0, 0), "PaddingBottom": (0, 0),
    "PaddingLeft": (0, 0), "PaddingRight": (0, 0),
}
GUI = {"Frame", "TextLabel", "TextButton", "ScrollingFrame", "TextBox", "ImageLabel"}
TEXT = {"TextLabel", "TextButton", "TextBox"}
_fonts = {}


def font_for(name, size):
    bold = "Bold" in name or "Black" in name
    key = (bold, round(size * SS * 0.95))
    if key not in _fonts:
        file = "DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"
        _fonts[key] = ImageFont.truetype(str(FONT_DIR / file), key[1])
    return _fonts[key]


def decode(value):
    if isinstance(value, dict):
        kind, data = value["t"], value["v"]
        if kind == "Enum":
            return data
        if kind == "Color3":
            return tuple(round(c * 255) for c in data)
        if kind == "NumberSequence":
            return tuple(data)
        if kind == "ColorSequence":
            return tuple(tuple(round(c * 255) for c in point) for point in data)
        return tuple(data)
    return value


class Node:
    def __init__(self, data, parent=None):
        self.cls = data["c"]
        self.props = {k: decode(v) for k, v in data["p"].items()}
        self.parent = parent
        self.kids = [Node(k, self) for k in data["k"]]
        self.x = self.y = self.w = self.h = 0.0
        self.ax = self.ay = 0.0

    def get(self, key):
        return self.props.get(key, DEFAULTS.get(key))

    def has(self, key):
        return key in self.props

    def child(self, cls):
        return next((k for k in self.kids if k.cls == cls), None)

    def path(self):
        names = []
        node = self
        while node:
            names.append(node.get("Name") or node.cls)
            node = node.parent
        return "/".join(reversed(names))


def visible_guis(node):
    return [k for k in node.kids if k.cls in GUI and k.get("Visible")]


def padding(node):
    pad = node.child("UIPadding")
    if not pad:
        return 0, 0, 0, 0
    return tuple(pad.get(k)[1] for k in ("PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight"))


def wrap_lines(text, font, width):
    lines, current = [], ""
    for word in text.split(" "):
        candidate = word if not current else current + " " + word
        if current and font.getlength(candidate) > width * SS:
            lines.append(current)
            current = word
        else:
            current = candidate
    lines.append(current)
    return lines


def text_lines(node, avail):
    text = node.get("Text")
    font = font_for(node.get("Font"), node.get("TextSize"))
    if node.get("TextWrapped") and avail is not None:
        return wrap_lines(text, font, avail)
    if node.get("TextTruncate") == "AtEnd" and avail is not None and font.getlength(text) > avail * SS:
        while text and font.getlength(text + "\u2026") > avail * SS:
            text = text[:-1]
        return [text + "\u2026"]
    return [text]


def text_size(node, avail=None):
    font = font_for(node.get("Font"), node.get("TextSize"))
    lines = text_lines(node, avail) if node.get("Text") else []
    width = max((font.getlength(line) for line in lines), default=0) / SS
    ascent, descent = font.getmetrics()
    return width, len(lines) * (ascent + descent) / SS


def place_children(node, iw, ih):
    kids = visible_guis(node)
    layout = node.child("UIListLayout")
    if not layout:
        ew = eh = 0.0
        for k in kids:
            do_layout(k, iw, ih)
            sx, ox, sy, oy = k.get("Position")
            anchor = k.get("AnchorPoint")
            k.x = sx * iw + ox - anchor[0] * k.w
            k.y = sy * ih + oy - anchor[1] * k.h
            ew, eh = max(ew, k.x + k.w), max(eh, k.y + k.h)
        return ew, eh
    horizontal = layout.get("FillDirection") == "Horizontal"
    pad = layout.get("Padding")
    gap = pad[0] * (iw if horizontal else ih) + pad[1]
    if layout.get("SortOrder") == "LayoutOrder":
        order = sorted(enumerate(kids), key=lambda t: (t[1].get("LayoutOrder"), t[0]))
    else:
        order = sorted(enumerate(kids), key=lambda t: (t[1].get("Name"), t[0]))
    pos = cross = 0.0
    for _, k in order:
        do_layout(k, iw, ih)
        if horizontal:
            free = ih - k.h
            va = layout.get("VerticalAlignment")
            k.x, k.y = pos, free / 2 if va == "Center" else free if va == "Bottom" else 0
            pos += k.w + gap
            cross = max(cross, k.h)
        else:
            free = iw - k.w
            ha = layout.get("HorizontalAlignment")
            k.x, k.y = free / 2 if ha == "Center" else free if ha == "Right" else 0, pos
            pos += k.h + gap
            cross = max(cross, k.w)
    main = max(pos - gap, 0) if order else 0
    if not horizontal and order:
        va = layout.get("VerticalAlignment")
        shift = (ih - main) / 2 if va == "Center" else (ih - main) if va == "Bottom" else 0
        if shift > 0:
            for _, k in order:
                k.y += shift
    return (main, cross) if horizontal else (cross, main)


def do_layout(node, pw, ph):
    sx, ox, sy, oy = node.get("Size")
    auto = node.get("AutomaticSize")
    ax, ay = auto in ("X", "XY"), auto in ("Y", "XY")
    w = ox if ax else sx * pw + ox
    h = oy if ay else sy * ph + oy
    pt, pb, pl, pr = padding(node)
    if ax or ay:
        ew, eh = place_children(node, max(w - pl - pr, 0), max(h - pt - pb, 0))
        if node.cls in TEXT and node.get("Text"):
            tw, th = text_size(node, max(w - pl - pr, 0))
            ew, eh = max(ew, tw), max(eh, th)
        if ax:
            w = max(w, ew + pl + pr)
        if ay:
            h = max(h, eh + pt + pb)
    node.w, node.h = max(w, 0), max(h, 0)
    node.extent = place_children(node, max(node.w - pl - pr, 0), max(node.h - pt - pb, 0))


def absolute(node, ox, oy):
    node.ax, node.ay = ox + node.x, oy + node.y
    pt, pb, pl, pr = padding(node)
    for k in node.kids:
        if k.cls in GUI:
            absolute(k, node.ax + pl, node.ay + pt)


def corner_radius(node):
    corner = node.child("UICorner")
    if not corner:
        return 0
    scale, offset = corner.get("CornerRadius")
    return min(scale * min(node.w, node.h) + offset, min(node.w, node.h) / 2)


def clip_mask(region, clips):
    mask = Image.new("L", region[2:], 255)
    for (cx, cy, cw, ch, radius) in clips:
        piece = Image.new("L", region[2:], 0)
        box = (cx - region[0], cy - region[1], cx - region[0] + cw - 1, cy - region[1] + ch - 1)
        ImageDraw.Draw(piece).rounded_rectangle(box, radius=radius, fill=255)
        mask = ImageChops.multiply(mask, piece)
    return mask


def draw(node, canvas, clips):
    if node.cls not in GUI or not node.get("Visible"):
        return
    x, y = round(node.ax * SS), round(node.ay * SS)
    w, h = round(node.w * SS), round(node.h * SS)
    radius = round(corner_radius(node) * SS)
    stroke = node.child("UIStroke")
    thick = round(stroke.get("Thickness") * SS) if stroke else 0
    margin = thick + 2 * SS
    text = node.get("Text") if node.cls in TEXT else ""
    pt, pb, pl, pr = (round(v * SS) for v in padding(node))
    region = [x - margin, y - margin, w + 2 * margin, h + 2 * margin]
    font = None
    lines = []
    if text:
        font = font_for(node.get("Font"), node.get("TextSize"))
        lines = text_lines(node, node.w - padding(node)[2] - padding(node)[3])
        tw = round(max(font.getlength(line) for line in lines))
        extra = max(0, tw - (w - pl - pr))
        region[0] -= extra
        region[2] += 2 * extra
    left = max(region[0], 0)
    top = max(region[1], 0)
    right = min(region[0] + region[2], canvas.width)
    bottom = min(region[1] + region[3], canvas.height)
    if right > left and bottom > top and w > 0 and h > 0:
        region = [left, top, right - left, bottom - top]
        layer = Image.new("RGBA", region[2:], (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)
        box = (x - left, y - top, x - left + w - 1, y - top + h - 1)
        alpha = round(255 * (1 - node.get("BackgroundTransparency")))
        gradient = node.child("UIGradient")
        if alpha > 0 and gradient is not None and gradient.get("Enabled") is not False and gradient.has("Color"):
            first, last = gradient.get("Color")
            base = node.get("BackgroundColor3")
            c0 = tuple(round(a * b / 255) for a, b in zip(base, first))
            c1 = tuple(round(a * b / 255) for a, b in zip(base, last))
            rotation = math.radians(gradient.get("Rotation") or 0)
            dx, dy = math.cos(rotation), math.sin(rotation)
            bw, bh = box[2] - box[0] + 1, box[3] - box[1] + 1
            span = abs(dx) * bw + abs(dy) * bh or 1
            fade = gradient.get("Transparency") if gradient.has("Transparency") else (0, 0)

            def sample(t):
                t = min(max(t, 0), 1)
                a = round(alpha * (1 - (fade[0] + (fade[1] - fade[0]) * t)))
                return tuple(round(c0[i] + (c1[i] - c0[i]) * t) for i in range(3)) + (a,)

            if abs(dx) < 1e-6 or abs(dy) < 1e-6:
                vertical = abs(dx) < 1e-6
                length = bh if vertical else bw
                strip = Image.new("RGBA", (1, length) if vertical else (length, 1))
                strip_pixels = strip.load()
                direction = dy if vertical else dx
                for i in range(length):
                    t = ((i - length / 2) * direction) / span + 0.5
                    strip_pixels[(0, i) if vertical else (i, 0)] = sample(t)
                ramp = strip.resize((bw, bh), Image.NEAREST)
            else:
                ramp = Image.new("RGBA", (bw, bh))
                pixels = ramp.load()
                for yy in range(bh):
                    for xx in range(bw):
                        pixels[xx, yy] = sample(((xx - bw / 2) * dx + (yy - bh / 2) * dy) / span + 0.5)
            mask = Image.new("L", (bw, bh), 0)
            ImageDraw.Draw(mask).rounded_rectangle((0, 0, bw - 1, bh - 1), radius=radius, fill=255)
            layer.paste(ramp, (box[0], box[1]), mask)
        elif alpha > 0:
            d.rounded_rectangle(box, radius=radius, fill=(*node.get("BackgroundColor3"), alpha))
        if node.cls in GUI and node.get("BorderSizePixel") > 0 and not node.child("UICorner"):
            b = node.get("BorderSizePixel") * SS
            d.rectangle((box[0] - b, box[1] - b, box[2] + b, box[3] + b),
                        outline=(*node.get("BorderColor3"), 255), width=b)
        if stroke:
            color = stroke.get("Color")
            d.rounded_rectangle((box[0] - thick, box[1] - thick, box[2] + thick, box[3] + thick),
                                radius=radius + thick, outline=(*color, 255), width=thick)
        if text:
            align = node.get("TextXAlignment")
            ascent, descent = font.getmetrics()
            line_h = ascent + descent
            block = line_h * len(lines)
            inner_top = y - top + pt
            inner_h = h - pt - pb
            if node.get("TextYAlignment") == "Top":
                first = inner_top + line_h / 2
            else:
                first = inner_top + (inner_h - block) / 2 + line_h / 2
            color = (*node.get("TextColor3"), 255)
            for i, line in enumerate(lines):
                ly = first + i * line_h
                if align == "Left":
                    d.text((x - left + pl, ly), line, font=font, fill=color, anchor="lm")
                elif align == "Right":
                    d.text((x - left + w - pr, ly), line, font=font, fill=color, anchor="rm")
                else:
                    d.text((x - left + pl + (w - pl - pr) / 2, ly), line, font=font, fill=color, anchor="mm")
        if node.cls == "ImageLabel" and w > 0 and h > 0:
            name = (node.get("Name") or "").replace("Icon_", "", 1)
            tint = node.get("ImageColor3") if node.has("ImageColor3") else (255, 255, 255)
            icon = lucide_icon(name, min(w, h), tint)
            if icon is None:
                d.rounded_rectangle(box, radius=max(2, min(w, h) // 4), outline=(*tint, 200), width=max(1, SS))
            else:
                layer.alpha_composite(icon, (box[0] + (w - icon.width) // 2, box[1] + (h - icon.height) // 2))
        if clips:
            r, g, b, a = layer.split()
            a = ImageChops.multiply(a, clip_mask(region, clips))
            layer = Image.merge("RGBA", (r, g, b, a))
        canvas.alpha_composite(layer, (left, top))
    child_clips = clips
    if node.get("ClipsDescendants") or node.cls == "ScrollingFrame":
        child_clips = clips + [(x, y, w, h, 0)]
    for k in sorted(node.kids, key=lambda c: c.get("ZIndex")):
        draw(k, canvas, child_clips)


def lint(node, report, parent_visible=True, parent=None):
    if node.cls == "UIListLayout" and not node.has("SortOrder"):
        report.append(f"UIListLayout without SortOrder: {node.path()}")
    if node.cls in GUI:
        if not node.get("Visible"):
            return
        if not node.has("BorderSizePixel"):
            report.append(f"default BorderSizePixel (1): {node.path()}")
        if node.get("BackgroundTransparency") < 1 and not node.has("BackgroundColor3"):
            report.append(f"default gray background: {node.path()}")
        if (node.w <= 0 or node.h <= 0) and node.get("Name") != "Bar" and not (node.get("BackgroundTransparency") == 1 and not visible_guis(node)):
            report.append(f"zero size {node.w:.0f}x{node.h:.0f}: {node.path()}")
        if parent is not None and parent.cls != "ScrollingFrame" and not parent.get("ClipsDescendants") \
                and node.get("Name") not in ("Knob",):
            tol = 1.0
            if node.ax < parent.ax - tol or node.ay < parent.ay - tol or \
                    node.ax + node.w > parent.ax + parent.w + tol or node.ay + node.h > parent.ay + parent.h + tol:
                report.append(
                    f"overflow {node.path()}: child=({node.ax:.0f},{node.ay:.0f},{node.w:.0f},{node.h:.0f}) "
                    f"parent=({parent.ax:.0f},{parent.ay:.0f},{parent.w:.0f},{parent.h:.0f})")
        if node.cls in TEXT and node.get("Text") and node.get("AutomaticSize") == "None":
            pt, pb, pl, pr = padding(node)
            tw, th = text_size(node, node.w - pl - pr)
            if tw > node.w - pl - pr + 0.5 and not node.has("TextTruncate") and not node.get("TextWrapped"):
                report.append(f"text wider than box ({tw:.0f} > {node.w - pl - pr:.0f}): {node.path()} '{node.get('Text')}'")
            if th > node.h - pt - pb + 0.5:
                report.append(f"text taller than box ({th:.0f} > {node.h - pt - pb:.0f}): {node.path()}")
    for k in node.kids:
        lint(k, report, parent_visible, node if node.cls in GUI else parent)


def corner_overlaps(node, report):
    if node.cls not in GUI or not node.get("Visible"):
        return
    radius = corner_radius(node)
    if radius > 0.5:
        corners = [
            ("top-left", node.ax + 0.5, node.ay + 0.5),
            ("top-right", node.ax + node.w - 0.5, node.ay + 0.5),
            ("bottom-left", node.ax + 0.5, node.ay + node.h - 0.5),
            ("bottom-right", node.ax + node.w - 0.5, node.ay + node.h - 0.5),
        ]

        def walk(child):
            if child.cls not in GUI or not child.get("Visible"):
                return
            opaque = child.get("BackgroundTransparency") < 1 and child.w > 0 and child.h > 0
            if opaque:
                child_radius = corner_radius(child)
                for name, px, py in corners:
                    inside = child.ax <= px <= child.ax + child.w and child.ay <= py <= child.ay + child.h
                    if not inside:
                        continue
                    cx = child.ax if "left" in name else child.ax + child.w
                    cy = child.ay if "top" in name else child.ay + child.h
                    ox = node.ax if "left" in name else node.ax + node.w
                    oy = node.ay if "top" in name else node.ay + node.h
                    matches = abs(cx - ox) <= 1 and abs(cy - oy) <= 1 and child_radius >= radius - 0.5
                    if not matches:
                        report.append(f"square corner over rounded {name} corner of {node.path()}: {child.path()}")
            for grandchild in child.kids:
                walk(grandchild)

        for child in node.kids:
            walk(child)


def lucide_icon(name, size, color):
    name = LUCIDE_ALIASES.get(name, name)
    key = (name, size, color)
    if key in _icons:
        return _icons[key]
    path = LUCIDE_DIR / f"{name}.svg"
    if not path.exists():
        _icons[key] = None
        return None
    svg = path.read_text()
    svg = svg.replace("currentColor", "#%02x%02x%02x" % color)
    svg = re.sub(r'width="\d+"', f'width="{size}"', svg, count=1)
    svg = re.sub(r'height="\d+"', f'height="{size}"', svg, count=1)
    png = subprocess.run(["rsvg-convert", "-f", "png"], input=svg.encode(), capture_output=True, check=True).stdout
    _icons[key] = Image.open(io.BytesIO(png)).convert("RGBA")
    return _icons[key]


def background(width, height):
    image = Image.new("RGBA", (width * SS, height * SS))
    d = ImageDraw.Draw(image)
    for row in range(height * SS):
        t = row / (height * SS)
        d.line([(0, row), (width * SS, row)], fill=(int(70 - 30 * t), int(110 - 50 * t), int(150 - 70 * t), 255))
    return image


def render(name, width, height, tree):
    root = Node(tree)
    for k in root.kids:
        if k.cls in GUI:
            do_layout(k, width, height)
            sx, ox, sy, oy = k.get("Position")
            anchor = k.get("AnchorPoint")
            k.x = sx * width + ox - anchor[0] * k.w
            k.y = sy * height + oy - anchor[1] * k.h
            absolute(k, 0, 0)
    canvas = background(width, height)
    for k in sorted(root.kids, key=lambda c: c.get("ZIndex")):
        scaler = k.child("UIScale")
        factor = scaler.get("Scale") if scaler is not None and scaler.has("Scale") else 1
        if factor == 1 or not k.get("Visible"):
            draw(k, canvas, [])
            continue
        ox, oy = k.ax, k.ay
        margin = 4
        absolute(k, margin - k.x, margin - k.y)
        lw, lh = math.ceil(k.w) + margin * 2, math.ceil(k.h) + margin * 2
        layer = Image.new("RGBA", (lw * SS, lh * SS), (0, 0, 0, 0))
        draw(k, layer, [])
        small = layer.resize((max(1, round(lw * SS * factor)), max(1, round(lh * SS * factor))), Image.LANCZOS)
        canvas.alpha_composite(small, (round((ox - margin * factor) * SS), round((oy - margin * factor) * SS)))
        absolute(k, ox - k.x, oy - k.y)
        k.scaled = factor
    report = []
    for k in root.kids:
        lint(k, report)
        corner_overlaps(k, report)
        factor = getattr(k, "scaled", 1)
        if k.cls in GUI and k.get("Visible") and (
                k.ax < -1 or k.ay < -1 or k.ax + k.w * factor > width + 1 or k.ay + k.h * factor > height + 1):
            report.append(f"offscreen {k.path()}: ({k.ax:.0f},{k.ay:.0f},{k.w * factor:.0f},{k.h * factor:.0f}) screen=({width},{height})")
    image = canvas.resize((width, height), Image.LANCZOS).convert("RGB")
    OUT_DIR.mkdir(exist_ok=True)
    image.save(OUT_DIR / f"{name}.png")
    return report


def main():
    subprocess.run([sys.executable, str(ROOT / "build.py")], check=True, stdout=subprocess.DEVNULL)
    bundle = (ROOT / "dist" / "Valeria.lua").read_text(encoding="utf-8")
    mock = (ROOT / "tests" / "mock.lua").read_text(encoding="utf-8")
    script = (ROOT / "tests" / "preview.lua").read_text(encoding="utf-8")
    Path("/tmp/valeria_preview.lua").write_text(f"{mock}\nBUNDLE = [==[\n{bundle}]==]\n{script}", encoding="utf-8")
    result = subprocess.run(["luau", "/tmp/valeria_preview.lua"], capture_output=True, text=True)
    if result.returncode != 0:
        sys.exit(result.stderr or result.stdout)
    lines = result.stdout.splitlines()
    total = 0
    for index, line in enumerate(lines):
        if line.startswith("@@SCENARIO"):
            _, name, width, height = line.split()
            report = render(name, int(width), int(height), json.loads(lines[index + 1]))
            print(f"[{name}] {width}x{height}: {len(report)} warning(s)")
            for item in sorted(set(report)):
                print("  -", item)
            total += len(report)
    print(f"images in {OUT_DIR}")


main()
