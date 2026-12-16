# Rigging and animation helpers for Tidewarden creatures (Blender 4.2).
#
# Contract (every animated model follows it):
#   * Build the model facing -Y (Blender front), standing on z=0, z up, metres.
#   * Describe bones as bone(name, head, tail, parent=None, rad=0.03).
#     rad is the bone's "flesh radius": vertices within rad of the bone
#     segment belong fully to it (use a big rad for bodies, small for limbs).
#   * Hard parts that must not bend (helmet, shell plates, weapon) are tagged
#     with bind(ob, 'bone') = rigid.  Soft parts get automatic distance
#     weights; limit(ob, ['bone', ...]) restricts which bones may pull them.
#   * Animations are Python functions pose(t) -> {bone: {...}} with t in 0..1:
#       'r': (x, y, z) degrees, rotation about ARMATURE axes
#            (x = model's right, y = back, z = up), applied at the bone head,
#            stacked on the parent's pose (normal FK).
#       'l': (x, y, z) metres, offset in armature axes.
#       's': uniform scale (float) or (x, y, z) in the bone's own axes.
#     Required animations: idle, move (looping, pose(0) == pose(1)),
#     attack, hit, death (one-shot; death ends lying still).
#   * export_rigged(...) writes a .glb with an armature + skinned mesh and
#     one glTF animation per action, named exactly as given.
import bpy, bmesh, math
import numpy as np
from mathutils import Vector, Matrix, Euler, Quaternion
from lib import activate, apply_mods, _flat_mat

FPS = 30

def bone(name, head, tail, parent=None, rad=0.03):
    return {'n': name, 'h': Vector(head), 't': Vector(tail), 'p': parent, 'rad': rad}

def mirror(bones):
    """Return the .L copies of bones named *.R (x mirrored)."""
    out = []
    for b in bones:
        if b['n'].endswith('.R'):
            p = b['p']
            if p and p.endswith('.R'):
                p = p[:-2] + '.L'
            out.append({'n': b['n'][:-2] + '.L', 'h': Vector((-b['h'].x, b['h'].y, b['h'].z)),
                        't': Vector((-b['t'].x, b['t'].y, b['t'].z)), 'p': p, 'rad': b['rad']})
    return out

def bind(ob, bone_name):
    ob['bone'] = bone_name
    return ob

def limit(ob, names):
    ob['cands'] = ','.join(names)
    return ob

def _weights(ob, bones, power=4.0):
    me = ob.data
    if len(me.vertices) == 0:
        return
    mw = ob.matrix_world
    co = np.array([tuple(mw @ v.co) for v in me.vertices])
    cands = [b for b in bones if b['n'] in ob['cands'].split(',')] if 'cands' in ob.keys() else bones
    if not cands:
        cands = bones
    D = np.zeros((len(co), len(cands)))
    for j, b in enumerate(cands):
        a = np.array(tuple(b['h'])); c = np.array(tuple(b['t']))
        ab = c - a
        L2 = max(float(ab @ ab), 1e-9)
        t = np.clip(((co - a) @ ab) / L2, 0.0, 1.0)
        d = np.linalg.norm(co - (a + t[:, None] * ab), axis=1)
        D[:, j] = np.maximum(d - b['rad'], 0.0) + 0.004
    W = 1.0 / D ** power
    k = min(3, len(cands))
    idx = np.argsort(-W, axis=1)[:, :k]
    groups = {}
    for j, b in enumerate(cands):
        groups[j] = ob.vertex_groups.get(b['n']) or ob.vertex_groups.new(name=b['n'])
    for vi in range(len(co)):
        ws = W[vi, idx[vi]]
        ws = ws / ws.sum()
        for jj, w in zip(idx[vi], ws):
            if w > 0.02:
                groups[int(jj)].add([vi], float(w), 'REPLACE')

def _rest_mats(arm):
    return {b.name: b.matrix_local.to_3x3() for b in arm.data.bones}

def _key_action(arm, name, frames, pose, R):
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm.animation_data_create()
    arm.animation_data.action = act
    pbs = arm.pose.bones
    for f in range(frames + 1):
        t = f / frames
        P = pose(t) or {}
        for pb in pbs:
            d = P.get(pb.name, {})
            M = R[pb.name]
            Mi = M.inverted()
            r = d.get('r', (0, 0, 0))
            q = Euler((math.radians(r[0]), math.radians(r[1]), math.radians(r[2])), 'XYZ').to_matrix()
            pb.rotation_quaternion = (Mi @ q @ M).to_quaternion()
            pb.location = Mi @ Vector(d.get('l', (0, 0, 0)))
            s = d.get('s', 1.0)
            pb.scale = (s, s, s) if isinstance(s, (int, float)) else s
            pb.keyframe_insert('rotation_quaternion', frame=f)
            pb.keyframe_insert('location', frame=f)
            pb.keyframe_insert('scale', frame=f)
    arm.animation_data.action = None
    return act

def export_rigged(objs, path, bones, anims, max_faces=8000, total=None):
    """objs: mesh parts. bones: list from bone(). anims: {name: (frames, pose_fn)}."""
    objs = [o for o in objs if o and o.type == 'MESH' and o.name in bpy.data.objects]
    names = {b['n'] for b in bones}
    for o in objs:
        apply_mods(o)
        n = len(o.data.polygons)
        if n > max_faces:
            dm = o.modifiers.new('dec', 'DECIMATE')
            dm.ratio = max_faces / n
            apply_mods(o)
        for s in o.material_slots:
            if s.material:
                s.material = _flat_mat(s.material)
        activate(o)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        o.vertex_groups.clear()
        if 'bone' in o.keys() and o['bone'] in names:
            g = o.vertex_groups.new(name=o['bone'])
            g.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
        else:
            _weights(o, bones)
    activate(objs[0])
    for o in objs[1:]:
        o.select_set(True)
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = 'Body'
    if total and len(ob.data.polygons) > total:
        dm = ob.modifiers.new('dec', 'DECIMATE')
        dm.ratio = total / len(ob.data.polygons)
        dm.use_collapse_triangulate = True
        apply_mods(ob)
    if 'Col' in ob.data.color_attributes:
        ob.data.color_attributes.active_color = ob.data.color_attributes['Col']
    # armature
    ad = bpy.data.armatures.new('Rig')
    arm = bpy.data.objects.new('Rig', ad)
    bpy.context.scene.collection.objects.link(arm)
    activate(arm)
    bpy.ops.object.mode_set(mode='EDIT')
    eb = {}
    for b in bones:
        e = ad.edit_bones.new(b['n'])
        e.head = b['h']
        e.tail = b['t']
        e.roll = 0.0
        e.use_deform = True
        eb[b['n']] = e
    for b in bones:
        if b['p']:
            eb[b['n']].parent = eb[b['p']]
            eb[b['n']].use_connect = False
    bpy.ops.object.mode_set(mode='OBJECT')
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    ob.parent = arm
    md = ob.modifiers.new('Armature', 'ARMATURE')
    md.object = arm
    R = _rest_mats(arm)
    sc = bpy.context.scene
    sc.render.fps = FPS
    first = None
    for name, (frames, fn) in anims.items():
        act = _key_action(arm, name, frames, fn, R)
        first = first or act
    # reset to rest pose, root node turns the model to face Godot's -Z
    for pb in arm.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
        pb.scale = (1, 1, 1)
    root = bpy.data.objects.new('Root', None)
    sc.collection.objects.link(root)
    root.rotation_euler = (0, 0, math.pi)
    arm.parent = root
    for o in bpy.context.selected_objects:
        o.select_set(False)
    for o in (root, arm, ob):
        o.select_set(True)
    bpy.context.view_layer.objects.active = arm
    print('EXPORT', path, len(ob.data.polygons), 'faces', len(bones), 'bones', list(anims.keys()))
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True,
                              export_apply=False, export_yup=True, export_vertex_color='ACTIVE',
                              export_normals=True, export_texcoords=False, export_materials='EXPORT',
                              export_skins=True, export_animations=True, export_animation_mode='ACTIONS',
                              export_force_sampling=True, export_frame_step=1, export_def_bones=False,
                              export_anim_slide_to_zero=True)
    return root, arm, ob

def pose_preview(arm, action_name, t, frames):
    """Set the armature to a frame of an action (for renders)."""
    arm.animation_data_create()
    arm.animation_data.action = bpy.data.actions[action_name]
    bpy.context.scene.frame_set(int(round(t * frames)))

def preview_anims(arm, anims, out, name, yaw=150, pitch=12, dist=None, steps=(0.25, 0.5, 0.75, 1.0)):
    """Low-res renders of each animation at a few moments (out/anim/<name>_<anim>_<i>.png).
    The exported model faces +Y after the root turn, so yaw ~150 looks at its front."""
    import os
    from lib import shoot
    sc = bpy.context.scene
    sc.render.resolution_percentage = 40
    sc.cycles.samples = 12
    os.makedirs(os.path.join(out, 'anim'), exist_ok=True)
    for an, (fr, fn) in anims.items():
        for i, t in enumerate(steps):
            pose_preview(arm, an, t, fr)
            shoot(os.path.join(out, 'anim', '%s_%s_%d.png' % (name, an, i)), yaw=yaw, pitch=pitch, dist=dist)
    sc.render.resolution_percentage = 100

# ---------- small animation maths ----------
def sn(t, k=1.0, ph=0.0):
    """sin over one loop: k cycles per loop, phase in cycles."""
    return math.sin(2 * math.pi * (k * t + ph))

def cs(t, k=1.0, ph=0.0):
    return math.cos(2 * math.pi * (k * t + ph))

def ease(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)

def env(t, a, b):
    """0 before a, ramps to 1 at b."""
    return ease((t - a) / max(1e-6, b - a))

def blend(*keys):
    """keys: (t0, value) pairs, value may be float or tuple; returns fn(t) eased between keys."""
    def f(t):
        if t <= keys[0][0]:
            return keys[0][1]
        for (t0, v0), (t1, v1) in zip(keys, keys[1:]):
            if t <= t1:
                u = ease((t - t0) / max(1e-6, t1 - t0))
                if isinstance(v0, tuple):
                    return tuple(a + (b - a) * u for a, b in zip(v0, v1))
                return v0 + (v1 - v0) * u
        return keys[-1][1]
    return f
