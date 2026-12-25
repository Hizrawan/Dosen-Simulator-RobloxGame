"""Antrean render: satu proses, satu gambar pada satu waktu (RAM 8 GB). Setiap pemanggilan step() merender SATU job."""
import bpy, math, os, json
from mathutils import Vector
ROOT = globals().get("ROOT") or "/Users/macminim1/Documents/project/dosensim"
QF = ROOT+"/assets/previews/queue.json"
def make_queue(size=24, only=None):
    jobs=[]
    for c in bpy.data.collections:
        if c.name.startswith("DS_") and c.name != "DS_rig" and (not only or c.name in only):
            roots=sorted([o.name for o in c.objects if o.type=="EMPTY"], key=lambda n:bpy.data.objects[n]["order"])
            if c.name=="DS_building": size=7
            for i in range(0,len(roots),size): jobs.append(dict(name="%s_%d"%(c.name[3:],i//size+1),objs=roots[i:i+size],done=False))
    json.dump(jobs,open(QF,"w")); return len(jobs)
def step():
    jobs=json.load(open(QF)); job=next((j for j in jobs if not j["done"]),None)
    if not job: return None
    sc=bpy.context.scene
    keep=set(job["objs"])
    for o in bpy.data.objects:
        r=o.parent.name if o.parent else o.name; o.hide_render = r not in keep
    pts=[o.matrix_world@Vector(c) for o in bpy.data.objects if o.type=="MESH" and not o.hide_render for c in o.bound_box]
    lo=Vector([min(p[i] for p in pts) for i in range(3)]); hi=Vector([max(p[i] for p in pts) for i in range(3)]); mid=(lo+hi)/2
    cam=bpy.data.objects.get("DS_cam") or bpy.data.objects.new("DS_cam",bpy.data.cameras.new("DS_cam"))
    if cam.name not in sc.collection.objects: sc.collection.objects.link(cam)
    cam.data.type="ORTHO"; cam.data.ortho_scale=max(hi.x-lo.x+4,(hi.y-lo.y+16)*1.5); cam.data.clip_end=2000
    front = -1  # sisi depan benda (+Z Roblox) = -Y Blender
    d=Vector((.35,front,.75)).normalized(); cam.location=mid+d*300; cam.rotation_euler=(-d).to_track_quat("-Z","Y").to_euler()
    sc.camera=cam; sc.render.engine="BLENDER_WORKBENCH"; sh=sc.display.shading; sh.light="STUDIO"; sc.view_settings.view_transform="Standard"; sc.view_settings.exposure=1.1; sh.color_type="MATERIAL"; sh.show_shadows=True; sh.show_cavity=True
    sc.render.resolution_x=1200; sc.render.resolution_y=800; sc.render.film_transparent=False
    sc.render.filepath=ROOT+"/assets/previews/%s.png"%job["name"]; bpy.ops.render.render(write_still=True)
    job["done"]=True; json.dump(jobs,open(QF,"w")); return job["name"]
