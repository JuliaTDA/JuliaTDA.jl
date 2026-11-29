"""Render captioned 4:5 clips from the same exports as the gallery."""

import base64
import json
import math
from pathlib import Path
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent
WIDTH, HEIGHT, FPS, SECONDS = 1080, 1350, 24, 20
NIGHT, PALE, SOFT = "#231734", "#f8efff", "#d7c3e6"
CYAN, GOLD, RULE = "#b9f9f1", "#f5aa70", "#816b96"
MARGIN, IMAGE_SIZE, IMAGE_Y = 72, 452, 419
MASK_X = WIDTH - MARGIN - IMAGE_SIZE
BAR_LEFT, BAR_RIGHT = MARGIN, WIDTH - MARGIN


def typeface(family, size):
    path = subprocess.check_output(["fc-match", "-f", "%{file}", family], text=True)
    return ImageFont.truetype(path, size)


def read_export(name):
    source = (ROOT / f"{name}-data.js").read_text()
    return json.loads(source.split(f"globalThis.showcaseData.{name} = ", 1)[1].removesuffix(";\n"))


def render_m87():
    result = read_export("m87")
    birth, death = result["birth"], result["death"]
    shape = (result["height"], result["width"])
    brightness = np.frombuffer(base64.b64decode(result["brightness"]), np.uint8).reshape(shape)
    gray = brightness.astype(float)
    lit_pixels = np.rint(np.stack((103 + 0.59 * gray, 58 + 0.62 * gray, 91 + 0.36 * gray), -1))
    lit_pixels = lit_pixels.clip(0, 255).astype(np.uint8)
    raw = Image.open(ROOT / "m87.jpg").convert("RGB")
    photo = raw.resize((IMAGE_SIZE, IMAGE_SIZE), Image.Resampling.BICUBIC)
    headline = typeface("DejaVu Serif", 83)
    regular = typeface("DejaVu Sans", 31)
    bold = typeface("DejaVu Sans:style=Bold", 33)
    small = typeface("DejaVu Sans", 24)
    credit = typeface("DejaVu Sans", 20)

    backdrop = Image.new("RGB", (WIDTH, HEIGHT), NIGHT)
    draw = ImageDraw.Draw(backdrop)
    draw.text((MARGIN, 61), "JuliaTDA", font=bold, fill=PALE)
    draw.line((MARGIN, 119, WIDTH - MARGIN, 119), fill=RULE, width=2)
    draw.text((MARGIN, 156), "O anel de M87*", font=regular, fill=GOLD)
    draw.multiline_text((MARGIN, 206), "Quanto tempo o\nanel persiste?", font=headline, spacing=-2, fill=PALE)
    backdrop.paste(photo, (MARGIN, IMAGE_Y))
    for x in (MARGIN, MASK_X):
        draw.rectangle((x, IMAGE_Y, x + IMAGE_SIZE, IMAGE_Y + IMAGE_SIZE), outline=RULE, width=2)
    draw.text((MARGIN, 885), "Imagem do EHT", font=small, fill=SOFT)
    draw.text((MASK_X, 885), "Pixels que passam pelo limiar", font=small, fill=SOFT)
    draw.text((MARGIN, 956), "Persistência do anel (H₁)", font=bold, fill=PALE)
    draw.line((BAR_LEFT, 1038, BAR_RIGHT, 1038), fill=RULE, width=2)
    draw.text((MARGIN, 1051), "Brilho alto", font=small, fill=SOFT)
    draw.text((BAR_RIGHT, 1051), "Todos os pixels", font=small, fill=SOFT, anchor="ra")
    draw.text((MARGIN, 1252), "EHT Collaboration · CC BY 4.0 · recorte e máscara", font=credit, fill=SOFT)
    draw.text((MARGIN, 1283), "eso.org/public/images/eso1907a/", font=credit, fill=SOFT)

    def x_for(level):
        return round(BAR_LEFT + (255 - level) / 255 * (BAR_RIGHT - BAR_LEFT))

    def mask_point(point):
        x, y = point
        return (MASK_X + x * IMAGE_SIZE / result["width"], IMAGE_Y + y * IMAGE_SIZE / result["height"])

    edges = [[mask_point(a), mask_point(b)] for a, b in result["cycle"]]
    levels = [
        (0, min(255, birth + 95)), (2.5, min(255, birth + 95)),
        (5.5, birth + 1), (6.2, birth - 2), (10, (birth + death) / 2),
        (13, death + 1), (14.3, death), (17, max(0, death - 38)),
        (19, 0), (SECONDS, 0),
    ]

    def frame(t):
        threshold = round(np.interp(t, *zip(*levels)))
        live = death < threshold <= birth
        pixels = np.where((brightness >= threshold)[..., None], lit_pixels, (16, 13, 26))
        mask = Image.fromarray(pixels.astype(np.uint8)).resize(
            (IMAGE_SIZE, IMAGE_SIZE), Image.Resampling.NEAREST
        )
        image = backdrop.copy()
        image.paste(mask, (MASK_X, IMAGE_Y))
        canvas = ImageDraw.Draw(image)
        canvas.rectangle((MASK_X, IMAGE_Y, MASK_X + IMAGE_SIZE, IMAGE_Y + IMAGE_SIZE), outline=RULE, width=2)
        if live:
            for a, b in edges:
                canvas.line((a, b), width=7, fill="#120522")
            for a, b in edges:
                canvas.line((a, b), width=3, fill=CYAN)

        canvas.text((BAR_RIGHT, 958), f"Limiar {threshold} / 255", font=small, fill=GOLD, anchor="ra")
        canvas.rounded_rectangle((x_for(birth), 1033, x_for(death), 1043), 5, fill=CYAN if live else SOFT)
        cursor = x_for(threshold)
        canvas.line((cursor, 1013, cursor, 1047), width=4, fill=GOLD)
        if t >= 17:
            title, caption = "Explore a imagem você também.", "JuliaTDA · documentação interativa"
        elif threshold > birth:
            title, caption = "Só os pixels mais brilhantes aparecem.", "O arco ainda está aberto."
        elif live:
            title, caption = "O arco fecha e nasce um ciclo.", "A barra acesa mostra onde ele persiste."
        else:
            title, caption = "O interior escuro se preenche.", "A barra termina neste limiar."
        canvas.text((MARGIN, 1126), title, font=bold, fill=CYAN)
        canvas.text((MARGIN, 1176), caption, font=regular, fill=PALE)
        return image

    encode("m87-linkedin.mp4", frame, SECONDS)


def render_torus():
    data = read_export("torus")
    row = data["intervals"].index(10)
    col = data["expansions"].index(1.4)
    sample = data["cells"][row][col]
    points = np.array(sample["points"])
    points -= points.mean(axis=0)
    xx, yy = points[:, 0], points[:, 1]
    angle = 0.5 * math.atan2(2 * np.dot(xx, yy), np.dot(xx, xx) - np.dot(yy, yy))
    c, s = math.cos(angle), math.sin(angle)
    rotated = points @ np.array([[c, -s], [s, c]])
    rotated -= (rotated.max(axis=0) + rotated.min(axis=0)) / 2
    scale = min(820 / np.ptp(rotated[:, 0]), 430 / np.ptp(rotated[:, 1]))
    nodes = [tuple(point) for point in rotated * [scale, -scale] + [WIDTH / 2, 667]]
    edges = [[nodes[i - 1] for i in edge] for edge in sample["edges"]]
    faces = [[nodes[i - 1] for i in face] for face in sample["faces"]]
    headline = typeface("DejaVu Serif", 76)
    regular = typeface("DejaVu Sans", 31)
    bold = typeface("DejaVu Sans:style=Bold", 33)
    number = typeface("DejaVu Serif", 112)

    backdrop = Image.new("RGB", (WIDTH, HEIGHT), NIGHT)
    draw = ImageDraw.Draw(backdrop)
    draw.text((MARGIN, 61), "JuliaTDA", font=bold, fill=PALE)
    draw.line((MARGIN, 119, WIDTH - MARGIN, 119), fill=RULE, width=2)
    draw.text((MARGIN, 154), "Mapper num toro triangulado", font=regular, fill=GOLD)
    draw.multiline_text((MARGIN, 210), "O que acontece se\npreenchermos as faces?", font=headline, spacing=0, fill=PALE)
    draw.rounded_rectangle((MARGIN, 435, WIDTH - MARGIN, 933), 6, fill="#1a102a", outline=RULE, width=2)
    draw.text((MARGIN, 1245), "10 intervalos  ·  expansão 1,4", font=regular, fill=SOFT)
    draw.text((MARGIN, 1291), "JuliaTDA · laboratório de Mapper", font=regular, fill=SOFT)

    def frame(t):
        visible = min(len(faces), max(0, int((t - 4) * 4)))
        image = backdrop.copy()
        canvas = ImageDraw.Draw(image)
        for face in faces[:visible]:
            canvas.polygon(face, fill="#7959a2")
        for a, b in edges:
            canvas.line((a, b), width=5, fill="#d9bee9")
        for x, y in nodes:
            canvas.ellipse((x - 9, y - 9, x + 9, y + 9), fill=PALE)
        count = sample["betti"][0] - visible
        canvas.text((MARGIN, 960), str(count), font=number, fill=CYAN)
        canvas.text((235, 1004), "ciclos independentes", font=bold, fill=PALE)
        caption = (
            "Começamos com o grafo de arestas."
            if visible == 0
            else f"Preenchendo faces em que três grupos se cruzam ({visible}/12)."
            if visible < len(faces)
            else "Com 12 faces preenchidas, restam dois ciclos."
        )
        canvas.text((MARGIN, 1130), caption, font=regular, fill=CYAN)
        return image

    encode("torus-linkedin.mp4", frame, 12)


def encode(filename, frame, seconds):
    output = ROOT / filename
    command = [
        "ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pixel_format", "rgb24",
        "-video_size", f"{WIDTH}x{HEIGHT}", "-framerate", str(FPS), "-i", "-",
        "-an", "-c:v", "libx264", "-threads", "4", "-preset", "fast", "-crf", "19",
        "-pix_fmt", "yuv420p", "-movflags", "+faststart", str(output),
    ]
    with subprocess.Popen(command, stdin=subprocess.PIPE) as encoder:
        with encoder.stdin:
            for i in range(FPS * seconds):
                encoder.stdin.write(frame(i / FPS).tobytes())
        if encoder.wait():
            raise RuntimeError("FFmpeg could not encode the clip")


if __name__ == "__main__":
    clips = {"m87": render_m87, "torus": render_torus}
    choice = sys.argv[1] if len(sys.argv) > 1 else "m87"
    if choice not in clips:
        raise SystemExit("Expected m87 or torus")
    clips[choice]()
