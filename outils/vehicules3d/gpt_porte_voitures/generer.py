import os, sys, math, json, shutil
import bpy
from math import sin,cos,pi,sqrt
from mathutils import Vector
OUT=os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(OUT,'helpers.py')).read())
# Formats, in metres; front -X, ground Z=0; glTF vertical +Y.
def clear():
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes,bpy.data.curves,bpy.data.materials,bpy.data.cameras,bpy.data.lights):
        for d in list(datablocks):
            if d.users==0:datablocks.remove(d)
def materials(c):
    global paint,chrome,rubber,rim,glass,gasket,grille,lamp,rear_lamp,seam,cream,wood,canvas,steel,frame,orange
    paint=mat('Tôle peinte',tuple(v*.68 for v in c),.37,.15)
    chrome=mat('Chrome patiné',(.57,.59,.60),.26,.75)
    rubber=mat('Pneus',(.028,.029,.026),.87)
    rim=mat('Jante crème',(.65,.56,.37),.42,.22)
    glass=mat('Vitrages opaques',(.07,.105,.115),.19,.28)
    gasket=mat('Joints',(.028,.032,.029),.71)
    grille=mat('Fond de calandre',(.025,.027,.023),.73)
    lamp=mat('Phares verre',(.80,.75,.55),.25,.10)
    rear_lamp=mat('Feux rouges',(.43,.025,.013),.28,.12)
    seam=mat('Joints carrosserie',(.045,.054,.044),.7)
    cream=mat('Crème',(.66,.56,.39),.45,.06)
    wood=mat('Bois patiné',(.29,.19,.095),.83)
    canvas=mat('Toile de bâche',(.46,.36,.225),.82)
    steel=mat('Acier galvanisé',(.37,.40,.40),.4,.62)
    frame=mat('Châssis noir',(.045,.050,.047),.65,.24)
    orange=mat('Clignotant ambre',(.7,.22,.025),.30,.10)
def zroot(name,loc=(0,0,0)):
    o=bpy.data.objects.new(name,None);bpy.context.collection.objects.link(o);o.location=loc
    return o
def parent(o,p):
    bpy.context.view_layer.update(); mw=o.matrix_world.copy();o.parent=p;o.matrix_world=mw
def rod(name,a,b,r,m,vertices=12):
    a=Vector(a);b=Vector(b);d=b-a
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=r,depth=d.length,location=(a+b)/2)
    o=bpy.context.object;o.name=name;o.rotation_euler=d.to_track_quat('Z','Y').to_euler();o.data.materials.append(m)
    for f in o.data.polygons:f.use_smooth=len(f.vertices)==4
    return o
clear()
materials((.041,.182,.148))
root=zroot('Porte_voitures')
cargo=mat('Voitures chargées',(1,1,1),.34,.12)
nt=cargo.node_tree
attr=nt.nodes.new('ShaderNodeVertexColor');attr.layer_name="Color"
nt.links.new(attr.outputs[0],nt.nodes['Principled BSDF'].inputs['Base Color'])
def b(m,x,y,z,l,w,h,r=0,n=2):
    o=box(m.name,(x,y,z),(l,w,h),m,r)
    if r:o.modifiers[0].segments=n
    return o
def beam(a,c,r=.04,m=steel):
    d=Vector(c)-Vector(a)
    o=b(m,*((Vector(c)+Vector(a))/2),r,r,d.length)
    o.rotation_euler=d.to_track_quat('Z','Y').to_euler()
def disc(m,x,y,z,r,w,n=16):
    return rod(m.name,(x,y-w/2,z),(x,y+w/2,z),r,m,n)
# Châssis, cabine et vitrage panoramique
b(frame,-3.3,0,.53,4.2,1.35,.27)
b(paint,-4.32,0,1.17,2.1,2.12,1.05,.23,5)
b(paint,-4.30,0,1.99,2.04,2.07,1.35,.29,5)
b(glass,-4.38,0,2.055,1.96,2.105,.79,.205,5)
b(paint,-4.31,0,2.51,2.11,2.14,.42,.20,5)
b(cream,-4.31,0,2.48,2.145,2.16,.06,.029)
b(chrome,-5.375,0,2.06,.04,.045,.78)
b(chrome,-5.40,0,.652,.20,2.24,.19,.075)
b(chrome,-5.37,0,1.167,.135,1.17,.879,.067)
b(grille,-5.427,0,1.167,.056,1.089,.793,.026)
for j in range(8):b(chrome,-5.46,0,.84+j*.093,.038,1.06,.032,.014,1)
for s in [-1,1]:
    b(paint,-4.986,s*.989,2.07,.126,.165,.86,.036)
    b(paint,-3.68,s*1.03,2.04,.18,.066,.84,.025)
    b(chrome,-4.31,s*1.057,1.57,1.77,.035,.038)
    b(chrome,-3.94,s*1.066,1.466,.2,.04,.042,.016)
    b(steel,-3.67,s*.97,.48,.61,.32,.071)
    b(chrome,-4.88,s*1.077,1.98,.038,.135,.032)
    b(frame,-4.88,s*1.118,2.09,.088,.064,.205,.03)
    for m,x,r in [(chrome,-5.363,.171),(lamp,-5.416,.132)]:
        rod('Optique',(x-.033,s*.791,1.08),(x+.035,s*.791,1.08),r,m,20)
    b(orange,-5.363,s*.8,1.365,.04,.13,.06,.015)
    beam((-5.392,s*.035,1.73),(-5.392,s*.53,1.87),.023,frame)
    for j in range(13):
        def arc(k):return (-4.55+.566*cos(k*pi/13),s*1.062,.478+.566*sin(k*pi/13))
        beam(arc(j),arc(j+1),.077,paint)
    b(frame,-1.583,s*.755,.405,.529,.34,.316,.07)
    for x in [-1.72,-1.46]:b(steel,x,s*.755,.405,.054,.36,.33,.016)
# Remorque, pistes jumelles et entretoises
b(frame,1.13,0,.476,8.48,1.22,.215)
for h in [.735,2.22]:
    for s in [-1,1]:
        b(steel,1.125,s*.664,h-.045,8.62,.65,.09)
        b(frame,1.125,s*.994,h-.06,8.63,.045,.128)
        b(steel,1.125,s*1.021,h+.018,8.63,.045,.055)
    for i in range(11):b(steel,-3.12+i*.848,0,h-.097,.097,2.16,.07)
for s in [-1,1]:
    y=s*1.087
    for x in [-3.11,-1.47,1.12,3.71,5.36]:
        b(steel,x,y,1.48,.10,.079,1.99)
        for z in [.74,2.17]:b(frame,x,y+s*.037,z,.145,.023,.155)
    for a,c in [(-3.11,-1.47),(-1.47,1.12),(3.71,1.12),(5.36,3.71)]:
        beam((a,y,.735),(c,y,2.164),.057)
    for z in [.61,2.12,2.46]:b(steel,1.125,y,z,8.65,.062,.047)
    for x in [-2.75,-.08,2.39,4.65]:b(orange,x,s*1.126,.62,.107,.026,.057)
    b(rear_lamp,5.456,s*.89,.48,.075,.29,.12,.02)
b(frame,5.4,0,.42,.2,2.29,.17)
for label,x,r in [('AV',-4.55,.47),('AR',-2.27,.35),('REM',4.13,.345)]:
    disc(frame,x,0,r,.088,1.99)
    for s in [-1,1]:
        p=zroot('Roue_'+label+('_G' if s<0 else '_D'),(x,s*.994,r))
        for m,f,yy,w in [(rubber,1,.965,.274),(rim,.66,1.103,.035),(frame,.49,1.124,.016),(chrome,.31,1.14,.02)]:
            o=disc(m,x,s*yy,r,r*f,w,24);parent(o,p)
        for j in range(6):
            a=j*pi/3
            parent(disc(steel,x+r*.402*cos(a),s*1.137,r+r*.402*sin(a),.019,.02,6),p)
# Citadines arrondies
colors=[(.42,.095,.059),(.55,.45,.28),(.087,.20,.30),(.236,.313,.16)]
for i,col in enumerate(colors):
    x=(-.998,3.209)[i%2];z=(.735,2.22)[i//2]
    def shell(m,rows):
        rings=[]
        for u,w,lo,hi in rows:
            rings.append([(x+u,w*sgnpow(cos(a*pi/8),.44),z+(hi+lo)/2+(hi-lo)/2*sgnpow(sin(a*pi/8),.56)) for a in range(16)])
        loft('Profil',rings,m)
    shell(cargo,[(-1.77,.54,.32,.64),(-1.69,.706,.23,.772),(-1.35,.765,.222,.82),(-.67,.77,.226,.854),(.91,.77,.22,.85),(1.54,.736,.24,.782),(1.74,.65,.31,.632)])
    shell(glass,[(-.775,.68,.77,.837),(-.395,.603,.81,1.264),(-.195,.584,.82,1.295),(.654,.572,.82,1.294),(.843,.606,.82,1.238),(1.217,.666,.766,.819)])
    b(cargo,x+.218,0,z+1.272,1.32,1.19,.13,.074)
    b(chrome,x-1.752,0,z+.357,.115,1.414,.083,.037)
    b(chrome,x+1.73,0,z+.348,.111,1.39,.076,.033)
    b(grille,x-1.772,0,z+.514,.047,.75,.178,.023)
    for s in [-1,1]:
        for a,c in [((-.735,.627,.815),(-.38,.535,1.267)),((.152,.686,.816),(.16,.562,1.27)),((1.181,.612,.789),(.817,.516,1.268))]:
            beam((x+a[0],s*a[1],z+a[2]),(x+c[0],s*c[1],z+c[2]),.058,cargo)
        b(chrome,x,s*.76,z+.67,2.78,.023,.023)
        b(rear_lamp,x+1.715,s*.58,z+.531,.077,.118,.145)
        rod('Verre',(x-1.786,s*.51,z+.596),(x-1.69,s*.51,z+.596),.088,lamp)
        for u in [-1.124,1.125]:
            disc(rubber,x+u,s*.704,z+.29,.29,.207)
            disc(rim,x+u,s*.812,z+.29,.174,.022)
            disc(chrome,x+u,s*.825,z+.29,.11,.015)
    for o in bpy.context.scene.objects:
        if o.type=='MESH' and o.active_material==cargo and not o.data.color_attributes:
            ca=o.data.color_attributes.new(name='Color',type='BYTE_COLOR',domain='CORNER')
            for v in ca.data:v.color=(*col,1)
for o in list(bpy.context.scene.objects):
    if o!=root and o.parent is None:parent(o,root)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/Porte_voitures.blend')
bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active=next(o for o in root.children if o.type=='MESH')
bpy.ops.object.convert(target='MESH')
for group in [root]+[o for o in root.children if o.type=='EMPTY']:
    for load in [False,True]:
        members=[o for o in group.children if o.type=='MESH' and (o.active_material==cargo)==load]
        if not members:continue
        bpy.ops.object.select_all(action='DESELECT')
        for o in members:o.select_set(True)
        active=members[0];bpy.context.view_layer.objects.active=active;bpy.ops.object.join()
        active.name='Laques' if load else 'Transporteur' if group==root else group.name+'_mesh'
        bpy.context.scene.cursor.location=group.matrix_world.translation;bpy.ops.object.origin_set(type='ORIGIN_CURSOR',center='MEDIAN')
bpy.ops.export_scene.gltf(filepath=OUT+'/Porte_voitures.glb',export_format='GLB',export_yup=True,export_apply=True)
def studio_render(name,L,H):
    floor=mat('Fond studio',(.63,.63,.63),.85)
    box('Fond',(0,0,-.055),(200,200,.1),floor,0)
    def look(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add(location=(-12,-12,12.1));cam=bpy.context.object;look(cam,(0,0,H*.48));cam.data.type='ORTHO';cam.data.ortho_scale=11.2;bpy.context.scene.camera=cam
    for loc,power,size in [((-6,-6,9),1150,7),((3,-3,6),650,6),((2,6,6),900,6)]:
        bpy.ops.object.light_add(type='AREA',location=loc);l=bpy.context.object;l.data.energy=power;l.data.shape='DISK';l.data.size=size;look(l,(0,0,H*.45))
    sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=64;sc.cycles.use_denoising=False;sc.world.color=(.5,.5,.5)
    sc.render.resolution_x=1440;sc.render.resolution_y=1160;sc.render.resolution_percentage=100
    sc.render.filepath=os.path.join(OUT,name+'.png');bpy.ops.render.render(write_still=True)

studio_render('Apercu',11,3.6)
