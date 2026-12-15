# Reef crab: one sculpted body (voxel-fused), serrated carapace, heavy claws,
# four pairs of jointed walking legs, glossy eyes on short stalks.
import math, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import *

SHELL = (0.28, 0.022, 0.008)
LEG = (0.34, 0.035, 0.012)
CLAW = (0.31, 0.026, 0.01)
TIP = (0.02, 0.012, 0.012)
UNDER = (0.55, 0.33, 0.2)

def build(shell=SHELL, leg=LEG, claw=CLAW, tip=TIP, under=UNDER, name='crab'):
    parts = []
    z0 = 0.4
    # carapace: wide oval, flattened, rear taper, granular surface
    cara = sphere('cara', (0, 0, z0), (0.56, 0.4, 0.17), 64, 32)
    displace(cara, strength=0.01, size=0.03, kind='VORONOI')
    parts.append(paint(cara, shell))
    rear = sphere('rear', (0, 0.14, z0 - 0.02), (0.4, 0.3, 0.14), 48, 24)
    parts.append(paint(rear, shell))
    for (lx, ly, sx_, sy_) in [(0, -0.12, 0.13, 0.1), (0, 0.12, 0.1, 0.08), (-0.26, 0.02, 0.15, 0.14), (0.26, 0.02, 0.15, 0.14),
                                (-0.16, -0.2, 0.09, 0.07), (0.16, -0.2, 0.09, 0.07)]:
        lobe = sphere('lobe', (lx, ly, z0 + 0.1), (sx_, sy_, 0.07), 32, 16)
        displace(lobe, strength=0.006, size=0.02, kind='VORONOI')
        parts.append(paint(lobe, shell))
    # brow between the eyes
    brow = sphere('brow', (0, -0.34, z0 + 0.03), (0.2, 0.08, 0.07), 32, 16)
    parts.append(paint(brow, shell))
    # serrated front-lateral margin: 5 teeth each side
    for sx in (-1, 1):
        for i in range(5):
            a = math.radians(-160 + i * 17) if sx < 0 else math.radians(-20 - i * 17)
            x, y = math.cos(a) * 0.55, math.sin(a) * 0.39
            ox, oy = math.cos(a) * 0.68, math.sin(a) * 0.48
            t = tube('tooth', [(x, y, z0 + 0.01), (ox, oy, z0 + 0.03)], [0.05, 0.018], subd=1)
            parts.append(paint(t, shell))
    # sternum (underside)
    st = sphere('sternum', (0, 0.02, z0 - 0.1), (0.42, 0.3, 0.1), 48, 24)
    parts.append(paint(st, under))
    # mouth plates
    mp = sphere('mouth', (0, -0.33, z0 - 0.07), (0.14, 0.07, 0.07), 24, 12)
    parts.append(paint(mp, under))
    # eye stalks (fused) + eyes (separate, glossy)
    eyes = []
    em = mat('crab_eye', (0.012, 0.01, 0.01), rough=0.18, coat=0.6)
    for sx in (-1, 1):
        s = tube('stalk', [(sx * 0.1, -0.33, z0 + 0.05), (sx * 0.12, -0.38, z0 + 0.1)], [0.026, 0.02], subd=1)
        parts.append(paint(s, under))
        eyes.append(sphere('eye', (sx * 0.123, -0.39, z0 + 0.115), (0.022, 0.024, 0.02), 24, 12, m=em))
    # chelipeds
    for sx in (-1, 1):
        arm = tube('arm', [(sx * 0.36, -0.24, z0 - 0.06), (sx * 0.6, -0.36, z0 + 0.02),
                            (sx * 0.64, -0.56, z0 + 0.06)], [(0.075, 0.06), (0.07, 0.058), (0.08, 0.07)], subd=2)
        parts.append(paint(arm, claw))
        # spines on the arm
        for k in range(3):
            p0 = (sx * (0.45 + k * 0.06), -0.3 - k * 0.03, z0 + 0.03)
            sp = tube('armspine', [p0, (p0[0] + sx * 0.02, p0[1] - 0.04, p0[2] + 0.06)], [0.025, 0.008], subd=1)
            parts.append(paint(sp, claw))
        palm = sphere('palm', (sx * 0.55, -0.8, z0 + 0.1), (0.13, 0.26, 0.11), 48, 24, rot=(0.15, 0, sx * 0.3))
        displace(palm, strength=0.006, size=0.025, kind='VORONOI')
        parts.append(paint(palm, claw))
        # ridge along the palm top
        rg = tube('ridge', [(sx * 0.56, -0.66, z0 + 0.22), (sx * 0.5, -0.92, z0 + 0.22)], [0.03, 0.02], subd=1)
        parts.append(paint(rg, claw))
        fixed = tube('fixed', [(sx * 0.47, -0.98, z0 + 0.06), (sx * 0.42, -1.14, z0 + 0.06), (sx * 0.34, -1.24, z0 + 0.08)],
                     [(0.065, 0.05), (0.045, 0.04), (0.02, 0.02)], subd=2)
        parts.append(paint(fixed, claw))
        mov = tube('dactyl', [(sx * 0.55, -1.0, z0 + 0.17), (sx * 0.5, -1.15, z0 + 0.2), (sx * 0.38, -1.25, z0 + 0.14)],
                   [(0.055, 0.045), (0.04, 0.035), (0.02, 0.02)], subd=2)
        parts.append(paint(mov, claw))
        for (p, r) in [((sx * 0.345, -1.24, z0 + 0.08), 0.03), ((sx * 0.385, -1.25, z0 + 0.14), 0.03)]:
            parts.append(paint(sphere('fingertip', p, r, 16, 8), tip))
        # little teeth on the cutting edge
        for k in range(3):
            q = (sx * (0.44 - k * 0.025), -1.04 - k * 0.06, z0 + 0.11)
            parts.append(paint(sphere('ctooth', q, 0.022, 12, 6), claw))
    # four pairs of walking legs, flattened segments, bending down to points
    for sx in (-1, 1):
        for i, oy in enumerate((-0.16, -0.02, 0.12, 0.25)):
            back = i * 0.09
            c0 = (sx * 0.38, oy, z0 - 0.07)
            k1 = (sx * 0.74, oy + back * 0.6, z0 + 0.12)
            k2 = (sx * 0.98, oy + back * 1.2 + 0.02, z0 - 0.06)
            k3 = (sx * 1.12, oy + back * 1.6 + 0.08, 0.005)
            lg = tube('leg', [c0, k1, k2, k3], [(0.048, 0.022), (0.044, 0.02), (0.03, 0.016), (0.006, 0.006)], subd=2)
            parts.append(paint(lg, leg))
            # joint knuckles
                        # dark pointed dactyl
            parts.append(paint(tube('ltip', [k2, ((k2[0]+k3[0])/2, (k2[1]+k3[1])/2, (k2[2]+k3[2])/2 + 0.01), k3], [0.028, 0.016, 0.004], subd=1), tip))
    body = fuse(parts, name, voxel=0.008, smooth_iter=3, subd_lv=1)
    displace(body, strength=0.0015, size=0.005, kind='STUCCI')
    m = creature_mat(name + '_mat', rough=0.45, coat=0.3, var=0.5, var_scale=5.5, bump=0.22, bump_scale=55,
                     under=under, under_mix=0.75)
    set_mat(body, m)
    return [body] + eyes

if __name__ == '__main__':
    out = args()[0]
    reset()
    parts = build()
    studio(target=(0, -0.35, 0.3), dist=3.8)
    os.makedirs(out, exist_ok=True)
    shoot(os.path.join(out, 'crab_front.png'), yaw=-32, pitch=24)
    shoot(os.path.join(out, 'crab_game.png'), yaw=-15, pitch=55, dist=4.4)
    os.makedirs(os.path.join(out, 'models'), exist_ok=True)
    export_game(parts, os.path.join(out, 'models', 'crab.glb'), max_faces=4000, total=4000)
