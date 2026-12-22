# tools/glow.py: draws addon/GearSwapperPlus/Art/glow.tga, the "trinket ready" glow:
# a bright rounded frame on the button's edge that fades outwards (white, tinted in game).
# The button is the middle 64 of the 128 pixels, so the texture shows at twice its size.
import math
from PIL import Image
N, HALF, R = 128, 32.0, 5.0
img = Image.new("RGBA", (N, N))
px = img.load()
for y in range(N):
    for x in range(N):
        dx = abs(x + 0.5 - N / 2) - (HALF - R)
        dy = abs(y + 0.5 - N / 2) - (HALF - R)
        d = math.hypot(max(dx, 0), max(dy, 0)) + min(max(dx, dy), 0) - R   # > 0: outside the button
        if d < -5:
            a = 0.0
        elif d < -3:
            a = (d + 5) / 2
        elif d < 2.5:
            a = 1.0
        else:
            a = 0.85 * max(0.0, 1 - (d - 2.5) / 24) ** 2
        px[x, y] = (255, 255, 255, round(255 * a))
img.save("../addon/GearSwapperPlus/Art/glow.tga")
