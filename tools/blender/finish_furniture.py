"""Make one reduced model ready for the catalogue: real size, middle of the footprint at the origin, feet on the
floor, textures cut to the piece's size, plus its icon and its placement file.
python3 finish_furniture.py in.glb outdir name longest_m turn_deg tex spec_json"""
import bpy, sys, math, json, os
from mathutils import Vector, Matrix
src, out, name, size, turn, tex, spec = sys.argv[1:8]; size = float(size); turn = float(turn); tex = int(tex); spec = json.loads(spec)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
ms = [o for o in bpy.context.scene.objects if o.type == 'MESH']
bpy.ops.object.select_all(action='DESELECT')
for o in ms: o.select_set(True)
bpy.context.view_layer.objects.active = ms[0]
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
if len(ms) > 1: bpy.ops.object.join()
o = bpy.context.active_object; o.name = o.data.name = name
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
o.data.transform(Matrix.Rotation(math.radians(turn), 4, 'Z'))
co = [v.co for v in o.data.vertices]
lo = Vector([min(c[i] for c in co) for i in range(3)]); hi = Vector([max(c[i] for c in co) for i in range(3)])
k = size / max(hi - lo)
o.data.transform(Matrix.Scale(k, 4) @ Matrix.Translation(-Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))))
o.data.update(); d = (hi - lo) * k
for m in o.data.materials:
    m.name = name; m.use_backface_culling = not spec.get('two_sided', False)
    for n in m.node_tree.nodes:
        if n.type == 'TEX_IMAGE' and n.image and max(n.image.size) > tex: n.image.scale(tex, tex)
bpy.context.view_layer.update()
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
bpy.ops.export_scene.gltf(filepath=f'{out}/{name}.glb', use_selection=True, export_apply=True, export_image_format='WEBP', export_image_quality=85)
G, OVER = (spec['grid'], .10) if 'grid' in spec else (.5, .15)      # the floor's squares, and how much may hang over them
def squares(v): return max(1, math.ceil((v - OVER) / G - .001)) * G
S = spec.get('scale', 1.5)                               # how much larger the room shows it than life
place = {'type': spec['type'], 'scale': S, 'footprint': spec.get('footprint') or [squares(d.x * S), squares(d.y * S)], 'front': 0, 'surface': spec.get('surface', False)}
json.dump(place, open(f'{out}/{name}.place.json', 'w'), indent='\t'); open(f'{out}/{name}.place.json', 'a').write('\n')
# the side-view icon, as the other pieces have
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 24
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; bg = w.node_tree.nodes.get('Background') or w.node_tree.nodes.new('ShaderNodeBackground'); bg.inputs[0].default_value = (1, 0.97, 0.93, 1); bg.inputs[1].default_value = 0.8
bpy.ops.object.light_add(type='SUN'); s = bpy.context.object; s.data.energy = 2.2; s.rotation_euler = (math.radians(50), 0, math.radians(-25))
sc.view_settings.view_transform = 'Standard'
cd = bpy.data.cameras.new('c'); cd.type = 'ORTHO'; cd.ortho_scale = max(d.x * 1.12, d.z * 1.12 * 141 / 68)
c = bpy.data.objects.new('c', cd); sc.collection.objects.link(c); c.location = (0, -6, d.z / 2); c.rotation_euler = (math.pi / 2, 0, 0); sc.camera = c
sc.render.resolution_x, sc.render.resolution_y = 282, 136; sc.render.film_transparent = True; os.makedirs(f'{out}/icons', exist_ok=True)
big = f'{out}/icons/{name}_big.png'; sc.render.filepath = big; bpy.ops.render.render(write_still=True)
from PIL import Image
Image.open(big).convert('RGBA').resize((141, 68), Image.LANCZOS).save(f'{out}/icons/{name}.png'); os.remove(big)
print('DONE', name, sum(len(p.vertices) - 2 for p in o.data.polygons), 'tris', [round(x, 2) for x in d], os.path.getsize(f'{out}/{name}.glb') // 1024, 'KB', place)
