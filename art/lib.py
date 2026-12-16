# Shared Blender helpers for building Tidewarden models.
# Run inside Blender 4.2 (bpy). Everything is built with Blender's own
# modeling tools: skin modifier for organic limbs, subdivision, displacement,
# bevels, booleans and node materials.
import bpy, bmesh, math, os, sys
from mathutils import Vector, Matrix, Euler

def args():
    a = sys.argv
    return a[a.index('--') + 1:] if '--' in a else []

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.unit_settings.system = 'METRIC'
    return sc

def link(ob):
    bpy.context.scene.collection.objects.link(ob)
    return ob

def activate(ob):
    for o in bpy.context.selected_objects:
        o.select_set(False)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)

def apply_mods(ob):
    activate(ob)
    for m in list(ob.modifiers):
        try:
            bpy.ops.object.modifier_apply(modifier=m.name)
        except Exception as e:
            print('modifier apply failed', ob.name, m.name, e)
            ob.modifiers.remove(m)

def smooth(ob, angle=None):
    for p in ob.data.polygons:
        p.use_smooth = True
    if angle is not None:
        activate(ob)
        try:
            bpy.ops.object.shade_smooth_by_angle(angle=math.radians(angle))
        except Exception:
            pass

def flat(ob):
    for p in ob.data.polygons:
        p.use_smooth = False

# ---------- materials ----------
def _node(nt, kind, loc=(0, 0)):
    n = nt.nodes.new(kind)
    n.location = loc
    return n

def mat(name, color, metal=0.0, rough=0.5, emit=None, emit_str=0.0, var=0.0,
        var_scale=6.0, bump=0.0, bump_scale=30.0, coat=0.0, sss=0.0,
        color2=None, alpha=1.0, transmission=0.0, ior=1.45):
    """Principled material with optional procedural colour variation,
    surface bump, clear coat and subsurface."""
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*color, 1)
    b.inputs['Metallic'].default_value = metal
    b.inputs['Roughness'].default_value = rough
    if coat:
        b.inputs['Coat Weight'].default_value = coat
        b.inputs['Coat Roughness'].default_value = 0.08
    if sss:
        b.inputs['Subsurface Weight'].default_value = sss
        b.inputs['Subsurface Radius'].default_value = (0.4, 0.15, 0.1)
        b.inputs['Subsurface Scale'].default_value = 0.05
    if transmission:
        b.inputs['Transmission Weight'].default_value = transmission
        b.inputs['IOR'].default_value = ior
    if alpha < 1:
        b.inputs['Alpha'].default_value = alpha
        m.blend_method = 'BLEND' if hasattr(m, 'blend_method') else None
    if emit is not None:
        b.inputs['Emission Color'].default_value = (*emit, 1)
        b.inputs['Emission Strength'].default_value = emit_str
    if var > 0 or color2 is not None:
        tc = _node(nt, 'ShaderNodeTexCoord', (-900, 200))
        nz = _node(nt, 'ShaderNodeTexNoise', (-700, 200))
        nz.inputs['Scale'].default_value = var_scale
        nz.inputs['Detail'].default_value = 6
        nz.inputs['Roughness'].default_value = 0.6
        nt.links.new(tc.outputs['Object'], nz.inputs['Vector'])
        ramp = _node(nt, 'ShaderNodeValToRGB', (-480, 200))
        c2 = color2 if color2 is not None else tuple(max(0, c * (1 - var)) for c in color)
        ramp.color_ramp.elements[0].color = (*c2, 1)
        ramp.color_ramp.elements[1].color = (*color, 1)
        ramp.color_ramp.elements[0].position = 0.3
        ramp.color_ramp.elements[1].position = 0.7
        nt.links.new(nz.outputs['Fac'], ramp.inputs['Fac'])
        nt.links.new(ramp.outputs['Color'], b.inputs['Base Color'])
        # roughness wobble
        mr = _node(nt, 'ShaderNodeMapRange', (-300, -100))
        mr.inputs['To Min'].default_value = max(0, rough - 0.15)
        mr.inputs['To Max'].default_value = min(1, rough + 0.15)
        nt.links.new(nz.outputs['Fac'], mr.inputs['Value'])
        nt.links.new(mr.outputs['Result'], b.inputs['Roughness'])
    if bump > 0:
        tc = _node(nt, 'ShaderNodeTexCoord', (-900, -300))
        nz = _node(nt, 'ShaderNodeTexNoise', (-700, -300))
        nz.inputs['Scale'].default_value = bump_scale
        nz.inputs['Detail'].default_value = 8
        nt.links.new(tc.outputs['Object'], nz.inputs['Vector'])
        bp = _node(nt, 'ShaderNodeBump', (-300, -300))
        bp.inputs['Strength'].default_value = bump
        bp.inputs['Distance'].default_value = 0.02
        nt.links.new(nz.outputs['Fac'], bp.inputs['Height'])
        nt.links.new(bp.outputs['Normal'], b.inputs['Normal'])
    return m

def set_mat(ob, m):
    ob.data.materials.clear()
    ob.data.materials.append(m)
    return ob

# ---------- primitives (all return objects linked to the scene) ----------
def _mesh_ob(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    return link(ob)

def sphere(name, loc=(0, 0, 0), r=(1, 1, 1), seg=32, ring=16, rot=(0, 0, 0), m=None):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=ring, radius=1.0)
    ob = _mesh_ob(name, bm)
    ob.scale = r if isinstance(r, (tuple, list)) else (r, r, r)
    ob.rotation_euler = rot
    ob.location = loc
    smooth(ob)
    if m: set_mat(ob, m)
    return ob

def cyl(name, loc=(0, 0, 0), r=1.0, depth=1.0, seg=32, rot=(0, 0, 0), r2=None, m=None, cap=True):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=cap, cap_tris=False, segments=seg,
                          radius1=r, radius2=r if r2 is None else r2, depth=depth)
    ob = _mesh_ob(name, bm)
    ob.rotation_euler = rot
    ob.location = loc
    smooth(ob, 40)
    if m: set_mat(ob, m)
    return ob

def torus(name, loc=(0, 0, 0), R=1.0, r=0.1, seg=48, rseg=12, rot=(0, 0, 0), m=None):
    me = bpy.data.meshes.new(name)
    verts, faces = [], []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        for j in range(rseg):
            b = 2 * math.pi * j / rseg
            x = (R + r * math.cos(b)) * math.cos(a)
            y = (R + r * math.cos(b)) * math.sin(a)
            z = r * math.sin(b)
            verts.append((x, y, z))
    for i in range(seg):
        for j in range(rseg):
            a = i * rseg + j
            b2 = ((i + 1) % seg) * rseg + j
            c = ((i + 1) % seg) * rseg + (j + 1) % rseg
            d = i * rseg + (j + 1) % rseg
            faces.append((a, b2, c, d))
    me.from_pydata(verts, [], faces)
    ob = link(bpy.data.objects.new(name, me))
    ob.rotation_euler = rot
    ob.location = loc
    smooth(ob)
    if m: set_mat(ob, m)
    return ob

def box(name, loc=(0, 0, 0), size=(1, 1, 1), rot=(0, 0, 0), bevel=0.05, seg=3, m=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    ob = _mesh_ob(name, bm)
    ob.scale = size
    ob.rotation_euler = rot
    ob.location = loc
    activate(ob)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0:
        bv = ob.modifiers.new('bevel', 'BEVEL')
        bv.width = bevel
        bv.segments = seg
        bv.limit_method = 'NONE'
    smooth(ob, 35)
    if m: set_mat(ob, m)
    return ob

def tube(name, pts, radii, m=None, subd=2, smooth_iter=0):
    """Organic limb/body made with the skin modifier: a chain of points,
    each with its own radius (rx, ry or single)."""
    me = bpy.data.meshes.new(name)
    verts = [tuple(p) for p in pts]
    edges = [(i, i + 1) for i in range(len(verts) - 1)]
    me.from_pydata(verts, edges, [])
    ob = link(bpy.data.objects.new(name, me))
    sk = ob.modifiers.new('skin', 'SKIN')
    sk.use_smooth_shade = True
    sk.branch_smoothing = 0.5
    for i, v in enumerate(ob.data.skin_vertices[0].data):
        rr = radii[i]
        v.radius = (rr, rr) if not isinstance(rr, (tuple, list)) else rr
    ob.data.skin_vertices[0].data[0].use_root = True
    if subd:
        s = ob.modifiers.new('subd', 'SUBSURF')
        s.levels = subd
        s.render_levels = subd
    if smooth_iter:
        sm = ob.modifiers.new('smooth', 'SMOOTH')
        sm.iterations = smooth_iter
    if m: set_mat(ob, m)
    return ob

def tree(name, verts, edges, radii, m=None, subd=2):
    """Branching skin-modifier shape (verts, edges, radii)."""
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], edges, [])
    ob = link(bpy.data.objects.new(name, me))
    sk = ob.modifiers.new('skin', 'SKIN')
    sk.use_smooth_shade = True
    sk.branch_smoothing = 0.6
    for i, v in enumerate(ob.data.skin_vertices[0].data):
        rr = radii[i]
        v.radius = (rr, rr) if not isinstance(rr, (tuple, list)) else rr
    ob.data.skin_vertices[0].data[0].use_root = True
    if subd:
        s = ob.modifiers.new('subd', 'SUBSURF')
        s.levels = subd
        s.render_levels = subd
    if m: set_mat(ob, m)
    return ob

def subd(ob, lv=2):
    s = ob.modifiers.new('subd', 'SUBSURF')
    s.levels = lv
    s.render_levels = lv
    return ob

def displace(ob, strength=0.05, size=0.3, kind='CLOUDS', mid=0.5, depth=2):
    t = bpy.data.textures.new(ob.name + '_disp', kind)
    if kind == 'CLOUDS':
        t.noise_scale = size
        t.noise_depth = depth
    elif kind == 'VORONOI':
        t.noise_scale = size
    elif kind == 'STUCCI':
        t.noise_scale = size
    d = ob.modifiers.new('disp', 'DISPLACE')
    d.texture = t
    d.strength = strength
    d.mid_level = mid
    d.texture_coords = 'OBJECT'
    return ob

def bevel(ob, w=0.02, seg=2, angle=40):
    b = ob.modifiers.new('bevel', 'BEVEL')
    b.width = w
    b.segments = seg
    b.limit_method = 'ANGLE'
    b.angle_limit = math.radians(angle)
    return ob

def mirror_x(ob):
    mm = ob.modifiers.new('mirror', 'MIRROR')
    mm.use_axis[0] = True
    return ob

def array_circle(ob, count, center=(0, 0, 0), axis='Z'):
    """Duplicate an object around a center (returns list incl. original)."""
    out = [ob]
    for i in range(1, count):
        c = ob.copy()
        c.data = ob.data
        link(c)
        a = 2 * math.pi * i / count
        M = Matrix.Translation(center) @ Matrix.Rotation(a, 4, axis) @ Matrix.Translation(-Vector(center))
        c.matrix_world = M @ ob.matrix_world
        out.append(c)
    return out

def dup(ob, loc=None, rot=None, scale=None, mirror_x=False):
    c = ob.copy()
    c.data = ob.data.copy()
    link(c)
    if mirror_x:
        c.location.x = -ob.location.x
        c.rotation_euler = (ob.rotation_euler.x, -ob.rotation_euler.y, -ob.rotation_euler.z)
    if loc is not None: c.location = loc
    if rot is not None: c.rotation_euler = rot
    if scale is not None: c.scale = scale
    for m in ob.modifiers:
        pass
    return c

def join(obs, name):
    obs = [o for o in obs if o]
    for o in obs:
        apply_mods(o)
    activate(obs[0])
    for o in obs[1:]:
        o.select_set(True)
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    ob.data.name = name
    return ob

def parent(child, par):
    child.parent = par
    child.matrix_parent_inverse = par.matrix_world.inverted()

def look_rot(direction):
    d = Vector(direction).normalized()
    return d.to_track_quat('Z', 'Y').to_euler()

# ---------- studio ----------
def studio(target=(0, 0, 0.8), dist=4.0, size=900, samples=40, bg=(0.02, 0.07, 0.09), ortho=None):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.03
    sc.cycles.max_bounces = 6
    sc.cycles.transmission_bounces = 4
    sc.render.threads_mode = 'AUTO'
    sc.render.resolution_x = size
    sc.render.resolution_y = size
    sc.render.film_transparent = False
    sc.view_settings.view_transform = 'AgX'
    sc.view_settings.look = 'AgX - Medium High Contrast'
    sc.view_settings.exposure = -0.9
    w = bpy.data.worlds.new('w')
    sc.world = w
    w.use_nodes = True
    nt = w.node_tree
    bgn = nt.nodes['Background']
    # gradient world: lighter from above (sunlit water), dark below
    tc = nt.nodes.new('ShaderNodeTexCoord')
    sep = nt.nodes.new('ShaderNodeSeparateXYZ')
    ramp = nt.nodes.new('ShaderNodeValToRGB')
    nt.links.new(tc.outputs['Generated'], sep.inputs['Vector'])
    nt.links.new(sep.outputs['Z'], ramp.inputs['Fac'])
    ramp.color_ramp.elements[0].color = (*[c * 0.4 for c in bg], 1)
    ramp.color_ramp.elements[1].color = (bg[0] * 4, bg[1] * 4, bg[2] * 4, 1)
    nt.links.new(ramp.outputs['Color'], bgn.inputs['Color'])
    bgn.inputs['Strength'].default_value = 1.0
    # key, fill, rim
    def light(name, kind, loc, energy, color, size=1.0, rot=None):
        ld = bpy.data.lights.new(name, kind)
        ld.energy = energy
        ld.color = color
        if kind == 'AREA':
            ld.size = size
        lo = link(bpy.data.objects.new(name, ld))
        lo.location = loc
        d = Vector(target) - Vector(loc)
        lo.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
        return lo
    light('key', 'AREA', (3, -3.5, 4.5), 900, (1.0, 0.95, 0.85), 2.5)
    light('fill', 'AREA', (-4, -2, 2), 250, (0.6, 0.85, 1.0), 3)
    light('rim', 'AREA', (0, 4, 3.5), 700, (0.5, 0.9, 1.0), 2)
    light('top', 'AREA', (0, 0, 6), 200, (0.8, 1.0, 1.0), 4)
    cam = bpy.data.cameras.new('cam')
    cam.lens = 60
    if ortho:
        cam.type = 'ORTHO'
        cam.ortho_scale = ortho
    co = link(bpy.data.objects.new('cam', cam))
    sc.camera = co
    co['target'] = target
    co['dist'] = dist
    # ground disc catching shadows
    g = cyl('ground', loc=(0, 0, -0.01), r=6, depth=0.02, seg=64,
            m=mat('ground', (0.06, 0.08, 0.085), rough=0.9, var=0.4, var_scale=2, bump=0.3, bump_scale=8))
    return co

def shoot(path, yaw=30, pitch=18, dist=None):
    sc = bpy.context.scene
    co = sc.camera
    t = Vector(co['target'])
    d = dist or co['dist']
    a, p = math.radians(yaw), math.radians(pitch)
    pos = t + Vector((math.sin(a) * math.cos(p), -math.cos(a) * math.cos(p), math.sin(p))) * d
    co.location = pos
    co.rotation_euler = (t - pos).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = path
    import time
    t0 = time.time()
    bpy.ops.render.render(write_still=True)
    print('RENDERED', path, round(time.time() - t0, 1), 's', flush=True)

def export_glb(path, objs=None):
    for o in bpy.context.selected_objects:
        o.select_set(False)
    if objs:
        for o in objs:
            o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=bool(objs),
                              export_apply=True, export_yup=True)

# ---------- sculpt-style fusing ----------
def paint(ob, color, name='Col'):
    """Store a flat colour on every face corner (used to keep part colours
    through a voxel remesh)."""
    apply_mods(ob)
    me = ob.data
    if name in me.color_attributes:
        me.color_attributes.remove(me.color_attributes[name])
    a = me.color_attributes.new(name, 'FLOAT_COLOR', 'CORNER')
    c = (*color, 1.0) if len(color) == 3 else color
    for d in a.data:
        d.color = c
    return ob

def fuse(parts, name, voxel=0.012, smooth_iter=6, subd_lv=1, adapt=0.0):
    """Melt many parts into one seamless sculpt-like surface (voxel remesh),
    carrying each part's painted colour over."""
    for p in parts:
        apply_mods(p)
    # source copy for colour transfer
    src_parts = []
    for p in parts:
        c = p.copy()
        c.data = p.data.copy()
        link(c)
        src_parts.append(c)
    activate(src_parts[0])
    for o in src_parts[1:]:
        o.select_set(True)
    bpy.ops.object.join()
    src = bpy.context.view_layer.objects.active
    src.name = name + '_src'
    activate(parts[0])
    for o in parts[1:]:
        o.select_set(True)
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    activate(ob)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    activate(src)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    rm = ob.modifiers.new('remesh', 'REMESH')
    rm.mode = 'VOXEL'
    rm.voxel_size = voxel
    rm.adaptivity = adapt
    apply_mods(ob)
    if 'Col' not in ob.data.color_attributes:
        ob.data.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
    dt = ob.modifiers.new('dt', 'DATA_TRANSFER')
    dt.object = src
    dt.use_loop_data = True
    dt.data_types_loops = {'COLOR_CORNER'}
    dt.loop_mapping = 'POLYINTERP_NEAREST'
    apply_mods(ob)
    bpy.data.objects.remove(src, do_unlink=True)
    if smooth_iter:
        cs = ob.modifiers.new('cs', 'CORRECTIVE_SMOOTH')
        cs.iterations = smooth_iter
        cs.smooth_type = 'LENGTH_WEIGHTED'
        cs.use_only_smooth = True
    if subd_lv:
        subd(ob, subd_lv)
    smooth(ob)
    return ob

def creature_mat(name, rough=0.4, coat=0.5, var=0.35, var_scale=8.0, bump=0.3, bump_scale=60.0,
                 under=None, under_mix=0.0, spec_dark=0.0, sss=0.0, emit_attr=None):
    """Material driven by the painted 'Col' attribute, with mottling, belly
    lightening and fine surface bump."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes['Principled BSDF']
    at = _node(nt, 'ShaderNodeAttribute', (-1100, 300))
    at.attribute_name = 'Col'
    col = at.outputs['Color']
    tc = _node(nt, 'ShaderNodeTexCoord', (-1300, 0))
    nz = _node(nt, 'ShaderNodeTexNoise', (-1100, 0))
    nz.inputs['Scale'].default_value = var_scale
    nz.inputs['Detail'].default_value = 8
    nz.inputs['Roughness'].default_value = 0.6
    nt.links.new(tc.outputs['Object'], nz.inputs['Vector'])
    # mottle: darken by noise
    mr = _node(nt, 'ShaderNodeMapRange', (-900, 0))
    mr.inputs['To Min'].default_value = 1.0 - var
    mr.inputs['To Max'].default_value = 1.0 + var * 0.3
    nt.links.new(nz.outputs['Fac'], mr.inputs['Value'])
    mul = _node(nt, 'ShaderNodeMix', (-700, 250))
    mul.data_type = 'RGBA'
    mul.blend_type = 'MULTIPLY'
    mul.inputs['Factor'].default_value = 1.0
    nt.links.new(col, mul.inputs['A'])
    cmb = _node(nt, 'ShaderNodeCombineColor', (-800, 0))
    for i in range(3):
        nt.links.new(mr.outputs['Result'], cmb.inputs[i])
    nt.links.new(cmb.outputs['Color'], mul.inputs['B'])
    out = mul.outputs['Result']
    if under is not None and under_mix > 0:
        # lighten undersides (normal pointing down)
        geo = _node(nt, 'ShaderNodeNewGeometry', (-1100, -300))
        sep = _node(nt, 'ShaderNodeSeparateXYZ', (-900, -300))
        nt.links.new(geo.outputs['Normal'], sep.inputs['Vector'])
        mr2 = _node(nt, 'ShaderNodeMapRange', (-700, -300))
        mr2.inputs['From Min'].default_value = 0.1
        mr2.inputs['From Max'].default_value = -0.6
        nt.links.new(sep.outputs['Z'], mr2.inputs['Value'])
        mx = _node(nt, 'ShaderNodeMix', (-450, 200))
        mx.data_type = 'RGBA'
        nt.links.new(out, mx.inputs['A'])
        mx.inputs['B'].default_value = (*under, 1)
        mt = _node(nt, 'ShaderNodeMath', (-550, -300))
        mt.operation = 'MULTIPLY'
        mt.inputs[1].default_value = under_mix
        nt.links.new(mr2.outputs['Result'], mt.inputs[0])
        nt.links.new(mt.outputs['Value'], mx.inputs['Factor'])
        out = mx.outputs['Result']
    nt.links.new(out, b.inputs['Base Color'])
    b.inputs['Roughness'].default_value = rough
    if coat:
        b.inputs['Coat Weight'].default_value = coat
        b.inputs['Coat Roughness'].default_value = 0.12
    if sss:
        b.inputs['Subsurface Weight'].default_value = sss
        b.inputs['Subsurface Scale'].default_value = 0.03
    if bump > 0:
        nz2 = _node(nt, 'ShaderNodeTexNoise', (-900, -600))
        nz2.inputs['Scale'].default_value = bump_scale
        nz2.inputs['Detail'].default_value = 10
        nt.links.new(tc.outputs['Object'], nz2.inputs['Vector'])
        vo = _node(nt, 'ShaderNodeTexVoronoi', (-900, -800))
        vo.inputs['Scale'].default_value = bump_scale * 0.4
        nt.links.new(tc.outputs['Object'], vo.inputs['Vector'])
        ad = _node(nt, 'ShaderNodeMath', (-700, -650))
        ad.operation = 'ADD'
        nt.links.new(nz2.outputs['Fac'], ad.inputs[0])
        nt.links.new(vo.outputs['Distance'], ad.inputs[1])
        bp = _node(nt, 'ShaderNodeBump', (-400, -600))
        bp.inputs['Strength'].default_value = bump
        bp.inputs['Distance'].default_value = 0.01
        nt.links.new(ad.outputs['Value'], bp.inputs['Height'])
        nt.links.new(bp.outputs['Normal'], b.inputs['Normal'])
    return m

# ---------- game export: decimate, flatten materials, one glb per model ----------
def _flat_mat(m):
    name = m.name
    nt = m.node_tree if m.use_nodes else None
    vcol = bool(nt and any(n.type == 'ATTRIBUTE' for n in nt.nodes))
    key = ('vcol_' if vcol else 'g_') + name
    nm = bpy.data.materials.get(key)
    if nm:
        return nm
    nm = bpy.data.materials.new(key)
    nm.use_nodes = True
    b2 = nm.node_tree.nodes['Principled BSDF']
    if nt and 'Principled BSDF' in nt.nodes:
        b = nt.nodes['Principled BSDF']
        for k in ('Base Color', 'Metallic', 'Roughness', 'Emission Color', 'Emission Strength', 'Alpha'):
            b2.inputs[k].default_value = b.inputs[k].default_value
        if b.inputs['Transmission Weight'].default_value > 0.5:
            b2.inputs['Alpha'].default_value = 0.45
            b2.inputs['Roughness'].default_value = 0.05
    if vcol:
        b2.inputs['Base Color'].default_value = (1, 1, 1, 1)
        at = nm.node_tree.nodes.new('ShaderNodeVertexColor')
        at.layer_name = 'Col'
        nm.node_tree.links.new(at.outputs['Color'], b2.inputs['Base Color'])
    return nm

def export_game(objs, path, max_faces=12000, scale=1.0, total=None):
    """Decimate heavy meshes, swap to plain materials (vertex colours kept),
    join into one object facing glTF -Z (Godot forward), export .glb."""
    objs = [o for o in objs if o and o.type == 'MESH' and o.name in bpy.data.objects]
    done = []
    for o in objs:
        apply_mods(o)
        n = len(o.data.polygons)
        if n > max_faces:
            d = o.modifiers.new('dec', 'DECIMATE')
            d.ratio = max_faces / n
            apply_mods(o)
        for s in o.material_slots:
            if s.material:
                s.material = _flat_mat(s.material)
        done.append(o)
    activate(done[0])
    for o in done[1:]:
        o.select_set(True)
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if total and len(ob.data.polygons) > total:
        d = ob.modifiers.new('dec', 'DECIMATE')
        d.ratio = total / len(ob.data.polygons)
        d.use_collapse_triangulate = True
        apply_mods(ob)
    ob.rotation_euler = (0, 0, math.pi)
    ob.scale = (scale, scale, scale)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if 'Col' in ob.data.color_attributes:
        ob.data.color_attributes.active_color = ob.data.color_attributes['Col']
    for o in bpy.context.selected_objects:
        o.select_set(False)
    ob.select_set(True)
    print('EXPORT', path, len(ob.data.polygons), 'faces')
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True,
                              export_apply=True, export_yup=True, export_vertex_color='ACTIVE',
                              export_normals=True, export_texcoords=False, export_materials='EXPORT')
