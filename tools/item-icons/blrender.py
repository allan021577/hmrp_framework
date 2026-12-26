"""Render glb/<name>.glb with Blender Cycles -> rout/<name>.png (transparent, studio lit)."""
import bpy, sys, os, json, math
from mathutils import Vector

args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
ROOT = os.path.dirname(os.path.abspath(__file__))
SAMPLES = int(os.environ.get('SAMPLES', '160'))
SIZE = int(os.environ.get('SIZE', '512'))
names = args or sorted(f[:-4] for f in os.listdir(os.path.join(ROOT, 'glb')) if f.endswith('.glb'))
OUT = os.environ.get('OUT', 'rout')
os.makedirs(os.path.join(ROOT, OUT), exist_ok=True)

def surface(nt, name, r, p):
    """Material tags from the models (lib.js named()) -> real micro surface."""
    kind = next((k for k in ('stipple', 'brushed', 'cast', 'polymer', 'knurl', 'fabric', 'worn') if k in name), None)
    if not kind: return None
    tc = nt.nodes.new('ShaderNodeTexCoord')
    bump = nt.nodes.new('ShaderNodeBump')
    bump.inputs['Distance'].default_value = r * 0.004
    if kind == 'stipple':
        t = nt.nodes.new('ShaderNodeTexVoronoi'); t.inputs['Scale'].default_value = 140 / r
        nt.links.new(tc.outputs['Object'], t.inputs['Vector']); src = t.outputs['Distance']; st = 0.55
    elif kind == 'knurl':
        t = nt.nodes.new('ShaderNodeTexWave'); t.wave_type = 'BANDS'; t.inputs['Scale'].default_value = 60 / r
        nt.links.new(tc.outputs['Object'], t.inputs['Vector']); src = t.outputs['Fac']; st = 0.5
    elif kind == 'brushed':
        m = nt.nodes.new('ShaderNodeMapping'); m.inputs['Scale'].default_value = (1, 1, 60)
        nt.links.new(tc.outputs['Object'], m.inputs['Vector'])
        t = nt.nodes.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value = 60 / r; t.inputs['Detail'].default_value = 8
        nt.links.new(m.outputs['Vector'], t.inputs['Vector']); src = t.outputs['Fac']; st = 0.12
        if 'Anisotropic' in p.inputs: p.inputs['Anisotropic'].default_value = 0.5
    else:
        t = nt.nodes.new('ShaderNodeTexNoise')
        t.inputs['Scale'].default_value = {'cast': 320, 'polymer': 260, 'fabric': 420, 'worn': 90}[kind] / r
        t.inputs['Detail'].default_value = 10
        nt.links.new(tc.outputs['Object'], t.inputs['Vector']); src = t.outputs['Fac']
        st = {'cast': 0.18, 'polymer': 0.1, 'fabric': 0.35, 'worn': 0.12}[kind]
    bump.inputs['Strength'].default_value = st
    nt.links.new(src, bump.inputs['Height'])
    return bump

def enhance(mat, r):
    """Edge highlights (bevel) and fine roughness variation: what makes CG read as a real object."""
    if not mat or not mat.use_nodes: return
    nt = mat.node_tree
    for p in [n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED']:
        if not p.inputs['Normal'].is_linked:
            bev = nt.nodes.new('ShaderNodeBevel'); bev.samples = 6
            bev.inputs['Radius'].default_value = r * 0.006
            nt.links.new(bev.outputs['Normal'], p.inputs['Normal'])
            bump = surface(nt, mat.name.lower(), r, p)
            if bump: nt.links.new(bump.outputs['Normal'], bev.inputs['Normal'])
        ri = p.inputs['Roughness']
        if not ri.is_linked:
            base = ri.default_value
            tc = nt.nodes.new('ShaderNodeTexCoord')
            nz = nt.nodes.new('ShaderNodeTexNoise')
            nz.inputs['Scale'].default_value = 18.0 / r
            nz.inputs['Detail'].default_value = 6
            nt.links.new(tc.outputs['Object'], nz.inputs['Vector'])
            mr = nt.nodes.new('ShaderNodeMapRange')
            mr.inputs['To Min'].default_value = max(0.02, base * 0.8)
            mr.inputs['To Max'].default_value = min(1.0, base * 1.25 + 0.03)
            nt.links.new(nz.outputs['Fac'], mr.inputs['Value'])
            nt.links.new(mr.outputs['Result'], ri)

def area(name, loc, size, energy, color=(1, 1, 1), target=(0, 0, 0)):
    d = bpy.data.lights.new(name, 'AREA'); d.shape = 'RECTANGLE'
    d.size, d.size_y = size, size * 0.7
    d.energy, d.color = energy, color
    o = bpy.data.objects.new(name, d); bpy.context.scene.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    return o

for name in names:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    meta = json.load(open(os.path.join(ROOT, 'glb', name + '.json')))
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, 'glb', name + '.glb'))
    cam = next(o for o in sc.objects if o.type == 'CAMERA')
    sc.camera = cam
    r, dist, gz = meta['radius'], meta['dist'], meta['groundY']   # glTF Y-up -> Blender Z-up

    for m in bpy.data.materials: enhance(m, r)
    for o in sc.objects:
        if o.type == 'MESH':
            for poly in o.data.polygons: pass

    # shadow catcher floor
    bpy.ops.mesh.primitive_plane_add(size=r * 30, location=(0, 0, gz))
    floor = bpy.context.active_object; floor.is_shadow_catcher = True

    # studio: big soft key, fill, two rims, top softbox (also give the reflections)
    k = dist
    E = float(os.environ.get('EXPO', '0.35')) * k * k / 25
    # camera looks from -Y (glTF +Z): key upper-left-front, fill right, rims behind
    area('key',  (-0.8 * k, -0.7 * k, 1.0 * k), 0.9 * k, 1500 * E, (1.0, 0.97, 0.93))
    area('fill', (0.95 * k, -0.5 * k, 0.3 * k), 1.2 * k, 420 * E, (0.93, 0.96, 1.0))
    area('rimL', (-0.8 * k, 0.9 * k, 0.6 * k), 0.5 * k, 1100 * E, (0.85, 0.92, 1.0))
    area('rimR', (0.9 * k, 0.8 * k, 0.5 * k), 0.4 * k, 800 * E, (1.0, 0.95, 0.9))
    area('top',  (0.1 * k, 0.2 * k, 1.4 * k), 1.0 * k, 350 * E)

    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    bg = w.node_tree.nodes['Background']
    grad = w.node_tree.nodes.new('ShaderNodeTexGradient'); gtc = w.node_tree.nodes.new('ShaderNodeTexCoord')
    sep = w.node_tree.nodes.new('ShaderNodeSeparateXYZ'); ramp = w.node_tree.nodes.new('ShaderNodeValToRGB')
    w.node_tree.links.new(gtc.outputs['Generated'], sep.inputs[0])
    w.node_tree.links.new(gtc.outputs['Generated'], grad.inputs[0])
    w.node_tree.links.new(sep.outputs['Z'], ramp.inputs['Fac'])
    ramp.color_ramp.elements[0].color = (0.05, 0.05, 0.06, 1)
    ramp.color_ramp.elements[1].color = (0.55, 0.57, 0.6, 1)
    w.node_tree.links.new(ramp.outputs['Color'], bg.inputs['Color'])
    bg.inputs['Strength'].default_value = 0.35

    sc.render.engine = 'CYCLES'
    cy = sc.cycles
    cy.device = 'CPU'; cy.samples = SAMPLES; cy.use_denoising = True
    cy.max_bounces = 10; cy.transmission_bounces = 10; cy.glossy_bounces = 6
    cy.caustics_reflective = False; cy.caustics_refractive = False
    sc.render.film_transparent = True
    cy.film_transparent_glass = True
    cy.film_transparent_roughness = 0.1
    sc.render.resolution_x = sc.render.resolution_y = SIZE
    sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
    sc.view_settings.view_transform = os.environ.get('VT', 'Khronos PBR Neutral')
    if sc.view_settings.view_transform == 'AgX': sc.view_settings.look = 'AgX - Medium High Contrast'
    sc.render.filepath = os.path.join(ROOT, OUT, name + '.png')
    bpy.ops.render.render(write_still=True)
    print('RENDERED', name, flush=True)
