import os, sys, math, json, shutil
import bpy
from math import sin,cos,pi,sqrt
from mathutils import Vector
OUT=os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(OUT,'helpers.py')).read())
# Formats, in metres; front -X, ground Z=0; glTF vertical +Y.
# Name, family, length, width, height, paint (linear RGB).

SPECS=[(line+'_'+fam,fam,*dims,(.014,.146,.066)) for line in ['moderne','elegance'] for fam,dims in zip(['citadine','berline','break','coupe','utilitaire'],(
[(3.18,1.46,1.48),(4.39,1.69,1.49),(4.55,1.69,1.58),(4.25,1.69,1.29),(4.31,1.72,1.78)] if line=='moderne' else
[(3.22,1.48,1.55),(4.26,1.70,1.58),(4.55,1.73,1.72),(4.31,1.72,1.35),(4.22,1.78,1.98)]))]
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
def revolve(name,ctr,profile,m,axis='z',n=24):
    v=[]
    for r,off in profile:
        for j in range(n):
            a=2*pi*j/n
            p=(r*cos(a),r*sin(a),off)
            if axis=='y':p=(p[0],p[2],p[1])
            if axis=='x':p=(p[2],p[0],p[1])
            v.append(tuple(ctr[k]+p[k] for k in range(3)))
    f=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(len(profile)-1) for j in range(n)]
    f.extend([tuple(reversed(range(n))),tuple((len(profile)-1)*n+j for j in range(n))])
    if name=='Pneu' or (name=='Jante' and profile[0][1]<0):f=[a[::-1] for a in f]
    return mesh(name,v,f,m)
def tyre(name,x,y,r,t,side,commercial=False,spoke=False):
    z=r;root=zroot(name,(x,y,z));c=(x,y,z)
    p=[(.60*r,-t*.47),(.80*r,-t*.51),(.96*r,-t*.39),(r,-t*.20),(r,t*.20),(.96*r,t*.39),(.80*r,t*.51),(.60*r,t*.47),(.60*r,-t*.47)]
    pieces=[revolve('Pneu',c,p,rubber,'y',36)]
    s=side or 1
    pieces.append(revolve('Jante',c,[(0,s*t*.45),(.33*r,s*t*.49),(.59*r,s*t*.53),(.62*r,s*t*.45),(.61*r,s*t*.34)],steel if commercial else rim,'y',32))
    pieces.append(uv('Moyeu',(x,y+s*t*.57,z),(.23*r,t*.13,.23*r),steel if commercial else chrome))
    if spoke:
        for i in range(12):
            a=i*pi/6
            pieces.append(rod('Rayon',(x+.13*r*cos(a),y+s*t*.57,z+.13*r*sin(a)),(x+.57*r*cos(a),y+s*t*.52,z+.57*r*sin(a)),r*.025,chrome,6))
    elif commercial:
        for i in range(6):
            a=i*pi/3
            pieces.append(uv('Écrou',(x+.33*r*cos(a),y+s*t*.56,z+.33*r*sin(a)),(.04*r,.025,.04*r),chrome))
    if side==0:
        pieces.append(revolve('Jante opposée',c,[(0,-t*.45),(.59*r,-t*.53),(.61*r,-t*.38)],steel,'y',28))
    for o in pieces:parent(o,root)
def cut_arch(obj,x,r,width):
    bpy.ops.mesh.primitive_cylinder_add(vertices=40,radius=r*1.13,depth=width*1.4,location=(x,0,r),rotation=(pi/2,0,0))
    cut=bpy.context.object;bpy.context.view_layer.objects.active=obj
    m=obj.modifiers.new('Passage roue','BOOLEAN');m.operation='DIFFERENCE';m.object=cut
    bpy.ops.object.modifier_apply(modifier=m.name);bpy.data.objects.remove(cut,do_unlink=True)
def body_loft(name,rows,exp=3.6,num=49,matl=None):
    rings=[]
    for i in range(num):
        x=rows[0][0]+i/(num-1)*(rows[-1][0]-rows[0][0]);lo,hi,w=interp(rows,x)
        rings.append([(x,w*sgnpow(cos(2*pi*j/36),2/exp),(lo+hi)/2+(hi-lo)/2*sgnpow(sin(2*pi*j/36),2/exp)) for j in range(36)])
    return loft(name,rings,matl or paint)
def body_y(rows,x,z,exp=3.6):
    lo,hi,w=interp(rows,x);t=max(-.998,min(.998,(z-(lo+hi)/2)/((hi-lo)/2)))
    return w*(1-abs(t)**exp)**(1/exp)
def cabin(name,rows,ex=5,matl=None):
    def ring(z,j):
        f,r,w=interp(rows,z);a=j*2*pi/48
        return ((f+r)/2+(r-f)/2*sgnpow(cos(a),2/ex),w*sgnpow(sin(a),2/ex),z)
    obj=loft(name,[[ring(rows[0][0]+i/25*(rows[-1][0]-rows[0][0]),j) for j in range(48)] for i in range(26)],matl or paint)
    def side(q,z,s,off):
        f,r,w=interp(rows,z);v=max(-.998,min(.998,2*q-1))
        return f+(r-f)*q,s*(w*(1-abs(v)**ex)**(1/ex)+off),z
    def end(q,z,s,off):
        f,r,w=interp(rows,z);v=max(-.998,min(.998,q))
        return ((f+r)/2+s*((r-f)/2*(1-abs(v)**ex)**(1/ex)+off),q*w,z)
    return obj,side,end
def rounded(poly,frac=.13):
    p=[]
    for i,b in enumerate(poly):
        a=poly[i-1];c=poly[(i+1)%len(poly)];u=[(1-frac)*b[j]+frac*a[j] for j in range(2)];v=[(1-frac)*b[j]+frac*c[j] for j in range(2)]
        for t in (0,.25,.5,.75,1):p.append(tuple((1-t)**2*u[j]+2*t*(1-t)*b[j]+t*t*v[j] for j in range(2)))
        q=poly[(i+1)%len(poly)]
        end=[(1-frac)*q[j]+frac*b[j] for j in range(2)]
        for t in (.25,.5,.75):p.append(tuple((1-t)*v[j]+t*end[j] for j in range(2)))
    return p
def patch(name,poly,proj,matl=None,trim=True):
    bd=rounded(poly);n=len(bd);center=tuple(sum(p[j] for p in bd)/n for j in range(2));vv=[proj(*center,.013)];ff=[]
    for i in range(1,6):
        t=i/5;vv.extend(proj(center[0]+(p[0]-center[0])*t, center[1]+(p[1]-center[1])*t,.013) for p in bd)
        if i==1:ff.extend((0,1+j,1+(j+1)%n) for j in range(n))
        else:
            a=1+(i-2)*n;b=a+n;ff.extend((a+j,b+j,b+(j+1)%n,a+(j+1)%n) for j in range(n))
    norm=Vector(proj(*center,.03))-Vector(vv[0])
    if (Vector(vv[1])-Vector(vv[0])).cross(Vector(vv[2])-Vector(vv[0])).dot(norm)<0:ff=[f[::-1] for f in ff]
    mesh(name,vv,ff,matl or glass)
    if trim:
        curve(name+' joint',[proj(*p,.017) for p in bd],.013,gasket,True)
        curve(name+' chrome',[proj(*p,.023) for p in bd],.007,chrome,True)
def rect_patch(name,a,b,lo,hi,proj):
    patch(name,[(a,lo),(b,lo),(b,hi),(a,hi)],proj)
def ellipse(name,x,y,z,ry,rz,m,r=.012):
    return curve(name,[(x,y+ry*cos(2*pi*j/48),z+rz*sin(2*pi*j/48)) for j in range(48)],r,m,True)
def front_details(x,width,z,r,style='oval',rear_x=None):
    W=width/2
    if style=='oval':
        ry=W*.55;rz=r*.43;uv('Calandre', (x,0,z),(.035,ry,rz),grille)
        ellipse('Cadre calandre',x-.025,0,z,ry,rz,chrome,.013)
        for i in range(-10,11):
            y=i*ry/10.7;h=rz*.89*sqrt(1-(y/ry)**2)
            rod('Barreau',(x-.033,y,z-h),(x-.033,y,z+h),.0055,chrome,8)
    elif style=='horizontal':
        box('Calandre',(x,0,z),(.055,W*1.10,r*1.0),grille,.035)
        for j in range(5):rod('Lame chrome',(x-.042,-W*.50,z-r*.38+j*r*.19),(x-.042,W*.50,z-r*.38+j*r*.19),.018,chrome,8)
    else:
        box('Calandre verticale',(x,0,z),(.08,W*.78,r*1.30),grille,.04)
        for j in range(7):
            y=(-.33+j*.11)*W
            rod('Barreau',(x-.05,y,z-r*.53),(x-.05,y,z+r*.53),.011,chrome,8)
        for j in [-1,0,1]:rod('Traverse',(x-.05,-W*.37,z+j*r*.35),(x-.05,W*.37,z+j*r*.35),.014,chrome,8)
    for s in (-1,1):
        uv('Cerclage phare',(x+.085,s*W*.70,z+r*.4),(.065,r*.33,r*.35),chrome)
        uv('Optique phare',(x+.032,s*W*.70,z+r*.4),(.026,r*.285,r*.29),lamp)
    curve('Pare-chocs',[(x-.08+.20*(abs(y)/(W*.92))**3,y,z-r*.78+.025) for y in [-W*.92+i*W*1.84/28 for i in range(29)]],r*.12,chrome)
    if rear_x is not None:
        for s in (-1,1):
            uv('Feu arrière serti',(rear_x,s*W*.75,z),(.033,r*.15,r*.23),chrome)
            uv('Feu rouge',(rear_x+.022,s*W*.75,z),(.020,r*.12,r*.18),rear_lamp)
        curve('Pare-chocs arrière',[(rear_x+.06-.12*(abs(y)/(W*.90))**3,y,z-r*.75) for y in [-W*.9+i*W*1.8/22 for i in range(23)]],r*.1,chrome)
        box('Plaque vierge',(rear_x+.03,0,z-.02),(.025,.24,.10),grille,.008)
def passenger(fam,L,width,H):
    W=width/2
    isvan=fam in ('utilitaire','camionnette','fourgon')
    estate=fam=='break'
    compact=fam=='citadine'; sport=fam=='coupe'
    r=.30 if compact else (.31 if sport else .345)
    if isvan:r=.35 if fam=='utilitaire' else .37
    # bonnet lower than waist; individual silhouettes, with separate roof shell.
    axis=lambda q:(q-.5)*L
    lo=r*.76; belt=H*(.49 if isvan else (.59 if sport else .60))
    round_back=.965
    zfront=belt*.86
    if fam=='fourgon':zfront=belt*.95
    units=[(.022,lo+.14,zfront*.94,.53),(.045,lo+.04,zfront,.77),(.09,lo,belt*.94,.94),(.17,lo,belt,.992),(.28,lo,belt*1.01,1),(.41,lo,belt,.99),(.58,lo,belt,.99),(.73,lo,belt,.995),(.84,lo,belt*(.99 if not compact else .95),1),(.92,lo+.025,belt*(.96 if isvan or estate else .89),.95),(.966,lo+.08,belt*(.94 if isvan or estate else .78),.80),(.98,lo+.14,belt*.68,.55)]
    if sport:units[7]=(.73,lo,belt*.98,1.0);units[8]=(.84,lo,belt*.94,1)
    if fam=='camionnette':units[2]=(.09,lo,belt*.87,.93)
    if not elegant and fam=='berline':
        units[-3:]=[(.92,lo+.025,belt*.98,.97),(.966,lo+.05,belt*.945,.91),(.98,lo+.10,belt*.85,.76)]
    if sport:units[7:]=[(.73,lo,belt,1),(.84,lo,belt*.995,1),(.93,lo+.035,belt*.91,.92),(.98,lo+.11,belt*.78,.58)]
    if isvan and elegant:units[:3]=[(.022,lo+.12,belt*.85,.70),(.044,lo+.05,belt*.95,.88),(.09,lo,belt,.98)]
    rows=[(axis(q),a,b,w*W) for q,a,b,w in units]
    main=body_loft('Coque',rows)
    front_q=.19 if compact else (.21 if sport else .18)
    rear_q=.80 if not compact else .79
    if fam=='fourgon':front_q=.17
    axles=[axis(front_q),axis(rear_q)]
    for x in axles:cut_arch(main,x,r,width)
    # Les quatre paramètres sont les limites du vitrage à la ceinture et au toit.
    f,b,u,v,ex={
    'citadine':(.24,.92,.35,.85,5.2) if elegant else (.23,.93,.35,.89,6),
    'berline':(.245,.927,.37,.715,5) if elegant else (.265,.787,.39,.69,6),
    'break':(.235,.964,.34,.92,6) if elegant else (.27,.955,.39,.901,6.6),
    'coupe':(.352,.795,.478,.68,5.1) if elegant else (.336,.935,.465,.708,4.6),
    'utilitaire':(.101,.967,.177,.939,7) if elegant else (.23,.96,.34,.928,6.6)
    }[fam]
    base=belt*(.89 if sport or compact or fam=='berline' else .93)
    z=lambda t:base+t*(H-base)
    w=.92 if isvan else .845 if sport else .89
    k=w-(.035 if isvan else .12 if sport else .078)
    config=[(0,f-.015,b,w*.97),(.18,f,b,w),(.48,(f+u)/2,(b+v)/2,(k+w)*.51),(.77,u,v,k),(.88,u+.019,v-.019,k-.035),(.96,u+.04,v-.041,k-.116),(1,u+.073,v-.075,k-.245)]
    cr=[(z(t),axis(a),axis(d),W*y) for t,a,d,y in config]
    co,side,end=cabin('Pavillon',cr,ex)
    if elegant:
        roof=mat('Pavillon ivoire',(.90,.792,.584),.32,.1)
        co.data.materials.append(roof)
        for pol in co.data.polygons:
            if pol.center.z>z(.76):pol.material_index=1
    low=z(.245 if isvan else .214);high=z(.715)
    spans={'citadine':[(.07,.59),(.625,.90)],'coupe':[(.09,.86)] if elegant else [(.09,.60),(.63,.86)],'berline':[(.065,.468),(.497,.897)],'break':[(.06,.349),(.378,.625),(.65,.933)],'utilitaire':[(.06,.325)]}[fam]
    for s in (-1,1):
        proj=lambda q,h,off:side(q,h,s,off)
        for j,(a,d) in enumerate(spans):
            rect_patch('Vitre latérale %d'%j,a,d,low,high,proj)
        if isvan:
            for i in range(13 if elegant else 2):
                if elegant:pts=[proj(.4+i*.041,z(.135+t*.53/15),.004) for t in range(16)]
                else:pts=[proj(.39+t*.51/24,z(.235+i*.3),.006) for t in range(25)]
                curve('Nervure',pts,.013,paint)
        doors=[f+(b-f)*q for q in ([.09,spans[1][0]-.015,spans[1][1]] if estate or fam=='berline' else [.09,spans[0][1]])]
        for j,q in enumerate(doors):
            x=axis(q)
            path=[]
            for h in [lo+.068+i*(belt*.94-lo-.068)/18 for i in range(19)]:
                if all((x-xx)**2+(h-r)**2>(1.14*r)**2 for xx in axles):
                    path.append((x,s*(body_y(rows,x,h)+.004),h))
            if len(path)>1:curve('Joint porte',path,.0038,seam)
            if j:
                x-=.079
                h=belt*.90
                uv('Poignée',(x,s*(body_y(rows,x,h)+.014),h),(.061,.017,.016),chrome)
        h=belt*.80 if not sport else belt*.87
        if not sport and not isvan:
            curve('Filet chrome',[(x,s*(body_y(rows,x,h)+.009),h) for x in [axis(.11+i*.79/38) for i in range(39)]],.013,chrome)
        if not elegant and fam=='berline':
            fin=body_loft('Aileron',[(axis(q),belt*.745,h*belt,y) for q,h,y in [(.69,.85,.042),(.82,1.04,.073),(.95,1.159,.062),(.975,1.155,.032)]],num=20)
            fin.location.y=s*W*.848
            curve('Crête',[(axis(q),s*W*.848,h*belt) for q,h in [(.81,1.035),(.884,1.11),(.95,1.16),(.975,1.158)]],.009,chrome)
            uv('Feu haut',(axis(.976),s*W*.848,belt*1.053),(.022,.035,.071),rear_lamp)
        if sport and elegant:
            x=axles[1]
            uv('Jupe de roue',(x,s*(W+.028),.529),(.401,.052,.188),paint)
            uv('Bossage',(axis(.205),s*.246,belt*.988),(.465,.091,.045),paint)
    for s in (-1,1):
        p=lambda q,h,off:end(q,h,s,off)
        if s==1 and isvan:
            curve('Portes arrière',[p(0,z(.04+i*.80/18),.013) for i in range(19)],.008,seam)
        else:
            rect_patch('Pare-brise' if s==-1 else 'Lunette',-.83,.83,low,high,p)
            if elegant and isvan:curve('Séparation',[p(0,low+(high-low)*i/16,.028) for i in range(17)],.014,chrome)
    for i,x in enumerate(axles):
        for s in (-1,1):tyre('Roue_'+('AV' if i==0 else 'AR')+'_'+('G' if s==-1 else 'D'),x,s*(W-.11),r,.19,s,spoke=sport)
    x=axis(.028);h=belt*.67
    front_details(x,width,h,r,'oval' if elegant or sport else 'horizontal',axis(.975))
    if elegant:
        rod('Traverse centrale',(x-.048,-W*.535,h),(x-.048,W*.535,h),.014,chrome)
        box('Pont central',(x-.054,0,h),(.039,.066,r*.865),chrome,.016)
    if not isvan:
        curve('Filet de capot',[(x,0,interp(rows,x)[1]+.005) for x in [axis(.061+i*(f-.061)/22) for i in range(23)]],.006,chrome)
    if sport and not elegant:
        uv('Prise d’air',(axis(.216),0,belt*1.004),(.257,.137,.058),paint)
        uv('Entrée',(axis(.19),0,belt*1.033),(.16,.103,.028),grille)
    if compact and not elegant:
        box('Ouverture du toit',(axis(.615),0,H-.004),(.876,.77,.024),gasket,.01)
        for i in range(5):uv('Toile repliée',(axis(.7)+i*.054,0,H+.019),(.047,.425,.036),rubber)
    if estate:
        if elegant:
            for i in range(3):
                x=axis(.47+i*.158)
                box('Cadre de ciel',(x,0,H-.006),(.535,.936,.033),chrome,.015)
                box('Ciel vitré',(x,0,H+.009),(.49,.897,.023),glass,.011)
        else:
            for s in [-1,1]:
                for q in [.445,.616,.835]:
                    rod('Pied',(axis(q),s*.475,H-.105),(axis(q),s*.475,H+.095),.016,chrome)
                rod('Lisse',(axis(.445),s*.475,H+.095),(axis(.835),s*.475,H+.095),.018,chrome)
            for i in range(9):
                x=axis(.445+i*.39/8)
                rod('Traverse',(x,-.475,H+.063),(x,.475,H+.063),.012,chrome)
                if i in (0,8):rod('Bord',(x,-.475,H+.095),(x,.475,H+.095),.016,chrome)

def create_one(spec,render=True):
    name,fam,L,W,H,col=spec;clear();materials(col)
    global elegant
    elegant=name.startswith('elegance')
    passenger(fam,L,W,H)
    root=zroot(name);root['serie']=name.split('_')[0];root['repere']='avant -X, Z vertical Blender, Y vertical Godot'
    root['famille']=fam
    bpy.context.view_layer.update()
    for o in list(bpy.context.scene.objects):
        if o!=root and o.parent is None:parent(o,root)
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active=root;root.select_set(True)
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT,'blender',name+'.blend'))
    # Optimize by individual component then merge static and pivot groups.
    for o in list(root.children_recursive):
        if o.type not in {'MESH','CURVE'}:continue
        bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.convert(target='MESH')
        o=bpy.context.object;o.data.calc_loop_triangles();n=len(o.data.loop_triangles)
        if n>180 and not o.name.startswith('Pavillon'):
            md=o.modifiers.new('Simplification','DECIMATE');md.ratio=.52 if n>600 else .72
            bpy.ops.object.modifier_apply(modifier=md.name)
    groups=[root]+[o for o in root.children if o.type=='EMPTY']
    for group in groups:
        members=[o for o in group.children if o.type=='MESH']
        if not members:continue
        bpy.ops.object.select_all(action='DESELECT')
        for o in members:o.select_set(True)
        active=members[0];bpy.context.view_layer.objects.active=active;bpy.ops.object.join()
        active.name='Carrosserie' if group==root else group.name+'_mesh'
        bpy.context.scene.cursor.location=group.matrix_world.translation;bpy.ops.object.origin_set(type='ORIGIN_CURSOR',center='MEDIAN')
    bpy.ops.object.select_all(action='DESELECT')
    for o in [root]+list(root.children_recursive):o.select_set(True)
    bpy.context.view_layer.objects.active=root
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'glb',name+'.glb'),export_format='GLB',use_selection=True,export_yup=True,export_apply=True)
    dg=bpy.context.evaluated_depsgraph_get();tri=0;points=[]
    for o in root.children_recursive:
        if o.type=='MESH':
            o.data.calc_loop_triangles();tri+=len(o.data.loop_triangles)
            points += [o.matrix_world @ Vector(v) for v in o.bound_box]
    bb=[round(max(p[i] for p in points)-min(p[i] for p in points),3) for i in range(3)]
    result={'id':name,'famille':fam,'dimensions_m_L_l_H':bb,'triangles':tri,'maillages':sum(o.type=='MESH' for o in root.children_recursive),'pivots_roues':len(groups)-1,'glb':'glb/'+name+'.glb','blend':'blender/'+name+'.blend'}
    print('MODEL_OK',json.dumps(result),flush=True)
    if render:
        studio_render(name,L,H)
    return result
def studio_render(name,L,H):
    floor=mat('Fond studio',(.63,.63,.63),.85)
    box('Fond',(0,0,-.055),(200,200,.1),floor,0)
    def look(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add(location=(-6,-6,5.9));cam=bpy.context.object;look(cam,(0,0,H*.48));cam.data.type='ORTHO';cam.data.ortho_scale=5.18;bpy.context.scene.camera=cam
    for loc,power,size in [((-6,-6,9),1150,7),((3,-3,6),650,6),((2,6,6),900,6)]:
        bpy.ops.object.light_add(type='AREA',location=loc);l=bpy.context.object;l.data.energy=power;l.data.shape='DISK';l.data.size=size;look(l,(0,0,H*.45))
    sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=20;sc.cycles.use_denoising=False;sc.world.color=(.5,.5,.5)
    sc.render.resolution_x=620;sc.render.resolution_y=490;sc.render.resolution_percentage=100
    sc.render.filepath=os.path.join(OUT,'apercus',name+'.png');bpy.ops.render.render(write_still=True)

if __name__=='__main__':
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    for spec in SPECS:
        if not args or spec[0] in args:
            info=create_one(spec)
            with open(os.path.join(OUT,'apercus',spec[0]+'.json'),'w') as f:json.dump(info,f,ensure_ascii=False,indent=2)
