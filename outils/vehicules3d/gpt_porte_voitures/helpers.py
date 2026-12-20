def mat(name,c,rough=.4,metal=0):
    m=bpy.data.materials.new(name);m.diffuse_color=(*c,1);m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF');p.inputs['Base Color'].default_value=(*c,1);p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
    return m
# Helpers
def mesh(name,verts,faces,material,smooth=True):
    m=bpy.data.meshes.new(name);m.from_pydata(verts,[],faces);m.update()
    o=bpy.data.objects.new(name,m);bpy.context.collection.objects.link(o);o.data.materials.append(material)
    if smooth:
        for p in m.polygons:p.use_smooth=True
    return o
def curve(name,pts,r,m,closed=False):
    d=bpy.data.curves.new(name,'CURVE');d.dimensions='3D';d.resolution_u=1;d.bevel_depth=r;d.bevel_resolution=1;d.resolution_u=2
    s=d.splines.new('POLY');s.points.add(len(pts)-1)
    for p,v in zip(s.points,pts):p.co=(*v,1)
    s.use_cyclic_u=closed
    o=bpy.data.objects.new(name,d);bpy.context.collection.objects.link(o);o.data.materials.append(m);return o
def uv(name,loc,scale,m):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=10,location=loc);o=bpy.context.object;o.name=name;o.scale=scale;o.data.materials.append(m)
    for p in o.data.polygons:p.use_smooth=True
    return o
def box(name,loc,dim,m,bevel=.02):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=name;o.dimensions=dim;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(m)
    if bevel:
        b=o.modifiers.new('Arrondi','BEVEL');b.width=bevel;b.segments=3
        o.modifiers.new('Normales','WEIGHTED_NORMAL')
    return o
def interp(rows,x):
    if x<=rows[0][0]:return rows[0][1:]
    if x>=rows[-1][0]:return rows[-1][1:]
    for i in range(len(rows)-1):
        a,b=rows[i],rows[i+1]
        if a[0]<=x<=b[0]:
            t=(x-a[0])/(b[0]-a[0])
            p=rows[max(0,i-1)];n=rows[min(len(rows)-1,i+2)]
            dx=b[0]-a[0]
            vals=[]
            for j in range(1,len(a)):
                m0=(b[j]-p[j])/(b[0]-p[0])*dx
                m1=(n[j]-a[j])/(n[0]-a[0])*dx
                vals.append((2*t**3-3*t*t+1)*a[j]+(t**3-2*t*t+t)*m0+(-2*t**3+3*t*t)*b[j]+(t**3-t*t)*m1)
            return vals
def sgnpow(v,e):return math.copysign(abs(v)**e,v)
def loft(name,rings,material):
    verts=[p for ring in rings for p in ring];n=len(rings[0]);f=[]
    for i in range(len(rings)-1):
        for j in range(n):f.append((i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j))
    f.extend([tuple(reversed(range(n))),tuple((len(rings)-1)*n+j for j in range(n))])
    o=mesh(name,verts,f,material)
    bpy.ops.object.select_all(action='DESELECT');bpy.context.view_layer.objects.active=o;o.select_set(True);bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT');o.select_set(False)
    return o
