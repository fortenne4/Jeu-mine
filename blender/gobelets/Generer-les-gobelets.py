import bpy, math, sys, os, json
from pathlib import Path
from math import sin, cos, pi, radians
from mathutils import Vector

dest = Path(__file__).parent / 'Regeneration'
dest.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine='CYCLES'
sc.cycles.samples=12
sc.cycles.use_denoising=True
sc.cycles.max_bounces=4
sc.render.film_transparent=True
sc.render.image_settings.file_format='PNG'
sc.render.image_settings.color_mode='RGBA'
sc.render.resolution_percentage=100
sc.view_settings.view_transform='AgX'
sc.view_settings.look='AgX - Medium High Contrast'
sc.view_settings.exposure=0.15
try:
    prefs = bpy.context.preferences.addons['cycles'].preferences
    prefs.compute_device_type='OPTIX'
    prefs.get_devices()
    for dev in prefs.devices: dev.use = dev.type=='OPTIX'
    if any(d.use for d in prefs.devices): sc.cycles.device='GPU'
except Exception as exc: print(exc)

def rgb(h):
    return tuple(((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4))
def mat(name, color, metal, rough, coat=.18):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*rgb(color),1)
    m.metallic=metal
    m.roughness=rough
    m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=m.diffuse_color
    bs.inputs['Metallic'].default_value=metal
    bs.inputs['Roughness'].default_value=rough
    bs.inputs['Coat Weight'].default_value=coat
    return m

gold=mat('Or solaire','FFB20D',.79,.235)
glint=mat('Or poli','FFDA52',.76,.18)
amber=mat('Or antique','AC520B',.65,.32)
clay=mat('Terre cuite','B64E30',.02,.52,.06)
claylip=mat('Engobe roux','E67E48',.08,.38)
burnt=mat('Terre sombre','6C281D',.02,.68)
copper=mat('Cuivre rouge','F47038',.72,.27)
copper2=mat('Cuivre bruni','9F3920',.63,.32)
copper3=mat('Cuivre clair','FFA365',.69,.2)
silver=mat('Argent lunaire','B2C7EE',.8,.235)
ice=mat('Argent poli','EDF8FF',.83,.18)
steel=mat('Argent patine','536B9A',.69,.31)
sapphire=mat('Saphir','31BDFF',.42,.155,.48)
honey=mat('Or du roi','FFB909',.74,.22)
pale=mat('Or blanc','FFF08B',.66,.19)
bodym=[clay,copper,silver,honey]
edgem=[claylip,copper3,ice,glint]
darkm=[burnt,copper2,steel,amber]
names=['Argile','Cuivre','Argent','Or']
def radial(a,r,z):
    return (r*sin(a),-r*cos(a),z)

class Cup:
    def __init__(self):
        self.v=[]; self.faces=[]; self.mats=[]; self.materials=[]
    def vert(self,p):
        self.v.append(p)
        return len(self.v)-1
    def face(self,ids,m):
        if m not in self.materials: self.materials.append(m)
        self.faces.append(ids)
        self.mats.append(self.materials.index(m))
    def lathe(self,profile,n=48,closed=True):
        rings=[]
        for r,z,m in profile:
            ring=[self.vert(radial(2*pi*(j+.5)/n,r,z)) for j in range(n)] if r else [self.vert((0,0,z))]*n
            rings.append(ring)
        for k in range(len(rings) if closed else len(rings)-1):
            a,b=rings[k],rings[(k+1)%len(rings)]
            for j in range(n):
                ids=list(dict.fromkeys([a[j-1],a[j],b[j],b[j-1]]))
                self.face(ids,profile[k][2])
    def relief(self,points,angle,depth,edge,cap,center=None):
        def pt(p,d):
            x,z=p
            return radial(angle+x/1.26,1.485-.222*z+d,z)
        back=[self.vert(pt(p,-.023)) for p in points]
        top=[self.vert(pt(p,depth)) for p in points]
        for j in range(len(points)):
            self.face([back[j-1],back[j],top[j],top[j-1]],edge)
        self.face(back[::-1],edge)
        if center:
            peak=self.vert(pt(center,depth+.065))
            for j in range(len(points)):
                self.face([top[j-1],top[j],peak],cap if j%2 else edge)
        else:
            self.face(top,cap)
    def bead(self,a,r,z,rad,m):
        ring=[]
        n=12
        for offset,scale in [(-.03,.82),(.018,1),(.064,.8),(.091,.39)]:
            ring.append([self.vert((sin(a)*(r+offset)+cos(a)*rad*scale*cos(2*pi*j/n),-cos(a)*(r+offset)+sin(a)*rad*scale*cos(2*pi*j/n),z+rad*scale*sin(2*pi*j/n))) for j in range(n)])
        self.face(ring[0][::-1],m)
        for s,t in zip(ring,ring[1:]):
            for j in range(n): self.face([s[j-1],s[j],t[j],t[j-1]],m)
        self.face(ring[-1],m)
    def strip(self,pts,width,a,base,shine):
        # Raised tapered engraving with a central bevel
        rows=[]
        for j,(x,z) in enumerate(pts):
            q=Vector(pts[min(j+1,len(pts)-1)])-Vector(pts[max(j-1,0)])
            q.normalize()
            w=width*(.32+.68*max(0,sin(pi*j/(len(pts)-1)))**.45)
            row=[]
            for side,d in [(-1,-.024),(-1,.03),(0,.055),(1,.03),(1,-.024)]:
                xx=x-q.y*w*side; zz=z+q.x*w*side
                row.append(self.vert(radial(a+xx/1.26,1.485-.222*zz+d,zz)))
            rows.append(row)
        for u,v in zip(rows,rows[1:]):
            for j in range(5): self.face([u[j-1],v[j-1],v[j],u[j]],shine if j==2 else base)
        self.face(rows[0],base);self.face(rows[-1][::-1],base)
    def build(self,name):
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata(self.v,[],self.faces);mesh.update()
        for m in self.materials: mesh.materials.append(m)
        for face,mid in zip(mesh.polygons,self.mats):face.material_index=mid
        obj=bpy.data.objects.new(name,mesh)
        sc.collection.objects.link(obj)
        import bmesh
        bm=bmesh.new();bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        assert not any(not e.is_manifold for e in bm.edges)
        bm.to_mesh(mesh);bm.free()
        for f in mesh.polygons:
            f.use_smooth=len(f.vertices)==4 and abs(f.normal.z)<.37 and f.area>.02
        mesh.update()
        return obj

def adorn(c,i):
    if i==0:
        for a in [0,pi]:
            for s in [-1,1]:
                c.strip([(s*.89*t, .77+.55*t*t) for t in [k/12 for k in range(13)]],.023,a,amber,gold)
                for k in range(3):
                    t=.25+.27*k
                    for branch in [1,-1]:
                        x0=s*.89*t; z0=.77+.55*t*t
                        angle=(1.03 if branch==1 else -.49)+t*.65
                        dx=s*.34*cos(angle); dz=.34*sin(angle)
                        pts=[(x0+dx*u-s*dz*.079*f,z0+dz*u+s*dx*.079*f) for u,f in [(0,0),(.32,-2),(.63,-2.5),(1,0),(.66,2.4),(.38,2.2)]]
                        c.relief(pts,a,.035,glint,gold,(x0+.55*dx,z0+.55*dz))
            c.relief([(0,.89),(.13,1.13),(.10,1.28),(0,1.46),(-.10,1.28),(-.13,1.13)],a,.035,glint,gold,(0,1.18))
    if i==1:
        for j in range(14): c.bead(j*2*pi/14,1.364,.695,.126,copper3)
    if i==2:
        for a in [0,pi]:
            for s in [-1,1]:
                pts=[]
                for k in range(27):
                    t=k/26;ang=pi-1.95*pi*t;rad=.29-.22*t
                    pts.append((s*(.68+rad*cos(ang)),1.0+rad*sin(ang)))
                stem=[(s*(.075+.315*k/8),.54+.46*(k/8)**1.4) for k in range(8)]
                c.strip(stem+pts,.059,a,silver,ice)
                c.strip([(s*(.18+.91*t),.49+.26*t+.075*sin(t*pi)) for t in [k/13 for k in range(14)]],.031,a,steel,ice)
            for w,h,z,d,m1,m2 in [(.272,.372,.995,.043,steel,ice),(.174,.257,.995,.093,silver,sapphire)]:
                c.relief([(0,z-h),(w,z),(0,z+h),(-w,z)],a,d,m1,m2,(0,z))
    if i==3:
        for a in [0,pi]:
            for shrink,d,ma,mb in [(1,.041,amber,glint),(.82,.101,glint,pale)]:
                c.relief([(x*shrink,1.45+z*shrink) for x,z in [(0,.765),(-.151,.18),(-.614,0),(-.151,-.18),(0,-.765),(.151,-.18),(.614,0),(.151,.18)]],a,d,ma,mb,(0,1.45))
        for a in [-pi/2,pi/2]:
            c.relief([(0,1.14),(.16,1.45),(0,1.76),(-.16,1.45)],a,.035,amber,glint,(0,1.45))
def create(i):
    c=Cup(); b,e,d=bodym[i],edgem[i],darkm[i]
    trim = ice if i==2 else gold
    light = silver if i==2 else glint
    c.lathe([(0,2.76,d),(.625,2.76,d),(.717,2.72,d),(1.251,.275,d),(1.292,.11,d),(1.322,.024,trim),(1.36,0,trim),
        (1.483,0,trim),(1.545,.05,trim),(1.545,.151,light),(1.512,.212,trim),(1.43,.234,d),(1.427,.267,b),
        (.88,2.73,b),(.862,2.79,d),(.862,2.815,e),(.892,2.843,e),(.892,2.93,e),(.846,2.994,e),(.804,3.0,e),(.714,3.0,d),(.671,2.957,b),(0,2.957,b)],closed=False)
    def band(z,w,material,bevel,depth=.038):
        r=1.485-.222*z
        c.lathe([(r-.023,z,material),(r+depth-.018,z,material),(r+depth,z+.018,material),
                 (r+depth-.222*w,z+w-.018,bevel),(r+depth-.222*w-.018,z+w,bevel),(r-.222*w-.023,z+w,material)])
    band(.272,.08,trim,light)
    if i==1:
        band(.405,.565,copper2,copper3,.019)
        band(.411,.068,copper3,glint)
        band(.908,.068,copper3,glint)
    if i==2: band(1.37,.063,silver,ice)
    if i==3: band(2.64,.075,glint,pale)
    adorn(c,i)
    return c.build('Gobelet_'+names[i])

models=[create(i) for i in range(4)]
stats={}
for i,obj in enumerate(models):
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    obj.data.calc_loop_triangles()
    stats[names[i]]={'triangles':len(obj.data.loop_triangles),'dimensions':[round(v,3) for v in obj.dimensions]}
    bpy.ops.export_scene.gltf(filepath=str(dest/(obj.name+'.glb')),export_format='GLB',use_selection=True,export_yup=True,export_cameras=False,export_lights=False)
    bpy.ops.export_scene.fbx(filepath=str(dest/(obj.name+'.fbx')),use_selection=True,axis_forward='-Z',axis_up='Y',object_types={'MESH'},bake_anim=False,apply_unit_scale=True,use_mesh_modifiers=True,mesh_smooth_type='FACE')
    obj.select_set(False)
print('DETAILS',stats,flush=True)
(dest/'mesures.json').write_text(json.dumps(stats,indent=2))
for i,obj in enumerate(models): obj.location.x=(i-1.5)*4.15

world=bpy.data.worlds.new('Studio');sc.world=world;world.use_nodes=True
world.node_tree.nodes['Background'].inputs[0].default_value=(.24,.275,.42,1)
world.node_tree.nodes['Background'].inputs[1].default_value=.56
def light(name,pt,target,color,power,w,h):
    data=bpy.data.lights.new(name,'AREA');data.energy=power;data.color=color;data.shape='RECTANGLE';data.size=w;data.size_y=h
    obj=bpy.data.objects.new(name,data);sc.collection.objects.link(obj);obj.location=pt
    obj.rotation_euler=(Vector(target)-Vector(pt)).to_track_quat('-Z','Y').to_euler()
light('Gauche',(-6,-5,8),(0,0,1.2),(1,.86,.75),1280,8,4)
light('Reflet droit',(8,-6,5),(0,0,1.45),(.74,.87,1),1000,3,7)
light('Contre-jour',(0,4,6),(0,0,1.5),(1,.85,.67),1950,16,2)
light('Dessus',(0,0,10),(0,0,0),(1,.97,.9),850,13,3)
light('Face',(-1,-7,1),(0,0,1.45),(1,.92,.82),390,4,6)
light('Dessous',(0,-3,-5),(0,0,1),(.66,.75,1),475,14,2)
camera=bpy.data.objects.new('Vue',bpy.data.cameras.new('Vue'));sc.collection.objects.link(camera);sc.camera=camera
camera.data.type='ORTHO';camera.data.ortho_scale=16.6
def camera_angle(deg):
    a=radians(deg);camera.location=(0,-22*cos(a),1.5+22*sin(a))
    camera.rotation_euler=(Vector((0,0,1.5))-camera.location).to_track_quat('-Z','Y').to_euler()
def view(label,angle,turn):
    camera_angle(angle)
    for obj in models: obj.rotation_euler.z=radians(turn)
    sc.render.filepath=str(dest/('gob_rendu_'+label+'.png'))
    bpy.ops.render.render(write_still=True)
sc.render.resolution_x=2200
sc.render.resolution_y=585
camera_angle(16)
for obj in models: obj.rotation_euler.z=radians(12)
bpy.ops.object.select_all(action='DESELECT')
sc.render.filepath='//Apercu.png'
bpy.ops.wm.save_as_mainfile(filepath=str(dest/'Gobelets-Mine-Kingdom.blend'))
view('perspective',16,12)
view('face',0,0)
view('profil',0,90)
view('dessous',-57,15)
view('dessus',90,0)


