# Seabed boulder: displaced, eroded stone with darker crevices.
import math, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *

def build():
    stone = mat('stone', (0.16, 0.16, 0.15), rough=0.85, var=0.55, var_scale=4, color2=(0.05, 0.06, 0.06), bump=0.5, bump_scale=25)
    r = sphere('rock', (0, 0, 0.35), (0.95, 0.8, 0.6), 48, 24, m=stone)
    displace(r, strength=0.35, size=0.6, kind='CLOUDS', depth=3)
    displace(r, strength=0.08, size=0.15, kind='VORONOI')
    r2 = sphere('rock2', (0.5, 0.35, 0.2), (0.5, 0.45, 0.35), 32, 16, m=stone)
    displace(r2, strength=0.2, size=0.4, kind='CLOUDS')
    return [r, r2]

if __name__ == '__main__':
    out = args()[0]
    reset()
    parts = build()
    os.makedirs(os.path.join(out, 'models'), exist_ok=True)
    export_game(parts, os.path.join(out, 'models', 'rock.glb'), max_faces=1500)
