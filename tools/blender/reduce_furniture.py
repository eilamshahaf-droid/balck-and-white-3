"""Reduce an image-to-3D model to a game budget, keeping its own colours: decimate, new UVs, bake colour and normal from the original.
python3 reduce_furniture.py in.glb out.glb tris size_m [plug]   (size = largest dimension; plug = close a vessel a little below its rim)"""
import bpy, sys, math
from mathutils import Vector
A = [a for a in sys.argv[1:] if a != 'plug']; PLUG = 'plug' in sys.argv
src, dst, tris, width = A[-4], A[-3], int(A[-2]), float(A[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
ms = [o for o in bpy.context.scene.objects if o.type == 'MESH']
bpy.ops.object.select_all(action='DESELECT')
for o in ms: o.select_set(True)
bpy.context.view_layer.objects.active = ms[0]
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
if len(ms) > 1: bpy.ops.object.join()
hi = bpy.context.active_object; hi.name = 'hi'
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
co = [v.co.copy() for v in hi.data.vertices]
lo3 = Vector((min(c.x for c in co), min(c.y for c in co), min(c.z for c in co))); hi3 = Vector((max(c.x for c in co), max(c.y for c in co), max(c.z for c in co)))
k = width / max(hi3.x - lo3.x, hi3.y - lo3.y, hi3.z - lo3.z); cx, cy = (lo3.x + hi3.x) / 2, (lo3.y + hi3.y) / 2
for v in hi.data.vertices:
    v.co = Vector(((v.co.x - cx) * k, (v.co.y - cy) * k, (v.co.z - lo3.z) * k))
S = width
if PLUG:
    # Eilam's idea: a hollow vessel only needs its mouth. Put a lid a little way down the neck; the hollow below it
    # becomes a sealed bubble that the remesh turns into a loose inner shell, which is then thrown away.
    from mathutils.bvhtree import BVHTree
    import bmesh
    bm = bmesh.new(); bm.from_mesh(hi.data); bvh = BVHTree.FromBMesh(bm)
    ztop = max(v.co.z for v in bm.verts); rim = [v.co for v in bm.verts if v.co.z > ztop - 0.01 * S]
    c = Vector((sum(p.x for p in rim) / len(rim), sum(p.y for p in rim) / len(rim), ztop - 0.07 * S))
    r = 0.0
    for a in range(16):
        d = Vector((math.cos(a * math.pi / 8), math.sin(a * math.pi / 8), 0)); hit = bvh.ray_cast(c, d)
        if hit[0]: r = max(r, (hit[0] - c).length)
    bm.free(); print('plug at', c, 'radius', r)
    bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=r * 1.08, depth=0.02 * S, location=c)
    plug = bpy.context.active_object
    bpy.ops.object.select_all(action='DESELECT'); hi.select_set(True); bpy.context.view_layer.objects.active = hi
for mt in hi.data.materials:                                  # metal has no colour of its own to bake: treat it as paint
    b = mt.node_tree.nodes.get('Principled BSDF') if mt and mt.node_tree else None
    if b:
        for l in list(b.inputs['Metallic'].links): mt.node_tree.links.remove(l)
        b.inputs['Metallic'].default_value = 0.0
bpy.ops.object.duplicate(); low = bpy.context.active_object; low.name = 'low'
if PLUG:
    bpy.ops.object.select_all(action='DESELECT'); plug.select_set(True); low.select_set(True); bpy.context.view_layer.objects.active = low
    bpy.ops.object.join()
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=S * 1e-4)
bpy.ops.object.mode_set(mode='OBJECT')
# Eilam's idea, for every model: the inside is one lump. Image-to-3D meshes are thin, leaky skins, so every surface is
# first thickened inward into a slab; the remesh then makes one sealed outer skin, and whatever skin forms around a
# hollow inside is a loose bubble that is thrown away below.
so = low.modifiers.new('s', 'SOLIDIFY'); so.thickness = S * 0.014; so.offset = -1.0
bpy.ops.object.modifier_apply(modifier='s')
r = low.modifiers.new('r', 'REMESH'); r.mode = 'VOXEL'; r.voxel_size = S / 160; r.adaptivity = 0   # one closed skin: loose scraps would stop the decimate
bpy.ops.object.modifier_apply(modifier='r')
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.separate(type='LOOSE'); bpy.ops.object.mode_set(mode='OBJECT')
parts = sorted(bpy.context.selected_objects, key=lambda o: max(o.dimensions), reverse=True)
low = parts[0]
def box(o):
    cs = [o.matrix_world @ Vector(c) for c in o.bound_box]
    return Vector((min(c.x for c in cs), min(c.y for c in cs), min(c.z for c in cs))), Vector((max(c.x for c in cs), max(c.y for c in cs), max(c.z for c in cs)))
mlo, mhi = box(low); e = S * 0.008; rest = []
for o in parts[1:]:
    a, b = box(o)
    inside = all(a[i] > mlo[i] + e and b[i] < mhi[i] - e for i in range(3))
    if inside or max(o.dimensions) < 0.05 * S: bpy.data.objects.remove(o)      # inner bubbles and crumbs
    else: rest.append(o)
bpy.ops.object.select_all(action='DESELECT'); low.select_set(True)
for o in rest: o.select_set(True)
bpy.context.view_layer.objects.active = low
if rest: bpy.ops.object.join()
low.name = 'low'
m = low.modifiers.new('d', 'DECIMATE'); m.ratio = tris / max(1, sum(len(p.vertices) - 2 for p in low.data.polygons))
bpy.ops.object.modifier_apply(modifier='d')
while low.data.uv_layers: low.data.uv_layers.remove(low.data.uv_layers[0])
low.data.uv_layers.new(name='UVMap')
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.003); bpy.ops.object.mode_set(mode='OBJECT')
for p in low.data.polygons: p.use_smooth = True
low.data.materials.clear()
mat = bpy.data.materials.new('baked'); mat.use_nodes = True; low.data.materials.append(mat)
N = mat.node_tree.nodes; L = mat.node_tree.links; bsdf = N['Principled BSDF']; bsdf.inputs['Roughness'].default_value = 0.9
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 16
sc.render.bake.use_selected_to_active = True; sc.render.bake.cage_extrusion = S * 0.03; sc.render.bake.max_ray_distance = S * 0.08; sc.render.bake.margin = 8
imgs = {}
TEX = 2048
w = bpy.data.worlds.new('w'); sc.world = w; w.light_settings.distance = S * 0.12
for name, typ in (('colour', 'DIFFUSE'), ('normal', 'NORMAL'), ('ao', 'AO')):
    img = bpy.data.images.new(name, TEX, TEX, alpha=False)
    if typ != 'DIFFUSE': img.colorspace_settings.name = 'Non-Color'
    t = N.new('ShaderNodeTexImage'); t.image = img; N.active = t; imgs[name] = t
    bpy.ops.object.select_all(action='DESELECT'); hi.select_set(True); low.select_set(True); bpy.context.view_layer.objects.active = low
    if typ == 'DIFFUSE':
        sc.render.bake.use_pass_direct = False; sc.render.bake.use_pass_indirect = False; sc.render.bake.use_pass_color = True
    bpy.ops.object.bake(type=typ)
    img.pack()
import numpy as np
# the renderer has no bounced light, so the dark in the crevices is painted into the colour: small parts stand out
c = np.empty(TEX * TEX * 4, dtype=np.float32); imgs['colour'].image.pixels.foreach_get(c); c = c.reshape(-1, 4)
a = np.empty(TEX * TEX * 4, dtype=np.float32); imgs['ao'].image.pixels.foreach_get(a); a = a.reshape(-1, 4)
shade = 1.0 - 0.6 * (1.0 - np.clip(a[:, :1], 0, 1) ** 1.5)
c[:, :3] *= shade
k = 0.62                                                     # no paint is brighter than about 0.8: keep whites from burning out
m = c[:, :3].max(axis=1, keepdims=True)                      # by the brightest channel, so a strong colour keeps its hue
c[:, :3] *= np.where(m > k, (k + (m - k) * 0.45) / np.maximum(m, 1e-6), 1.0)
imgs['colour'].image.pixels.foreach_set(c.ravel()); imgs['colour'].image.pack()
N.remove(imgs['ao'])
L.new(imgs['colour'].outputs[0], bsdf.inputs['Base Color'])
nm = N.new('ShaderNodeNormalMap'); L.new(imgs['normal'].outputs[0], nm.inputs['Color']); L.new(nm.outputs[0], bsdf.inputs['Normal'])
bpy.ops.object.select_all(action='DESELECT'); low.select_set(True)
bpy.ops.export_scene.gltf(filepath=dst, use_selection=True, export_apply=True, export_image_format='WEBP')
print('tris', sum(len(p.vertices) - 2 for p in low.data.polygons), 'size', [round(d, 3) for d in low.dimensions])
