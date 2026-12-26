"""Compares one case's measurements with what a title bar does. usage: check.py <platform> <case> <log>"""
import re
import sys

platform, case, log = sys.argv[1:]
text = open(log, encoding="utf-8-sig", errors="replace").read()
results = open(f"results/{platform}-results.txt", encoding="utf-8-sig").read()
measures = {state: (int(darkest), int(gap)) for state, darkest, gap in
            re.findall(rf"MEASURE {platform} case={case} state=(\w+) darkest=(\d+) right-gap=(-?\d+)", results)}
deactivated = f"case={case} DEACTIVATED" in text

if len(measures) != 2:
    print(f"RESULT {platform} case={case} outcome=not-measured")
    sys.exit(1)

change = case.removesuffix("-rtl")
dims = measures["inactive"][0] - measures["active"][0] > 40
outcome = f"{'dims' if dims else 'does-not-dim'} deactivated-event={'yes' if deactivated else 'no'}"
if platform == "windows":
    expected = f"{'does-not-dim' if change == 'set-again' else 'dims'} deactivated-event=yes"
else:
    # Switching to another app raises no Deactivated event on Mac Catalyst, so not even an untouched bar dims
    expected = "does-not-dim deactivated-event=no"

if case.endswith("-rtl"):
    # The bar keeps its margin for the window buttons on the side of the old FlowDirection when it no longer follows changes
    margin_moved = (measures["active"][1] < 60) == (platform != "windows")
    outcome += f" margin={'moved' if margin_moved else 'stayed'}"
    expected += f" margin={'stayed' if change == 'set-again' else 'moved'}"

print(f"RESULT {platform} case={case} outcome=[{outcome}] expected=[{expected}]")
sys.exit(0 if outcome == expected else 1)
