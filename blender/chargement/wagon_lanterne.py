# Écran de chargement (ReplicatedFirst › ChargementJeu) : rendus du wagon vu de côté, avec son mât et sa petite lanterne.
# Part de Wagon.blend (le wagon d'Owen), ajoute le mât (arrière gauche) et la lanterne, éclaire la caisse avec la
# vraie lumière de la lanterne, puis rend sur fond transparent (Cycles, caméra orthographique de côté) :
#   out/caisse.png (caisse + mât, sans roues), out/roue_ar.png, out/roue_av.png (éclairées), out/roue_plate.png
#   (sans la lanterne : c'est elle qui tourne), out/lanterne.png, out/points.json (pivot, verre, centres des roues).
# Lancer : "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b blender/chargement/Wagon.blend --python blender/chargement/wagon_lanterne.py
# (-- --essai : rendu rapide à moitié taille ; -- caisse roue lanterne : seulement ces rendus)
# Ensuite : python assets/chargement/atlas.py
import bpy, math, os, json, sys
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "out")
os.makedirs(OUT, exist_ok=True)
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ESSAI = "--essai" in argv
QUOI = [a for a in argv if not a.startswith("--")] or ["caisse", "roue", "lanterne"]
sc = bpy.context.scene
RX, RY = 1320, 1000
sc.render.film_transparent = True
sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = RX, RY, (50 if ESSAI else 100)
sc.cycles.samples = 48 if ESSAI else 256
sc.cycles.use_denoising = True
sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
cam = sc.camera
cam.data.type = 'ORTHO'; cam.data.ortho_scale = 4.4
cam.location = Vector((-0.3, -12, 1.6)); cam.rotation_euler = (math.radians(90), 0, 0)

M = bpy.data.materials
fer, laiton = M["Fer bleu"], M["Laiton"]
def noeuds(nom):
    m = bpy.data.materials.new(nom); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); return m, nt
def mat_emission(nom, coul, force):
    m, nt = noeuds(nom)
    e = nt.nodes.new("ShaderNodeEmission"); e.inputs[0].default_value = (*coul, 1); e.inputs[1].default_value = force
    o = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(e.outputs[0], o.inputs[0]); return m
def mat_verre():
    # verre dépoli éclairé de l'intérieur : chaud et clair au centre, orange profond sur les bords
    m, nt = noeuds("Verre lanterne")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (8.0, 0.0, 5.6)
    gr = nt.nodes.new("ShaderNodeTexGradient"); gr.gradient_type = 'SPHERICAL'
    cr = nt.nodes.new("ShaderNodeValToRGB"); el = cr.color_ramp.elements
    el[0].position = 0.0; el[0].color = (0.55, 0.12, 0.015, 1)
    el[1].position = 0.75; el[1].color = (1.0, 0.72, 0.32, 1)
    mid = el.new(0.35); mid.color = (1.0, 0.36, 0.05, 1)
    mul = nt.nodes.new("ShaderNodeMath"); mul.operation = 'MULTIPLY_ADD'; mul.inputs[1].default_value = 2.1; mul.inputs[2].default_value = 0.45
    e = nt.nodes.new("ShaderNodeEmission")
    o = nt.nodes.new("ShaderNodeOutputMaterial")
    L = nt.links.new
    L(tc.outputs["Object"], mp.inputs["Vector"]); L(mp.outputs[0], gr.inputs[0])
    L(gr.outputs["Fac"], cr.inputs[0]); L(cr.outputs[0], e.inputs[0])
    L(gr.outputs["Fac"], mul.inputs[0]); L(mul.outputs[0], e.inputs[1]); L(e.outputs[0], o.inputs[0])
    return m
verre = mat_verre()
flamme = mat_emission("Flamme", (1.0, 0.78, 0.4), 3.2)

nouveaux, lanterne = [], []
def biseau(o, w):
    b = o.modifiers.new("biseau", "BEVEL"); b.width = w; b.segments = 2; b.limit_method = 'ANGLE'
def boite(nom, centre, taille, mat, liste, bev=0.18):
    bpy.ops.mesh.primitive_cube_add(size=1, location=centre)
    o = bpy.context.object; o.name = nom; o.scale = taille
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(mat); biseau(o, min(taille) * bev); liste.append(o); return o
def cylindre(nom, centre, r, h, mat, liste, rot=(0, 0, 0), v=24):
    bpy.ops.mesh.primitive_cylinder_add(vertices=v, radius=r, depth=h, location=centre, rotation=rot)
    o = bpy.context.object; o.name = nom; o.data.materials.append(mat); biseau(o, r * 0.25)
    bpy.ops.object.shade_smooth(); liste.append(o); return o
def sphere(nom, centre, r, mat, liste, ech=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=centre, segments=24, ring_count=12)
    o = bpy.context.object; o.name = nom; o.scale = ech; o.data.materials.append(mat); bpy.ops.object.shade_smooth(); liste.append(o); return o
def tore(nom, centre, R, r, mat, liste, rot=(math.radians(90), 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, location=centre, rotation=rot, major_segments=32, minor_segments=10)
    o = bpy.context.object; o.name = nom; o.data.materials.append(mat); bpy.ops.object.shade_smooth(); liste.append(o); return o

# --- mât (plus grand et plus épais), à l'arrière (gauche), devant la face avant ---
PX, PY = -1.70, -0.98
HAUT = 3.02
cylindre("Mat", (PX, PY, (1.28 + HAUT) / 2), 0.045, HAUT - 1.28, fer, nouveaux)
sphere("Mat_Boule", (PX, PY, HAUT + 0.045), 0.065, laiton, nouveaux)
cylindre("Mat_Bague", (PX, PY, HAUT - 0.005), 0.058, 0.04, laiton, nouveaux)
for z in (1.88, 1.40):
    cylindre(f"Mat_Collier_{z}", (PX, PY, z), 0.065, 0.1, laiton, nouveaux)
    x_mur = -1.594 if z > 1.6 else -1.50
    boite(f"Mat_Attache_{z}", ((PX + x_mur) / 2, PY + 0.02, z), (abs(PX - x_mur) + 0.02, 0.06, 0.07), fer, nouveaux)
cylindre("Mat_Pied", (PX, PY, 1.27), 0.055, 0.05, laiton, nouveaux)
# bras + console (contrefiche) vers l'arrière
AX = -2.16; ZB = HAUT - 0.1
boite("Mat_Bras", ((PX + AX) / 2, PY, ZB), (abs(AX - PX) + 0.02, 0.05, 0.05), fer, nouveaux)
L_ = math.dist((PX, ZB - 0.3), (PX - 0.3, ZB))
bpy.ops.mesh.primitive_cube_add(size=1, location=(PX - 0.15, PY, ZB - 0.15), rotation=(0, math.radians(45), 0))
o = bpy.context.object; o.name = "Mat_Contrefiche"; o.scale = (L_, 0.035, 0.035); bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); o.data.materials.append(fer); nouveaux.append(o)
sphere("Mat_Bout_Bras", (AX - 0.01, PY, ZB), 0.035, laiton, nouveaux)
tore("Mat_Crochet", (AX + 0.03, PY, ZB - 0.05), 0.028, 0.009, laiton, nouveaux)
PIVOT = Vector((AX + 0.03, PY, ZB - 0.075))

# --- lanterne détaillée, pendue sous PIVOT ---
def P(x, z, y=0): return PIVOT + Vector((x, y, z))
tore("Lanterne_Anse", P(0, -0.085), 0.075, 0.011, laiton, lanterne)                      # anse en fil
cylindre("Lanterne_Cheminee", P(0, -0.135), 0.035, 0.06, fer, lanterne)
cylindre("Lanterne_Cheminee_Bord", P(0, -0.105), 0.045, 0.015, laiton, lanterne)
bpy.ops.mesh.primitive_cylinder_add(vertices=4, radius=0.19, depth=0.1, location=P(0, -0.205), rotation=(0, 0, math.radians(45)))
ch = bpy.context.object; ch.name = "Lanterne_Chapeau"; ch.data.materials.append(fer); lanterne.append(ch)
for v in ch.data.vertices:
    if v.co.z > 0: v.co.x *= 0.32; v.co.y *= 0.32
biseau(ch, 0.01)
boite("Lanterne_Plaque_Haut", P(0, -0.265), (0.27, 0.27, 0.035), laiton, lanterne)
G = 0.2; ZV = -0.42; HV = 0.27
boite("Lanterne_Verre", P(0, ZV), (G, G, HV), verre, lanterne, bev=0.02)
for sx in (-1, 1):
    for sy in (-1, 1):
        boite(f"Lanterne_Montant_{sx}{sy}", P(sx * (G / 2 + 0.008), ZV, sy * (G / 2 + 0.008)), (0.034, 0.034, HV + 0.02), fer, lanterne)
for k, x in enumerate((-0.045, 0.045)):                                                   # grille de protection
    boite(f"Lanterne_Grille_V{k}", P(x, ZV, -G / 2 - 0.012), (0.012, 0.012, HV), fer, lanterne, bev=0.2)
boite("Lanterne_Grille_H", P(0, ZV + 0.02, -G / 2 - 0.016), (G + 0.01, 0.012, 0.012), fer, lanterne, bev=0.2)
sphere("Lanterne_Flamme", P(0, ZV - 0.01, -G / 2 - 0.002), 0.026, flamme, lanterne, ech=(0.6, 0.2, 1.55))
boite("Lanterne_Plaque_Bas", P(0, ZV - HV / 2 - 0.02), (0.28, 0.28, 0.04), laiton, lanterne)
boite("Lanterne_Socle", P(0, ZV - HV / 2 - 0.055), (0.22, 0.22, 0.035), fer, lanterne)
for sx in (-1, 1):
    boite(f"Lanterne_Pied{sx}", P(sx * 0.085, ZV - HV / 2 - 0.08, -0.085), (0.04, 0.04, 0.02), laiton, lanterne)
CENTRE_VERRE = P(0, ZV)

# --- éclairage ---
for o in bpy.data.objects:
    if o.type == 'LIGHT': o.data.energy *= 0.26; o.data.color = (0.55, 0.68, 1.0)
bpy.ops.object.light_add(type='POINT', location=CENTRE_VERRE + Vector((0, -0.16, 0)))
pt = bpy.context.object; pt.name = "Lumiere_Lanterne"
pt.data.energy = 1000; pt.data.color = (1.0, 0.5, 0.15); pt.data.shadow_soft_size = 0.1
excl = bpy.data.collections.new("Mat_exclu"); incl = bpy.data.collections.new("Mat_seul")
for o in nouveaux: excl.objects.link(o); incl.objects.link(o)
pt.light_linking.receiver_collection = excl
for co in excl.collection_objects: co.light_linking.link_state = 'EXCLUDE'
bpy.ops.object.light_add(type='POINT', location=CENTRE_VERRE + Vector((0.05, -0.2, 0.05)))
pt2 = bpy.context.object; pt2.name = "Lumiere_Mat"
pt2.data.energy = 45; pt2.data.color = (1.0, 0.52, 0.16); pt2.data.shadow_soft_size = 0.1
pt2.light_linking.receiver_collection = incl
w = sc.world
if w and w.use_nodes:
    for n in w.node_tree.nodes:
        if n.type == 'BACKGROUND': n.inputs[1].default_value *= 0.08

R = []
for o in bpy.data.objects:
    p = o.parent
    while p and not p.name.startswith("Roue "): p = p.parent
    if p and o.type == 'MESH': R.append(o)
maillages = [o for o in bpy.data.objects if o.type == 'MESH']
def montre(liste):
    for o in maillages: o.hide_render = o not in liste
def rend(nom):
    sc.render.filepath = os.path.join(OUT, nom); bpy.ops.render.render(write_still=True)
if "caisse" in QUOI:
    montre([o for o in maillages if o not in R and o not in lanterne]); rend("caisse.png")
if "roue" in QUOI:
    # chaque roue avec le vrai éclairage de la lanterne ; la caisse reste là pour les ombres mais invisible à la caméra
    corps = [o for o in maillages if o not in R and o not in lanterne]
    for o in corps: o.visible_camera = False
    for l in [o for o in bpy.data.objects if o.type == 'LIGHT']:
        if hasattr(l.data, "use_shadow"): l.data.use_shadow = False
        if hasattr(l.data, "cycles") and hasattr(l.data.cycles, "cast_shadow"): l.data.cycles.cast_shadow = False
    def de(nom): return [o for o in R if o.parent and (o.parent.name == nom or (o.parent.parent and o.parent.parent.name == nom))]
    montre(de("Roue -1 -1")); rend("roue_ar.png")
    montre(de("Roue -1 1")); rend("roue_av.png")
    e1, e2 = pt.data.energy, pt2.data.energy; pt.data.energy = 0; pt2.data.energy = 0
    montre(de("Roue -1 -1")); rend("roue_plate.png")
    pt.data.energy, pt2.data.energy = e1, e2
    for o in corps: o.visible_camera = True
if "lanterne" in QUOI:
    # la lanterne seule : métal éclairé par son propre verre (Cycles) + un léger contre-jour chaud
    pt.light_linking.receiver_collection = None; pt2.data.energy = 0
    pt.location = CENTRE_VERRE + Vector((0.35, -0.45, 0.25)); pt.data.energy = 9; pt.data.color = (1.0, 0.6, 0.3)
    montre(lanterne); rend("lanterne.png")
def px(v):
    c = world_to_camera_view(sc, cam, v); return [c.x * RX, (1 - c.y) * RY]
info = {"pivot": px(PIVOT), "verre": px(CENTRE_VERRE), "roue_ar": px(bpy.data.objects["Roue -1 -1"].matrix_world.translation),
        "roue_av": px(bpy.data.objects["Roue -1 1"].matrix_world.translation), "px_par_unite": RX / 4.4}
json.dump(info, open(os.path.join(OUT, "points.json"), "w")); print("INFO", info)
if not ESSAI: bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "wagon_lanterne.blend"), copy=True)
