"""Membangun semua model dari models.txt di Blender, menyimpan .blend + .glb, dan
mengekspor geometri ke game/shared/Models.lua (dibaca kembali dari scene, jadi editan di Blender ikut)."""
import bpy, bmesh, math, os
from mathutils import Matrix, Euler, Vector
ROOT = globals().get("ROOT") or "/Users/macminim1/Documents/project/dosensim"
PAL = dict(wh="F7F7F2",bk="23252E",gy="A9B0BC",dg="565C6B",rd="F0483E",**{"or":"FF8A2B"},ye="FFD23F",gn="4CC45E",dgn="24784A",bl="2F7DEB",nv="27356B",sk="7FD8FF",pu="8E5BEF",pk="FF7EB6",br="80502F",lb="D6A062",cr="FFEFD0",gd="F5B829",te="1FB5A6",mn="9BE8B8")
MAT = dict(n="Neon", g="Glass", w="WoodPlanks", m="Metal", f="Fabric", r="Grass")
T = Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))  # Roblox -> Blender
TI = T.inverted()

def reset():
    # hanya objek buatan skrip ini (koleksi DS_*) dan kubus/kamera/lampu bawaan yang dibuang
    for c in list(bpy.data.collections):
        if c.name.startswith("DS_"):
            for o in list(c.objects): bpy.data.objects.remove(o)
            bpy.data.collections.remove(c)
    for n in ("Cube", "Camera", "Light"):
        o = bpy.data.objects.get(n)
        if o: bpy.data.objects.remove(o)
    for blk in (bpy.data.meshes, bpy.data.materials):
        for d in list(blk):
            if d.users == 0: blk.remove(d)

def lin(h):
    f = lambda v: v/12.92 if v <= .04045 else ((v+.055)/1.055)**2.4
    return tuple(f(int(h[i:i+2],16)/255) for i in (0,2,4))

def material(col, m):
    name = "M_%s_%s" % (col, m or "p")
    mt = bpy.data.materials.get(name)
    if mt: return mt
    mt = bpy.data.materials.new(name); mt.use_nodes = True
    r,g,b = lin("6B4A2B" if col == "@" else PAL[col])
    bs = next(n for n in mt.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bs.inputs["Base Color"].default_value = (r,g,b,1)
    bs.inputs["Roughness"].default_value = .25 if m in ("m","g") else .6
    if m == "m": bs.inputs["Metallic"].default_value = .7
    if m == "g": bs.inputs["Alpha"].default_value = .45
    if m == "n":
        bs.inputs["Emission Color"].default_value = (r,g,b,1); bs.inputs["Emission Strength"].default_value = 1.6
    mt.diffuse_color = (r,g,b, .45 if m == "g" else 1)
    return mt

def shape(kind):
    name = "DSU_"+kind
    me = bpy.data.meshes.get(name)
    if me: return me
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    if kind == "B": bmesh.ops.create_cube(bm, size=1)
    elif kind == "C": bmesh.ops.create_cone(bm, cap_ends=True, segments=20, radius1=.5, radius2=.5, depth=1)
    elif kind == "S": bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=10, radius=.5)
    else:  # baji: sisi tinggi di +Z Roblox
        v = [bm.verts.new(T @ Vector(p)) for p in ((-.5,-.5,-.5),(.5,-.5,-.5),(.5,-.5,.5),(-.5,-.5,.5),(-.5,.5,.5),(.5,.5,.5))]
        for f in ((0,1,2,3),(3,2,5,4),(0,4,5,1),(0,3,4),(1,5,2)): bm.faces.new([v[i] for i in f])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free(); me.use_fake_user = True
    for p in me.polygons: p.use_smooth = kind in "CS" and len(p.vertices) <= 4
    return me

def parse():
    cat = None; out = []
    for ln in open(ROOT+"/tools/blender/models.txt"):
        ln = ln.strip()
        if not ln or ln[0] == "#": continue
        if ln[0] == "[": cat = ln[1:-1]; continue
        name, body = ln.split(":",1); prims = []
        for p in body.split(";"):
            t = p.split()
            if not t: continue
            opt = dict(q.split("=") for q in t[8:])
            prims.append((t[0], [float(v) for v in t[1:7]], t[7], opt))
        out.append((cat, name.strip(), prims))
    return out

def build():
    models = parse(); cols = {}; count = {}
    for cat, name, prims in models:
        if cat not in cols:
            cols[cat] = bpy.data.collections.new("DS_"+cat); bpy.context.scene.collection.children.link(cols[cat]); count[cat] = 0
        i = count[cat]; count[cat] += 1
        root = bpy.data.objects.new("DS_"+name, None); root.empty_display_size = .5
        ci = list(cols).index(cat)
        big = cat == "building"
        root.location = ((i % 4)*70, (i//4)*110 + ci*200, 0) if big else ((i % 6)*12, (i//6)*16 + ci*200, 0); root["cat"] = cat; root["order"] = i
        cols[cat].objects.link(root)
        for k,(kind,(x,y,z,w,h,d),col,opt) in enumerate(prims):
            base = shape(kind)
            o = bpy.data.objects.new("%s.%02d" % (name,k), base); cols[cat].objects.link(o); o.parent = root
            rx,ry,rz = [math.radians(float(v)) for v in opt.get("r","0,0,0").split(",")]
            rr = Euler((rx,ry,rz),"XYZ").to_matrix().to_4x4()
            cy = y + h/2
            o.matrix_local = T @ Matrix.Translation((x,cy,z)) @ rr @ TI @ Matrix.Diagonal((w,d,h,1))
            o["kind"] = kind; o["col"] = col; o["mat"] = opt.get("m",""); o["tag"] = opt.get("t",""); o["k"] = k
            if not o.material_slots: base.materials.append(None)
            o.material_slots[0].link = "OBJECT"; o.material_slots[0].material = material(col, opt.get("m",""))
            if kind in "BW":
                b = o.modifiers.new("Bevel","BEVEL"); b.width = .06; b.segments = 1; b.limit_method = "ANGLE"
    return models

def fmt(v):
    s = ("%.3f" % v).rstrip("0").rstrip("."); return "0" if s in ("-0","") else s

def export_lua(models):
    L = ["--!strict","-- DIBUAT OTOMATIS dari Blender oleh tools/blender/build_models.py. Jangan disunting langsung.",
         "-- {bentuk, x, y, z, lebar, tinggi, dalam, warna, material, tag, rx, ry, rz} (sudut dalam derajat, pusat benda)",
         "local M: { [string]: { { any } } } = {"]
    n = 0
    bpy.context.view_layer.update()
    for cat, name, _ in models:
        root = bpy.data.objects["DS_"+name]; rows = []
        for o in sorted(root.children, key=lambda o:o["k"]):
            loc, rot, sc = o.matrix_local.decompose()
            p = TI @ loc; R = (TI @ rot.to_matrix().to_4x4() @ T).to_euler("XYZ")
            col = o["col"]; e = [math.degrees(a) for a in R]
            row = ['"%s"' % o["kind"]] + [fmt(v) for v in (p.x,p.y,p.z,sc.x,sc.z,sc.y)]
            row += ['"%s"' % ("@" if col=="@" else PAL[col]), '"%s"' % MAT.get(o["mat"],""), '"%s"' % o["tag"]]
            if max(abs(a) for a in e) > .01: row += [fmt(a) for a in e]
            rows.append("{"+",".join(row)+"}"); n += 1
        L.append("\t%s = {%s}," % (name, ",".join(rows)))
    L += ["}","return M",""]
    open(ROOT+"/game/shared/Models.lua","w").write("\n".join(L))
    return n

reset(); _models = build(); _n = export_lua(_models)
print("models", len(_models), "prims", _n)
