# The Tidewarden diver: brass helmet, canvas suit, lead boots, air tanks, trident.
import math, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *

def build(look=None):
    L = look or {}
    brass = mat('brass', L.get('metal', (0.78, 0.52, 0.2)), metal=1.0, rough=0.32, var=0.35, var_scale=9,
                color2=(0.42, 0.27, 0.1), bump=0.15, bump_scale=60)
    brass_dark = mat('brass_dark', (0.45, 0.3, 0.13), metal=1.0, rough=0.45, var=0.3, bump=0.2)
    copper = mat('copper', (0.72, 0.36, 0.2), metal=1.0, rough=0.35, var=0.3, var_scale=8)
    suit = mat('suit', L.get('suit', (0.09, 0.36, 0.42)), rough=0.85, var=0.25, var_scale=14, bump=0.5, bump_scale=140)
    suit_dark = mat('suit_dark', (0.05, 0.2, 0.24), rough=0.85, var=0.2, bump=0.5, bump_scale=140)
    leather = mat('leather', (0.24, 0.12, 0.06), rough=0.6, var=0.35, var_scale=20, bump=0.35, bump_scale=90)
    rubber = mat('rubber', (0.06, 0.07, 0.08), rough=0.55, var=0.2)
    iron = mat('iron', (0.2, 0.22, 0.24), metal=0.9, rough=0.55, var=0.4, var_scale=6, bump=0.3)
    glass = mat('glass', (0.6, 0.95, 1.0), rough=0.02, transmission=0.9, ior=1.5, emit=(0.2, 0.9, 1.0), emit_str=0.6)
    glow = mat('glow', (0.3, 0.95, 1.0), emit=(0.35, 0.95, 1.0), emit_str=9.0)
    fin_m = mat('fin', L.get('fin', (0.07, 0.3, 0.36)), rough=0.45, var=0.3, coat=0.5)

    parts = []
    # ---------- helmet ----------
    hz = 1.43
    helm = sphere('helmet', (0, 0, hz), (0.36, 0.35, 0.37), 48, 24, m=brass)
    parts.append(helm)
    # front porthole ring, glass, inner glow and guard cage
    fy = -0.335
    ring = torus('port_front', (0, fy, hz - 0.01), R=0.165, r=0.038, rot=(math.radians(90), 0, 0), m=brass_dark)
    gl = sphere('glass_front', (0, fy + 0.02, hz - 0.01), (0.16, 0.06, 0.16), 32, 16, m=glass)
    inner = sphere('lamp', (0, fy + 0.09, hz - 0.01), (0.12, 0.05, 0.12), 24, 12, m=glow)
    parts += [ring, gl, inner]
    for x in (-0.06, 0.06):
        parts.append(cyl('cage_v', (x, fy - 0.035, hz - 0.01), r=0.012, depth=0.33, seg=10, m=brass_dark))
    parts.append(cyl('cage_h', (0, fy - 0.04, hz - 0.01), r=0.012, depth=0.33, seg=10,
                     rot=(0, math.radians(90), 0), m=brass_dark))
    for x in (-0.06, 0.06):
        for z in (0.15, -0.15):
            parts.append(sphere('cage_bolt', (x, fy - 0.03, hz - 0.01 + z * 0.98), 0.02, 12, 8, m=brass_dark))
    # side portholes
    for sx in (-1, 1):
        x = sx * 0.33
        parts.append(torus('port_side', (x, -0.03, hz + 0.02), R=0.1, r=0.028, rot=(0, math.radians(90), 0), m=brass_dark))
        parts.append(sphere('glass_side', (x + sx * 0.01, -0.03, hz + 0.02), (0.05, 0.095, 0.095), 24, 12, m=glass))
        parts.append(sphere('lamp_side', (x - sx * 0.03, -0.03, hz + 0.02), (0.03, 0.07, 0.07), 16, 8, m=glow))
    # top valve and crest fin
    parts.append(cyl('valve', (0, 0.05, hz + 0.37), r=0.05, depth=0.08, seg=20, m=brass_dark))
    parts.append(torus('valve_wheel', (0, 0.05, hz + 0.42), R=0.06, r=0.014, m=copper))
    crest_pts = [(0, -0.22, hz + 0.3), (0, -0.05, hz + 0.39), (0, 0.15, hz + 0.36), (0, 0.3, hz + 0.24)]
    crest = tube('crest', crest_pts, [(0.012, 0.03), (0.014, 0.07), (0.012, 0.06), (0.01, 0.02)], m=copper, subd=2)
    parts.append(crest)
    # helmet seam band
    parts.append(torus('helm_band', (0, 0, hz - 0.17), R=0.315, r=0.025, m=brass_dark))
    # ---------- breastplate (corselet) with collar bolts ----------
    plate = sphere('corselet', (0, 0, 1.13), (0.5, 0.42, 0.2), 48, 24, m=brass)
    parts.append(plate)
    parts.append(torus('collar', (0, 0, 1.2), R=0.3, r=0.04, m=brass_dark))
    for i in range(12):
        a = 2 * math.pi * i / 12
        parts.append(sphere('bolt', (math.cos(a) * 0.43, math.sin(a) * 0.36, 1.12 + 0.03), 0.028, 12, 8, m=brass_dark))
    # chest emblem: wave crest plate
    parts.append(sphere('emblem', (0, -0.37, 1.07), (0.07, 0.02, 0.06), 20, 10, m=copper))
    # ---------- torso ----------
    torso = tube('torso', [(0, 0, 0.6), (0, 0, 0.82), (0, 0, 1.06)],
                 [(0.29, 0.24), (0.31, 0.26), (0.34, 0.28)], m=suit, subd=2)
    parts.append(torso)
    belt = torus('belt', (0, 0, 0.7), R=0.3, r=0.045, m=leather)
    belt.scale = (1.0, 0.84, 1.4)
    parts.append(belt)
    parts.append(box('buckle', (0, -0.29, 0.7), (0.12, 0.04, 0.09), bevel=0.012, m=brass))
    # pouches on belt
    for sx in (-1, 1):
        parts.append(box('pouch', (sx * 0.22, -0.18, 0.64), (0.1, 0.07, 0.12), rot=(0, 0, sx * -0.6), bevel=0.02, m=leather))
    # ---------- arms ----------
    for sx in (-1, 1):
        arm = tube('arm', [(sx * 0.34, 0, 1.04), (sx * 0.49, -0.02, 0.8), (sx * 0.52, -0.1, 0.57)],
                   [0.12, 0.1, 0.085], m=suit, subd=2)
        parts.append(arm)
        parts.append(sphere('shoulder', (sx * 0.37, 0, 1.06), (0.16, 0.15, 0.12), 24, 12, rot=(0, sx * 0.5, 0), m=brass))
        parts.append(torus('cuff', (sx * 0.52, -0.1, 0.6), R=0.085, r=0.025, rot=(0.2, sx * 0.15, 0), m=brass_dark))
        glove = sphere('glove', (sx * 0.53, -0.12, 0.5), (0.085, 0.08, 0.1), 20, 10, m=leather)
        parts.append(glove)
        parts.append(sphere('thumb', (sx * 0.49, -0.18, 0.53), (0.03, 0.03, 0.05), 12, 8, m=leather))
    # ---------- legs ----------
    for sx in (-1, 1):
        leg = tube('leg', [(sx * 0.14, 0, 0.62), (sx * 0.16, -0.03, 0.35), (sx * 0.17, 0, 0.14)],
                   [0.14, 0.12, 0.105], m=suit, subd=2)
        parts.append(leg)
        parts.append(sphere('kneepad', (sx * 0.16, -0.11, 0.36), (0.09, 0.05, 0.09), 20, 10, m=leather))
        boot = box('boot', (sx * 0.17, -0.04, 0.08), (0.22, 0.32, 0.17), bevel=0.05, seg=3, m=iron)
        parts.append(boot)
        parts.append(box('sole', (sx * 0.17, -0.04, 0.012), (0.24, 0.34, 0.03), bevel=0.01, m=brass_dark))
        parts.append(torus('boot_strap', (sx * 0.17, -0.02, 0.16), R=0.1, r=0.018, m=leather))
        # rubber fin off the toe
        fin = tube('fin', [(sx * 0.17, -0.18, 0.04), (sx * 0.17, -0.34, 0.03), (sx * 0.17, -0.48, 0.025)],
                   [(0.1, 0.02), (0.13, 0.015), (0.15, 0.008)], m=fin_m, subd=2)
        parts.append(fin)
    # ---------- air tanks and hose ----------
    for sx in (-1, 1):
        parts.append(cyl('tank', (sx * 0.12, 0.33, 0.88), r=0.115, depth=0.5, seg=28, m=copper))
        parts.append(sphere('tank_top', (sx * 0.12, 0.33, 1.13), (0.115, 0.115, 0.07), 28, 10, m=copper))
        parts.append(sphere('tank_bot', (sx * 0.12, 0.33, 0.63), (0.115, 0.115, 0.06), 28, 10, m=copper))
        parts.append(torus('tank_band', (sx * 0.12, 0.33, 0.78), R=0.118, r=0.014, m=leather))
        parts.append(torus('tank_band', (sx * 0.12, 0.33, 0.99), R=0.118, r=0.014, m=leather))
    parts.append(cyl('tank_valve', (0, 0.33, 1.19), r=0.03, depth=0.1, seg=12, rot=(0, math.radians(90), 0), m=brass_dark))
    hose = tube('hose', [(0.1, 0.36, 1.2), (0.22, 0.38, 1.38), (0.28, 0.2, 1.5), (0.3, 0.02, 1.44)],
                [0.03, 0.033, 0.033, 0.03], m=rubber, subd=2)
    parts.append(hose)
    for t in (0.25, 0.5, 0.75):
        pass
    # ---------- trident in right hand ----------
    gold = mat('trident', L.get('weapon', (0.85, 0.66, 0.28)), metal=1.0, rough=0.25, var=0.2)
    wood = mat('shaft', (0.2, 0.12, 0.07), rough=0.7, var=0.4, var_scale=30, bump=0.3, bump_scale=200)
    hx, hy = 0.53, -0.12
    parts.append(cyl('shaft', (hx, hy, 0.75), r=0.03, depth=1.55, seg=14, m=wood))
    parts.append(cyl('collar_t', (hx, hy, 1.5), r=0.045, depth=0.08, seg=16, m=gold))
    parts.append(tube('tine_c', [(hx, hy, 1.52), (hx, hy, 1.78), (hx, hy, 1.9)], [0.022, 0.018, 0.004], m=gold, subd=1))
    for sx in (-1, 1):
        parts.append(tube('tine', [(hx, hy, 1.52), (hx + sx * 0.12, hy, 1.58), (hx + sx * 0.13, hy, 1.74), (hx + sx * 0.12, hy, 1.82)],
                          [0.02, 0.018, 0.015, 0.003], m=gold, subd=1))
    # barbs
    parts.append(sphere('pommel', (hx, hy, -0.02), 0.045, 16, 8, m=gold))
    return parts

if __name__ == '__main__':
    import sys
    out = args()[0]
    reset()
    parts = build()
    studio(target=(0, 0, 0.9), dist=4.2)
    import os
    os.makedirs(out, exist_ok=True)
    shoot(os.path.join(out, 'diver_front.png'), yaw=-28, pitch=12)
    shoot(os.path.join(out, 'diver_back.png'), yaw=150, pitch=15)
    shoot(os.path.join(out, 'diver_game.png'), yaw=-15, pitch=52, dist=5.0)
