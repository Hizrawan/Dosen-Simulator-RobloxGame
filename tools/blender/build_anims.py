"""Rig mahasiswa + aksi. Tulang mengarah ke atas (roll 0) sehingga sumbu lokalnya sama dengan sumbu Roblox."""
import bpy, math
from mathutils import Euler
ROOT = globals().get("ROOT") or "/Users/macminim1/Documents/project/dosensim"
BONES = {"Torso":(0,0,0),"Head":(0,.75,0),"ArmL":(-.95,.6,0),"ArmR":(.95,.6,0),"LegL":(-.4,-.75,0),"LegR":(.4,-.75,0)}
SIT = {"LegL":(90,0,0),"LegR":(90,0,0)}
S = lambda i,n,k=1: math.sin(2*math.pi*k*i/n)
# nama: (jumlah frame @10fps, fungsi(i,n) -> {tulang: (rx,ry,rz[,px,py,pz])})
A = {
 "duduk": (24, lambda i,n: {**SIT,"Torso":(0,0,0,0,.03*S(i,n),0),"Head":(-6+3*S(i,n),6*S(i,n),0),"ArmL":(48,0,8),"ArmR":(48+8*max(0,S(i,n,3)),0,-8)}),
 "menulis":(16, lambda i,n: {**SIT,"Torso":(-8,0,0),"Head":(-22,4*S(i,n),0),"ArmL":(55,0,10),"ArmR":(58,6*S(i,n,4),-10+5*S(i,n,4))}),
 "tidur": (30, lambda i,n: {**SIT,"Torso":(-32+2*S(i,n),0,0,0,-.1,-.2),"Head":(-38+4*S(i,n),0,18),"ArmL":(80,0,28),"ArmR":(80,0,-28)}),
 "main_hp":(20, lambda i,n: {**SIT,"Torso":(-12,0,0),"Head":(-30,3*S(i,n),0),"ArmL":(82,18,0),"ArmR":(82+3*S(i,n,5),-18,0)}),
 "bertanya":(12, lambda i,n: {**SIT,"Torso":(0,0,-4*S(i,n),0,.08*abs(S(i,n)),0),"Head":(8,0,6*S(i,n)),"ArmL":(45,0,8),"ArmR":(172,0,-12+16*S(i,n,2))}),
 "ngobrol":(16, lambda i,n: {**SIT,"Torso":(0,14,0),"Head":(4*S(i,n,3),38,6*S(i,n)),"ArmL":(50+20*S(i,n,2),0,-10),"ArmR":(60-20*S(i,n,2),0,10)}),
 "nyontek":(14, lambda i,n: {**SIT,"Torso":(-6,-10,-10),"Head":(-6,-48 if i<n/2 else -4,-12 if i<n/2 else 0),"ArmL":(48,0,8),"ArmR":(50,0,-8)}),
 "ide":(12, lambda i,n: {**SIT,"Torso":(0,0,0,0,.25*abs(S(i,n)),0),"Head":(14,0,0),"ArmL":(165,0,24),"ArmR":(165,0,-24)}),
 "sorak":(10, lambda i,n: {**SIT,"Torso":(0,0,5*S(i,n),0,.45*abs(S(i,n)),0),"Head":(10,0,8*S(i,n)),"ArmL":(160+15*S(i,n,2),0,20),"ArmR":(160-15*S(i,n,2),0,-20)}),
 "kaget":(8, lambda i,n: {**SIT,"Torso":(12,0,3*S(i,n,3),0,.3*(1-i/n),0),"Head":(12,0,0),"ArmL":(120,0,40),"ArmR":(120,0,-40)}),
 "jalan":(8, lambda i,n: {"Torso":(-4,0,3*S(i,n),0,.1*abs(S(i,n)),0),"Head":(4,0,0),"LegL":(38*S(i,n),0,0),"LegR":(-38*S(i,n),0,0),"ArmL":(-34*S(i,n),0,5),"ArmR":(34*S(i,n),0,-5)}),
 "lari":(6, lambda i,n: {"Torso":(-14,0,4*S(i,n),0,.22*abs(S(i,n)),0),"Head":(10,0,0),"LegL":(62*S(i,n),0,0),"LegR":(-62*S(i,n),0,0),"ArmL":(60-60*S(i,n),0,8),"ArmR":(60+60*S(i,n),0,-8)}),
 "wisuda":(16, lambda i,n: {"Torso":(0,360*i/n,0,0,.9*abs(S(i,n)),0),"Head":(12,0,0),"LegL":(-10*S(i,n),0,0),"LegR":(10*S(i,n),0,0),"ArmL":(170,0,22),"ArmR":(170,0,-22)}),
 "berdiri":(20, lambda i,n: {"Torso":(0,0,2*S(i,n),0,.02*S(i,n),0),"Head":(3*S(i,n),10*S(i,n),0),"ArmL":(4*S(i,n),0,5),"ArmR":(-4*S(i,n),0,-5)}),
}
old = bpy.data.collections.get("DS_rig")
if old:
    for o in list(old.objects): bpy.data.objects.remove(o)
    bpy.data.collections.remove(old)
for a in list(bpy.data.actions):
    if a.name.startswith("DS_"): bpy.data.actions.remove(a)
col = bpy.data.collections.new("DS_rig"); bpy.context.scene.collection.children.link(col)
arm = bpy.data.armatures.new("DS_StudentRig"); rig = bpy.data.objects.new("DS_StudentRig", arm); col.objects.link(rig)
rig.location = (-30,0,3)
bpy.context.view_layer.objects.active = rig; rig.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
for n,(x,y,z) in BONES.items():
    b = arm.edit_bones.new(n); b.head = (x,-z,y); b.tail = (x,-z,y+.5); b.roll = 0
    if n != "Torso": b.parent = arm.edit_bones["Torso"]
bpy.ops.object.mode_set(mode="POSE")
rig.animation_data_create(); sc = bpy.context.scene; sc.render.fps = 10
out = ["--!strict","-- DIBUAT OTOMATIS dari aksi rig Blender oleh tools/blender/build_anims.py (10 fps).",
 "-- Tiap frame: {px,py,pz,qx,qy,qz,qw} per tulang.","local A: { [string]: { n: number, b: { [string]: { { number } } } } } = {"]
f3 = lambda v: ("%.3f"%v).rstrip("0").rstrip(".").replace("-0.","-.") if abs(v)>=.0005 else "0"
for name,(n,fn) in A.items():
    act = bpy.data.actions.new("DS_"+name); act.use_fake_user = True; rig.animation_data.action = act
    for i in range(n):
        pose = fn(i,n)
        for b in BONES:
            p = tuple(pose.get(b,(0,0,0))) + (0,0,0); pb = rig.pose.bones[b]
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = Euler([math.radians(v) for v in p[:3]],"XYZ").to_quaternion(); pb.location = p[3:6]
            pb.keyframe_insert("rotation_quaternion", frame=i+1); pb.keyframe_insert("location", frame=i+1)
    bones = {b:[] for b in BONES}
    for i in range(n):
        sc.frame_set(i+1)
        for b in BONES:
            q = rig.pose.bones[b].rotation_quaternion; l = rig.pose.bones[b].location
            bones[b].append("{"+",".join(f3(v) for v in (l.x,l.y,l.z,q.x,q.y,q.z,q.w))+"}")
    parts = []
    for b,fr in bones.items():
        parts.append("%s={%s}" % (b, fr[0] if len(set(fr))==1 else ",".join(fr)))
    out.append("\t%s = {n=%d,b={%s}}," % (name,n,",".join(parts)))
bpy.ops.object.mode_set(mode="OBJECT")
out += ["}","return A",""]
open(ROOT+"/game/shared/Anims.lua","w").write("\n".join(out)); print("anims", len(A))
