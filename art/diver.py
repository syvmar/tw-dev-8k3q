# The Tidewarden diver, realistic proportions: worn brass helmet on a breastplate,
# rubberized canvas suit with folds, weighted belt, lead boots, twin tanks, trident.
import math, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *

def build(look=None):
    L = look or {}
    brass = mat('brass', L.get('metal', (0.62, 0.42, 0.17)), metal=1.0, rough=0.42, var=0.55, var_scale=5,
                color2=(0.16, 0.17, 0.09), bump=0.06, bump_scale=55)
    brass_dark = mat('brass_dark', (0.3, 0.2, 0.09), metal=1.0, rough=0.55, var=0.5, var_scale=9,
                     color2=(0.08, 0.09, 0.05), bump=0.15, bump_scale=70)
    copper = mat('copper', (0.42, 0.2, 0.11), metal=1.0, rough=0.5, var=0.55, var_scale=6,
                 color2=(0.1, 0.18, 0.14), bump=0.1, bump_scale=50)
    leather = mat('leather', (0.05, 0.028, 0.016), rough=0.65, var=0.4, var_scale=18, bump=0.4, bump_scale=120)
    rubber = mat('rubber', (0.025, 0.027, 0.03), rough=0.5, var=0.25, bump=0.2, bump_scale=80, coat=0.2)
    lead = mat('lead', (0.08, 0.085, 0.09), metal=0.7, rough=0.6, var=0.45, var_scale=7, bump=0.35, bump_scale=60)
    glass = mat('glass', (0.6, 0.9, 1.0), rough=0.02, transmission=0.9, ior=1.5, emit=(0.2, 0.85, 1.0), emit_str=0.35)
    glow = mat('glow', (0.3, 0.95, 1.0), emit=(0.35, 0.9, 1.0), emit_str=6.0)
    canvas = L.get('suit', (0.05, 0.065, 0.068))
    lea = (0.05, 0.028, 0.016)
    parts = []

    # ---------- helmet (about 46 cm wide) ----------
    hz = 1.63
    parts.append(sphere('helmet', (0, 0.0, hz), (0.205, 0.2, 0.215), 64, 32, m=brass))
    parts.append(torus('helm_neck', (0, 0, hz - 0.15), R=0.17, r=0.022, m=brass_dark))
    # front port: thick ring, glass, cage
    fy = -0.19
    parts.append(torus('port_front', (0, fy, hz - 0.005), R=0.085, r=0.02, rot=(math.radians(90), 0, 0), m=brass_dark))
    parts.append(sphere('glass_front', (0, fy + 0.012, hz - 0.005), (0.082, 0.03, 0.082), 32, 16, m=glass))
    parts.append(sphere('lamp', (0, fy + 0.06, hz - 0.005), (0.06, 0.03, 0.06), 24, 12, m=glow))
    for x in (-0.03, 0.03):
        parts.append(cyl('cage_v', (x, fy - 0.022, hz - 0.005), r=0.0065, depth=0.17, seg=10, m=brass_dark))
    parts.append(cyl('cage_h', (0, fy - 0.024, hz - 0.005), r=0.0065, depth=0.17, seg=10, rot=(0, math.radians(90), 0), m=brass_dark))
    for i in range(8):
        a = 2 * math.pi * i / 8
        parts.append(sphere('port_bolt', (math.cos(a) * 0.098, fy + 0.006, hz - 0.005 + math.sin(a) * 0.098), 0.009, 10, 6, m=brass_dark))
    # side ports
    for sx in (-1, 1):
        x = sx * 0.19
        parts.append(torus('port_side', (x, -0.02, hz + 0.01), R=0.055, r=0.016, rot=(0, math.radians(90), 0), m=brass_dark))
        parts.append(sphere('glass_side', (x + sx * 0.006, -0.02, hz + 0.01), (0.025, 0.052, 0.052), 24, 12, m=glass))
        parts.append(sphere('lamp_side', (x - sx * 0.02, -0.02, hz + 0.01), (0.02, 0.04, 0.04), 16, 8, m=glow))
    # top port and air fittings
    parts.append(torus('port_top', (0, -0.1, hz + 0.17), R=0.045, r=0.013, rot=(math.radians(35), 0, 0), m=brass_dark))
    parts.append(sphere('glass_top', (0, -0.1, hz + 0.17), (0.042, 0.042, 0.02), 16, 8, rot=(math.radians(35), 0, 0), m=glass))
    parts.append(cyl('air_in', (0.1, 0.14, hz + 0.04), r=0.025, depth=0.07, seg=14, rot=(math.radians(60), 0, 0), m=brass_dark))
    parts.append(cyl('exhaust', (-0.12, 0.12, hz + 0.02), r=0.02, depth=0.06, seg=14, rot=(math.radians(60), 0, 0), m=brass_dark))
    parts.append(torus('valve_wheel', (-0.13, 0.15, hz + 0.05), R=0.025, r=0.006, rot=(math.radians(60), 0, 0), m=copper))
    # ---------- breastplate over the shoulders ----------
    parts.append(sphere('corselet', (0, 0.0, 1.45), (0.26, 0.2, 0.11), 64, 32, m=brass))
    parts.append(torus('collar', (0, 0, 1.52), R=0.16, r=0.02, m=brass_dark))
    for i in range(12):
        a = 2 * math.pi * i / 12
        parts.append(sphere('bolt', (math.cos(a) * 0.235, math.sin(a) * 0.17, 1.47 + 0.03), 0.011, 10, 6, m=brass_dark))
    for sx in (-1, 1):
        parts.append(box('strap_plate', (sx * 0.13, -0.17, 1.44), (0.07, 0.03, 0.06), bevel=0.01, m=brass_dark))
    # ---------- suit (fused): torso, arms, hands, legs ----------
    g = []
    g.append(paint(tube('torso', [(0, 0, 0.92), (0, -0.005, 1.08), (0, 0, 1.26), (0, 0, 1.42)],
                        [(0.165, 0.12), (0.17, 0.125), (0.185, 0.135), (0.2, 0.14)], subd=2), canvas))
    # arms: right hand forward holding the trident, left relaxed
    arms = {1: [(0.21, 0, 1.4), (0.29, -0.02, 1.2), (0.31, -0.12, 1.04), (0.3, -0.2, 0.97)],
            -1: [(-0.21, 0, 1.4), (-0.3, 0.01, 1.18), (-0.33, -0.03, 0.97), (-0.33, -0.05, 0.86)]}
    for sx, pts in arms.items():
        g.append(paint(tube('arm', pts, [0.082, 0.074, 0.064, 0.055], subd=2), canvas))
        # sleeve folds near elbow and wrist
        for k in range(4):
            t = 0.35 + k * 0.15
            i = int(t * (len(pts) - 1))
            f = t * (len(pts) - 1) - i
            p = [pts[i][j] + (pts[i + 1][j] - pts[i][j]) * f for j in range(3)]
            g.append(paint(torus('fold', tuple(p), R=0.07 - k * 0.004, r=0.012, rot=(0.25 + k * 0.1, sx * 0.35, k * 0.4)), canvas))
        # glove with fingers
        w = pts[-1]
        hand_c = (w[0], w[1] - 0.03, w[2] - 0.06) if sx == 1 else (w[0], w[1], w[2] - 0.07)
        g.append(paint(sphere('palm', hand_c, (0.04, 0.045, 0.055), 24, 12), lea))
        for f in range(4):
            if sx == 1:
                fz = hand_c[2] + 0.03 - f * 0.022
                fp = [(hand_c[0] + 0.03, hand_c[1] - 0.01, fz), (hand_c[0] + 0.035, hand_c[1] - 0.06, fz),
                      (hand_c[0] - 0.005, hand_c[1] - 0.075, fz - 0.005)]
            else:
                fx = hand_c[0] + 0.018 - f * 0.014
                fp = [(fx, hand_c[1] - 0.02, hand_c[2] - 0.04), (fx - 0.004, hand_c[1] - 0.035, hand_c[2] - 0.085),
                      (fx - 0.008, hand_c[1] - 0.02, hand_c[2] - 0.115)]
            g.append(paint(tube('finger', fp, [0.014, 0.013, 0.01], subd=1), lea))
        th = [(hand_c[0] - sx * 0.02, hand_c[1] - 0.03, hand_c[2] + 0.02), (hand_c[0] - sx * 0.01, hand_c[1] - 0.07, hand_c[2] + 0.0)]
        g.append(paint(tube('thumb', th, [0.016, 0.012], subd=1), lea))
        g.append(paint(torus('gauntlet', (w[0], w[1] - 0.01, w[2] + 0.02), R=0.052, r=0.016, rot=(0.3, sx * 0.2, 0)), lea))
    # legs, slightly baggy, one foot forward
    legs = {1: [(0.1, 0.0, 0.94), (0.11, -0.03, 0.72), (0.115, -0.05, 0.5), (0.12, -0.02, 0.3), (0.12, -0.02, 0.16)],
            -1: [(-0.1, 0.0, 0.94), (-0.11, 0.02, 0.72), (-0.115, 0.03, 0.5), (-0.12, 0.06, 0.3), (-0.12, 0.07, 0.16)]}
    for sx, pts in legs.items():
        g.append(paint(tube('leg', pts, [0.115, 0.104, 0.092, 0.086, 0.078], subd=2), canvas))
        for k, zz in enumerate((0.84, 0.62, 0.4, 0.26)):
            y = pts[k + 1][1]
            g.append(paint(torus('fold', (sx * 0.112, y, zz), R=0.1 - k * 0.006, r=0.013, rot=(0.12 * (k % 2 * 2 - 1), 0.1 * sx, k)), canvas))
        g.append(paint(sphere('kneepad', (sx * 0.115, pts[2][1] - 0.065, 0.52), (0.06, 0.03, 0.065), 20, 10), lea))
    # crotch / hip fill
    g.append(paint(sphere('hips', (0, 0, 0.93), (0.17, 0.12, 0.1), 32, 16), canvas))
    suit = fuse(g, 'suit', voxel=0.0055, smooth_iter=3, subd_lv=1)
    displace(suit, strength=0.0016, size=0.03, kind='CLOUDS', depth=3)
    set_mat(suit, creature_mat('canvas', rough=0.72, coat=0.12, var=0.45, var_scale=6, bump=0.22, bump_scale=420))
    parts.append(suit)
    # ---------- belt with lead weights ----------
    belt = torus('belt', (0, 0, 0.98), R=0.17, r=0.026, m=leather)
    belt.scale = (1.0, 0.76, 1.5)
    parts.append(belt)
    parts.append(box('buckle', (0, -0.135, 0.98), (0.07, 0.02, 0.055), bevel=0.006, m=brass))
    for i, a in enumerate((-50, -25, 25, 50, 150, 180, 210)):
        r = math.radians(a - 90)
        parts.append(box('weight', (math.cos(r) * 0.18, math.sin(r) * 0.14, 0.97), (0.06, 0.035, 0.08),
                         rot=(0, 0, r + math.pi / 2), bevel=0.008, m=lead))
    # knife on the hip
    parts.append(box('knife_sheath', (-0.19, -0.04, 0.86), (0.035, 0.03, 0.18), rot=(0, 0.12, 0), bevel=0.01, m=leather))
    parts.append(cyl('knife_grip', (-0.2, -0.04, 0.99), r=0.016, depth=0.08, seg=12, m=brass_dark))
    # ---------- lead boots ----------
    for sx, foot_y in ((1, -0.03), (-1, 0.07)):
        bt = [paint(box('boot', (sx * 0.12, foot_y - 0.04, 0.075), (0.13, 0.3, 0.12), bevel=0.04, seg=3), (0.1, 0.1, 0.1)),
              paint(sphere('toe', (sx * 0.12, foot_y - 0.16, 0.07), (0.068, 0.07, 0.06), 24, 12), (0.1, 0.1, 0.1)),
              paint(tube('shin', [(sx * 0.12, foot_y + 0.02, 0.1), (sx * 0.12, foot_y + 0.01, 0.22)], [0.075, 0.07], subd=2), (0.1, 0.1, 0.1))]
        boot = fuse(bt, 'boot', voxel=0.006, smooth_iter=2, subd_lv=1)
        set_mat(boot, leather)
        parts.append(boot)
        parts.append(box('sole', (sx * 0.12, foot_y - 0.045, 0.012), (0.145, 0.33, 0.026), bevel=0.008, m=lead))
        parts.append(sphere('toecap', (sx * 0.12, foot_y - 0.185, 0.07), (0.06, 0.04, 0.05), 20, 10, m=brass))
        for zz in (0.15, 0.2):
            parts.append(torus('boot_strap', (sx * 0.12, foot_y + 0.01, zz), R=0.075, r=0.008, m=leather))
        # long fin blade off the toe
        parts.append(tube('fin', [(sx * 0.12, foot_y - 0.2, 0.03), (sx * 0.12, foot_y - 0.32, 0.03), (sx * 0.12, foot_y - 0.43, 0.045)],
                          [(0.065, 0.008), (0.085, 0.006), (0.095, 0.003)], m=rubber, subd=2))
    # ---------- twin tanks and hose ----------
    for sx in (-1, 1):
        parts.append(cyl('tank', (sx * 0.075, 0.2, 1.18), r=0.07, depth=0.46, seg=32, m=copper))
        parts.append(sphere('tank_top', (sx * 0.075, 0.2, 1.41), (0.07, 0.07, 0.04), 32, 10, m=copper))
        parts.append(sphere('tank_bot', (sx * 0.075, 0.2, 0.95), (0.07, 0.07, 0.035), 32, 10, m=copper))
        for zz in (1.06, 1.3):
            parts.append(torus('tank_band', (sx * 0.075, 0.2, zz), R=0.072, r=0.008, m=leather))
    parts.append(cyl('manifold', (0, 0.2, 1.46), r=0.016, depth=0.17, seg=12, rot=(0, math.radians(90), 0), m=brass_dark))
    parts.append(tube('hose', [(0.04, 0.22, 1.47), (0.1, 0.24, 1.58), (0.12, 0.18, 1.67), (0.1, 0.15, hz + 0.06)],
                      [0.016, 0.018, 0.018, 0.016], m=rubber, subd=2))
    # ---------- trident in the right hand ----------
    gold = mat('trident', L.get('weapon', (0.55, 0.4, 0.17)), metal=1.0, rough=0.38, var=0.4, color2=(0.18, 0.13, 0.06), bump=0.08)
    wood = mat('shaft', (0.05, 0.03, 0.017), rough=0.65, var=0.4, var_scale=30, bump=0.35, bump_scale=220)
    hx, hy = 0.305, -0.27
    zc = 0.92
    parts.append(cyl('shaft', (hx, hy, zc + 0.1), r=0.016, depth=1.75, seg=14, m=wood))
    top = zc + 0.98
    parts.append(cyl('collar_t', (hx, hy, top), r=0.024, depth=0.05, seg=16, m=gold))
    parts.append(tube('tine_c', [(hx, hy, top + 0.02), (hx, hy, top + 0.2), (hx, hy, top + 0.3)], [0.012, 0.01, 0.002], m=gold, subd=1))
    for sx in (-1, 1):
        parts.append(tube('tine', [(hx, hy, top + 0.02), (hx + sx * 0.07, hy, top + 0.06), (hx + sx * 0.08, hy, top + 0.19), (hx + sx * 0.075, hy, top + 0.25)],
                          [0.011, 0.01, 0.008, 0.002], m=gold, subd=1))
        parts.append(tube('barb', [(hx + sx * 0.08, hy, top + 0.17), (hx + sx * 0.06, hy, top + 0.14)], [0.006, 0.002], m=gold, subd=1))
    parts.append(sphere('pommel', (hx, hy, zc - 0.78), 0.022, 16, 8, m=gold))
    return parts

from rig import *

HEAD = ('helmet', 'helm_neck', 'port_', 'glass_', 'lamp', 'cage_', 'air_in', 'exhaust', 'valve_wheel')
CHEST = ('corselet', 'collar', 'bolt', 'strap_plate', 'tank', 'manifold', 'hose')
HIPS = ('belt', 'buckle', 'weight', 'knife')
BOOT = ('boot', 'sole', 'toecap')
TRIDENT = ('shaft', 'collar_t', 'tine', 'barb', 'pommel')

def side(o):
    xs = [v.co.x for v in o.data.vertices] if o.type == 'MESH' else [0]
    return '.R' if sum(xs) / max(1, len(xs)) + o.location.x > 0 else '.L'

def tag(parts):
    for o in parts:
        n = o.name.split('.')[0]
        if n == 'suit':
            limit(o, ['hips', 'spine', 'upperarm.R', 'forearm.R', 'hand.R', 'upperarm.L', 'forearm.L', 'hand.L',
                      'thigh.R', 'shin.R', 'thigh.L', 'shin.L'])
        elif n.startswith('port_bolt') or n.startswith(HEAD):
            bind(o, 'head')
        elif n.startswith(TRIDENT):
            bind(o, 'hand.R')
        elif n.startswith(CHEST):
            bind(o, 'spine')
        elif n.startswith(HIPS):
            bind(o, 'hips')
        elif n.startswith(BOOT):
            bind(o, 'shin' + side(o))
        elif n.startswith('fin'):
            bind(o, 'foot' + side(o))

BONES = [
    bone('hips', (0, 0, 0.9), (0, 0, 1.08), rad=0.12),
    bone('spine', (0, 0, 1.08), (0, 0, 1.44), 'hips', rad=0.14),
    bone('head', (0, 0, 1.47), (0, 0, 1.85), 'spine', rad=0.1),
    bone('upperarm.R', (0.21, 0, 1.4), (0.295, -0.04, 1.15), 'spine', rad=0.04),
    bone('forearm.R', (0.295, -0.04, 1.15), (0.3, -0.2, 0.97), 'upperarm.R', rad=0.035),
    bone('hand.R', (0.3, -0.2, 0.97), (0.3, -0.26, 0.86), 'forearm.R', rad=0.02),
    bone('upperarm.L', (-0.21, 0, 1.4), (-0.31, 0.015, 1.13), 'spine', rad=0.04),
    bone('forearm.L', (-0.31, 0.015, 1.13), (-0.33, -0.05, 0.86), 'upperarm.L', rad=0.035),
    bone('hand.L', (-0.33, -0.05, 0.86), (-0.33, -0.06, 0.74), 'forearm.L', rad=0.02),
    bone('thigh.R', (0.1, 0, 0.92), (0.115, -0.05, 0.5), 'hips', rad=0.05),
    bone('shin.R', (0.115, -0.05, 0.5), (0.12, -0.02, 0.12), 'thigh.R', rad=0.05),
    bone('foot.R', (0.12, -0.12, 0.06), (0.12, -0.46, 0.04), 'shin.R', rad=0.02),
    bone('thigh.L', (-0.1, 0, 0.92), (-0.115, 0.03, 0.5), 'hips', rad=0.05),
    bone('shin.L', (-0.115, 0.03, 0.5), (-0.12, 0.07, 0.12), 'thigh.L', rad=0.05),
    bone('foot.L', (-0.12, -0.02, 0.06), (-0.12, -0.36, 0.04), 'shin.L', rad=0.02),
]

def idle(t):
    b = sn(t)
    return {
        'hips': {'l': (0, 0, 0.012 * b)},
        'spine': {'r': (1.5 * b, 0, 0)},
        'head': {'r': (-1.0 * b, 0, 2.0 * sn(t, 1, 0.25))},
        'upperarm.R': {'r': (-2 * b, 0, 0)}, 'upperarm.L': {'r': (2 * b, 0, 3 * b)},
        'forearm.L': {'r': (-3 * b, 0, 0)},
        'thigh.R': {'r': (-1 * b, 0, 0)}, 'thigh.L': {'r': (-1 * b, 0, 0)},
        'shin.R': {'r': (2 * b, 0, 0)}, 'shin.L': {'r': (2 * b, 0, 0)},
        'foot.R': {'r': (6 * sn(t, 2), 0, 0)}, 'foot.L': {'r': (6 * sn(t, 2, 0.5), 0, 0)},
    }

def move(t):
    s = sn(t)
    c = cs(t)
    up = abs(sn(t, 1, 0.0))
    return {
        'hips': {'l': (0, 0, 0.035 * abs(c) - 0.02), 'r': (0, 0, 6 * s)},
        'spine': {'r': (-6, 0, -9 * s)},
        'head': {'r': (4, 0, 4 * s)},
        'thigh.R': {'r': (-30 * s, 0, 0)}, 'thigh.L': {'r': (30 * s, 0, 0)},
        'shin.R': {'r': (35 * max(0, -c) + 8, 0, 0)}, 'shin.L': {'r': (35 * max(0, c) + 8, 0, 0)},
        'foot.R': {'r': (-20 * s, 0, 0)}, 'foot.L': {'r': (20 * s, 0, 0)},
        'upperarm.R': {'r': (-10 + 8 * s, 0, 0)}, 'forearm.R': {'r': (-6, 0, 0)},
        'upperarm.L': {'r': (-25 * s, 0, 4)}, 'forearm.L': {'r': (-15 - 10 * up, 0, 0)},
    }

def attack(t):
    # wind back, thrust the trident forward, recover
    k = blend((0, 0.0), (0.3, -1.0), (0.48, 1.0), (0.7, 1.0), (1.0, 0.0))(t)
    w = max(0.0, -k); f = max(0.0, k)
    return {
        'hips': {'l': (0, -0.12 * f + 0.05 * w, -0.03 * f), 'r': (0, 0, 10 * w - 14 * f)},
        'spine': {'r': (-10 * f + 6 * w, 0, 16 * w - 20 * f)},
        'head': {'r': (4 * f, 0, 8 * f)},
        'upperarm.R': {'r': (25 * w - 70 * f, 0, -10 * f)},
        'forearm.R': {'r': (20 * w - 25 * f, 0, 0)},
        'hand.R': {'r': (-75 * f, 0, 0)},
        'upperarm.L': {'r': (-20 * f + 10 * w, 0, 20 * f)},
        'thigh.R': {'r': (-25 * f, 0, 0)}, 'shin.R': {'r': (20 * f, 0, 0)},
        'thigh.L': {'r': (15 * f, 0, 0)}, 'shin.L': {'r': (10 * f, 0, 0)},
    }

def hit(t):
    k = blend((0, 0.0), (0.2, 1.0), (1.0, 0.0))(t)
    return {
        'hips': {'l': (0, 0.08 * k, -0.02 * k)},
        'spine': {'r': (18 * k, 0, -6 * k)},
        'head': {'r': (14 * k, 0, 0)},
        'upperarm.R': {'r': (10 * k, 0, 25 * k)}, 'upperarm.L': {'r': (10 * k, 0, -30 * k)},
        'forearm.L': {'r': (-20 * k, 0, 0)},
        'shin.R': {'r': (12 * k, 0, 0)}, 'shin.L': {'r': (12 * k, 0, 0)},
    }

def death(t):
    k = blend((0, 0.0), (0.15, 0.25), (0.7, 1.0))(t)
    kn = blend((0, 0.0), (0.25, 1.0), (0.55, 0.6))(t)
    flop = blend((0.6, 0.0), (0.8, 1.0), (1.0, 0.85))(t)
    return {
        'hips': {'l': (0, 0.25 * k, -0.78 * k), 'r': (82 * k, 0, 12 * k)},
        'spine': {'r': (10 * kn - 8 * flop, 0, 0)},
        'head': {'r': (15 * kn, 0, 20 * flop)},
        'thigh.R': {'r': (-50 * kn + 40 * k, 0, 6 * k)}, 'thigh.L': {'r': (-30 * kn + 30 * k, 0, -8 * k)},
        'shin.R': {'r': (70 * kn - 55 * k, 0, 0)}, 'shin.L': {'r': (60 * kn - 50 * k, 0, 0)},
        'upperarm.R': {'r': (-30 * k, 0, 50 * k)}, 'upperarm.L': {'r': (-20 * k, 0, -55 * k)},
        'forearm.R': {'r': (-20 * flop, 0, 0)}, 'forearm.L': {'r': (-25 * flop, 0, 0)},
        'foot.R': {'r': (20 * k, 0, 0)}, 'foot.L': {'r': (25 * k, 0, 0)},
    }

ANIMS = {'idle': (60, idle), 'move': (24, move), 'attack': (16, attack), 'hit': (12, hit), 'death': (40, death)}

if __name__ == '__main__':
    out = args()[0]
    reset()
    parts = build()
    studio(target=(0, 0, 1.0), dist=4.6)
    os.makedirs(out, exist_ok=True)
    shoot(os.path.join(out, 'diver_front.png'), yaw=-28, pitch=10)
    shoot(os.path.join(out, 'diver_game.png'), yaw=-15, pitch=52, dist=5.6)
    os.makedirs(os.path.join(out, 'models'), exist_ok=True)
    tag(parts)
    root, arm, body = export_rigged(parts, os.path.join(out, 'models', 'diver.glb'), BONES, ANIMS, max_faces=6000, total=22000)
    preview_anims(arm, ANIMS, out, 'diver', yaw=150, dist=5.2)
