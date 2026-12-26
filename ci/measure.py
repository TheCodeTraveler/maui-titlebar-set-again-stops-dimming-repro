"""Measures the title in a picture of the window, at the frame the case's log gives.
usage: measure.py <picture> <log> <case>
darkest: the title's darkest pixel (black text is near 0, dimmed text much lighter). right-gap: points from the title to the window's right edge"""
import re
import sys
from PIL import Image

picture_path, log, case = sys.argv[1:]
x, y, width, height, window = map(int, re.findall(
    rf"case={case} TITLE x=(\d+) y=(\d+) width=(\d+) height=(\d+) window=(\d+)",
    open(log, encoding="utf-8-sig", errors="replace").read())[-1])
picture = Image.open(picture_path).convert("L")
scale = picture.width / window
title = picture.crop((int(x * scale), int(y * scale), int((x + width) * scale), int((y + height) * scale)))
print(f"darkest={title.getextrema()[0]} right-gap={window - x - width}")
