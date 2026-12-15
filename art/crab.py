# Reef crab: knobbly carapace, big pincers, jointed legs, eye stalks.
import math, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *

def build(shell=(0.78, 0.2, 0.07), under=(0.95, 0.75, 0.55), tip=(0.12, 0.05, 0.05)):
    sh = mat('crab_shell', shell, rough=0.35, coat=0.6, var=0.45, var_scale=7, color2=(shell[0] * 0.45, shell[1] * 0.3, shell[2] * 0.4), bump=0.25, bump_scale=40, sss=0.1)
    un = mat('crab_under', under, rough=0.5, var=0.3, var_scale=10, sss=0.2)
    tp = mat('crab_tip', tip, rough=0.25, coat=0.6)
    eye = mat('crab_eye', (0.01, 0.01, 0.012), rough=0.05, coat=1.0)
    parts = []
    z0 = 0.42
    # carapace: domed oval with knobs, rim and front notches
    body = sphere('carapace', (0, 0, z0), (0.6, 0.46, 0.24), 48, 24, m=sh)
    displace(body, strength=0.04, size=0.12, kind='VORONOI')
    subd(body, 1)
    parts.append(body)
    belly = sphere('belly', (0, 0.0, z0 - 0.08), (0.5, 0.38, 0.14), 40, 20, m=un)
    parts.append(belly)
    # rim spikes along the front edge
    for i in range(7):
        a = math.radians(-150 + i * 20)
        x, y = math.cos(a) * 0.58, math.sin(a) * 0.44
        if y > -0.05:
            continue
        sp = tube('spike', [(x, y, z0), (x * 1.12, y * 1.12, z0 + 0.03)], [0.045, 0.006], m=sh, subd=1)
        parts.append(sp)
    # top knobs
    for (x, y) in [(-0.2, -0.1), (0.2, -0.1), (0, 0.08), (-0.3, 0.12), (0.3, 0.12), (0, -0.22)]:
        parts.append(sphere('knob', (x, y, z0 + 0.2), (0.07, 0.06, 0.05), 16, 8, m=sh))
    # eye stalks
    for sx in (-1, 1):
        parts.append(tube('stalk', [(sx * 0.12, -0.36, z0 + 0.08), (sx * 0.15, -0.42, z0 + 0.22)], [0.035, 0.028], m=un, subd=1))
        parts.append(sphere('eye', (sx * 0.15, -0.43, z0 + 0.25), 0.05, 20, 10, m=eye))
        parts.append(sphere('eye_hl', (sx * 0.15 - 0.015, -0.47, z0 + 0.27), 0.012, 8, 6,
                            m=mat('eye_spec', (1, 1, 1), emit=(1, 1, 1), emit_str=3)))
    # mouth plates
    parts.append(box('mouth', (0, -0.42, z0 - 0.02), (0.18, 0.05, 0.1), bevel=0.02, m=un))
    # pincers
    for sx in (-1, 1):
        arm = tube('arm', [(sx * 0.4, -0.25, z0), (sx * 0.62, -0.42, z0 + 0.05), (sx * 0.58, -0.68, z0 + 0.12)],
                   [0.08, 0.075, 0.08], m=sh, subd=2)
        parts.append(arm)
        palm = sphere('palm', (sx * 0.55, -0.82, z0 + 0.15), (0.17, 0.22, 0.14), 32, 16, rot=(0.2, 0, sx * 0.25), m=sh)
        displace(palm, strength=0.02, size=0.08, kind='VORONOI')
        parts.append(palm)
        fixed = tube('claw_fixed', [(sx * 0.6, -0.98, z0 + 0.12), (sx * 0.62, -1.14, z0 + 0.1), (sx * 0.56, -1.26, z0 + 0.09)],
                     [(0.07, 0.06), (0.05, 0.045), (0.01, 0.01)], m=sh, subd=2)
        mov = tube('claw_move', [(sx * 0.48, -0.96, z0 + 0.22), (sx * 0.46, -1.1, z0 + 0.25), (sx * 0.52, -1.22, z0 + 0.2)],
                   [(0.06, 0.05), (0.045, 0.04), (0.01, 0.01)], m=sh, subd=2)
        parts += [fixed, mov]
        parts.append(sphere('claw_tip', (sx * 0.56, -1.25, z0 + 0.09), 0.025, 10, 6, m=tp))
        parts.append(sphere('claw_tip2', (sx * 0.52, -1.21, z0 + 0.2), 0.022, 10, 6, m=tp))
        # teeth along the fixed finger
        for t in range(3):
            parts.append(sphere('tooth', (sx * (0.58 - t * 0.005), -1.02 - t * 0.07, z0 + 0.17), 0.022, 8, 6, m=un))
    # walking legs: 3 per side, three segments each
    for sx in (-1, 1):
        for i, oy in enumerate((-0.12, 0.08, 0.26)):
            a = math.radians(-20 + i * 25)
            bx = sx * 0.5
            k1 = (sx * (0.85 + 0.03 * i), oy + 0.05 * i, z0 + 0.22)
            k2 = (sx * (1.08 + 0.02 * i), oy + 0.08 * i + 0.03, z0 - 0.12)
            tipp = (sx * (1.16 + 0.02 * i), oy + 0.1 * i + 0.05, 0.02)
            leg = tube('leg', [(bx, oy, z0 - 0.02), k1, k2, tipp], [0.06, 0.05, 0.038, 0.008], m=sh, subd=2)
            parts.append(leg)
            parts.append(sphere('leg_tip', tipp, 0.016, 8, 6, m=tp))
    return parts

if __name__ == '__main__':
    import os
    out = args()[0]
    reset()
    build()
    studio(target=(0, -0.3, 0.35), dist=4.0)
    os.makedirs(out, exist_ok=True)
    shoot(os.path.join(out, 'crab_front.png'), yaw=-30, pitch=22)
    shoot(os.path.join(out, 'crab_game.png'), yaw=-15, pitch=52, dist=4.6)
