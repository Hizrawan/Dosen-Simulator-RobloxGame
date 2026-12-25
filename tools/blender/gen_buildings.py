"""Menulis ulang bagian [building] di models.txt: gedung kampus yang dibeli per bagian.
Koordinat gedung: pusat lantai di 0,0; depan menghadap +Z. Jalankan: python3 gen_buildings.py"""
import os
HERE = os.path.dirname(os.path.abspath(__file__))
out = {}
class P(list):
    def b(s, x, y, z, w, h, d, c, *o): s.append("B %g %g %g %g %g %g %s %s" % (x,y,z,w,h,d,c," ".join(o))); return s
    def k(s, kind, x, y, z, w, h, d, c, *o): s.append("%s %g %g %g %g %g %g %s %s" % (kind,x,y,z,w,h,d,c," ".join(o))); return s
def side(p, x, z0, z1, h, wall, trim, n=3, tag=""):
    """dinding samping sejajar Z dengan n jendela kaca berbingkai"""
    L = z1-z0; zc = (z0+z1)/2; t = [tag] if tag else []
    p.b(x,0,zc, 1.4,3.4,L, wall,*t); p.b(x,h-2.6,zc, 1.4,2.6,L, wall,*t); p.b(x,0,zc, 1.8,.9,L+.2, trim)
    gap = L/n
    for i in range(n+1): p.b(x,3.4,z0+gap*i+(.8 if i==0 else -.8 if i==n else 0), 1.4,h-6,1.6, wall,*t)
    p.b(x,3.4,zc, .35,h-6,L-1, "sk","m=g"); p.b(x,3.2,zc, 2,.4,L-1.2, "wh")
def back(p, z, w, h, wall, trim, tag=""):
    t = [tag] if tag else []
    p.b(0,0,z, w,h,1.4, wall,*t); p.b(0,0,z, w+.4,.9,1.8, trim); p.b(0,h*.62,z-.75, w,.8,.3, trim)
def front(p, z, w, h, door, wall, trim, tag=""):
    """fasad depan: etalase kaca kiri-kanan, pintu lebar di tengah"""
    t = [tag] if tag else []; sw = (w-door)/2; 
    for s in (-1,1):
        cx = s*(door/2+sw/2)
        p.b(cx,0,z, sw,2.4,1.4, wall,*t); p.b(cx,0,z+.15, sw+.1,.9,1.6, trim); p.b(cx,2.4,z, sw-1,h-4.6,.3, "sk","m=g")
        p.b(s*(door/2+.6),0,z, 1.2,h,1.7, wall,*t); p.b(s*(w/2-.7),0,z, 1.4,h,1.7, wall,*t); p.b(cx,2.4,z, .4,h-4.6,.6, "wh"); p.b(cx,2.2,z+.1, sw-1,.4,1.9, "wh")
    p.b(0,h-2.2,z, w,2.2,1.5, wall,*t); p.b(0,h-2.5,z+.5, door+2.4,.4,1.2, trim)
def hall(name, w, d, h, wall, trim, floor, fopt="", door=11, n=3):
    p = P(); p.b(0,-.1,0, w,.4,d, floor,*( [fopt] if fopt else [])); p.b(0,-.2,d/2+1.4, door+3,.35,2.6, "gy")
    side(p,-w/2+.7,-d/2,d/2,h,wall,trim,n); side(p,w/2-.7,-d/2,d/2,h,wall,trim,n); back(p,-d/2+.7,w-2.6,h,wall,trim); front(p,d/2-.8,w,h,door,wall,trim)
    out[name] = p
def slab(p, w, d, h, roof, rim, sign=True, sc="nv"):
    """atap datar + pinggiran + papan nama"""
    p.b(0,h,0, w+1.6,.7,d+1.6, roof)
    for s in (-1,1): p.b(s*(w/2+.5),h+.7,0, .8,1,d+1.8, rim); p.b(0,h+.7,s*(d/2+.5), w+1.8,1,.8, rim)
    if sign: p.b(0,h+.9,d/2+1.1, min(w-4,20),3.4,.5, sc,"t=sign"); p.b(0,h+.6,d/2+.9, min(w-4,20)+.7,4,.4, "gd")
def awn(p, w, z, y, a, b="wh", n=8, dp=3.4):
    sw = w/n
    for i in range(n): p.b(-w/2+sw*(i+.5),y,z+dp/2, sw,.3,dp, a if i%2==0 else b, "r=16,0,0")
# GEDUNG UTAMA: z -32..10, dibeli per bagian ------------------------------------
W="t=wall"; R="t=roof"; F="t=floor"
p = P(); p.b(0,-.3,-11, 52,.4,42, "lb",F); p.b(0,-.4,-11, 53.4,.35,43.4, "gy"); p.b(0,-.35,11.6, 12,.36,2.6, "gy")
p.b(0,0,-31, 52,12,2, "cr",W); p.b(0,0,-29.9, 47.6,.9,.3, "te"); p.b(0,8.8,-29.95, 47.6,.35,.12, "te")
for x in (-25,25):
    for z in (-10,9): p.k("C",x,0,z, .5,3.4,.5, "or"); p.k("C",x,2.3,z, .62,.5,.62, "wh")
out["m_lantai"] = p
p = P()
for s in (-1,1):
    side(p,s*25,-30,10,12,"cr","te",4,W); p.b(s*24.2,0,-11, .3,.9,37.6, "wh")
out["m_samping"] = p
p = P(); front(p,9,50,12,9.6,"cr","te",W); out["m_depan"] = p
p = P(); p.b(0,12,-11, 53.6,.8,43.6, "rd",R)
for s in (-1,1): p.b(s*26.4,12.8,-11, .9,1.1,44, "wh")
p.b(0,12.8,10.6, 53.8,1.1,.9, "wh"); p.b(0,12.8,-32.4, 53.8,1.1,.9, "wh"); awn(p,46,9.9,9.6,"rd",n=12)
p.b(0,12.6,11.3, 20,3.6,.5, "nv","t=sign"); p.b(0,12.3,11.1, 20.7,4.2,.4, "gd"); out["m_atap"] = p
# LAB SAINS (26x34) --------------------------------------------------------------
hall("lab_dasar",26,34,11,"wh","te","mn"); p = P(); slab(p,26,34,11,"te","wh")
p.k("C",-6,11.7,-6, 9,1.2,9, "wh"); p.k("S",-6,9.6,-6, 8.4,8.4,8.4, "sk","m=g"); p.k("C",7,11.7,-8, 2.4,6,2.4, "gy","m=m"); p.k("C",7,17.7,-8, 3,.6,3, "rd"); p.k("C",3.6,11.7,-10, 1.6,4.4,1.6, "gy","m=m")
p.k("C",7,11.7,6, .4,4,.4, "dg"); p.k("S",7,15,6, 4.4,2,4.4, "wh"); p.k("S",7,16.4,6, .8,.8,.8, "rd","m=n"); out["lab_atap"] = p
# KANTIN (26x34) -------------------------------------------------------------------
hall("kantin_dasar",26,34,10,"cr","or","lb","m=w",13); p = P(); slab(p,26,34,10,"or","cr",sc="rd"); awn(p,24,17.1,8,"or",n=8)
p.k("C",0,10.7,-3, 6,1,6, "wh"); p.k("C",0,11.7,-3, 9,2.4,9, "rd"); p.k("C",0,14.1,-3, 10.4,.6,10.4, "wh"); p.k("S",0,12.9,-3, 8.6,3.6,8.6, "ye"); p.k("S",-1.8,15.4,-2, 2.2,2.2,2.2, "br"); p.k("S",1.6,15.4,-3.6, 2.2,2.2,2.2, "br"); p.k("C",3,14.6,-4, .5,8,.5, "lb","r=0,0,-24"); p.k("C",2,14.6,-5, .5,8,.5, "lb","r=0,0,-24"); out["kantin_atap"] = p
# PERPUSTAKAAN (33x32) ---------------------------------------------------------------
hall("perpus_dasar",33,32,12,"cr","br","lb","m=w"); p = P(); slab(p,33,32,12,"br","cr",sc="br")
for s in (-1,1): p.b(s*5.2,16,0, 10.6,.7,14, "wh","r=0,0,%g"%(s*14)); p.b(s*5.4,15.2,0, 11.4,.7,15, "rd","r=0,0,%g"%(s*14))
for i in range(3):
    for s in (-1,1): p.b(s*5.2,16.75,-4+i*4, 7,.15,.8, "nv","r=0,0,%g"%(s*14))
p.b(0,12.7,0, 5,2.6,9, "br","m=w")
for x in (-13.6,-8,8,13.6): p.k("C",x,0,17.4, 1.7,12,1.7, "wh"); p.b(x,0,17.4, 2.4,.8,2.4, "wh")
p.b(0,11.6,17.2, 33,1,3.4, "wh"); out["perpus_atap"] = p
# LAPANGAN (34x32) -------------------------------------------------------------------
p = P(); p.b(0,-.1,0, 34,.35,32, "or"); p.b(0,.2,0, 31,.08,29, "gn"); p.b(0,.26,0, .4,.05,29, "wh"); p.k("C",0,.24,0, 9,.06,9, "wh"); p.k("C",0,.28,0, 8.2,.06,8.2, "gn")
for s in (-1,1): p.b(s*15.4,.26,0, .4,.05,29, "wh"); p.b(0,.26,s*14.4, 31,.05,.4, "wh"); p.b(s*12.6,.26,0, .3,.05,11, "wh")
for x in (-16.8,-8.4,0,8.4,16.8): p.b(x,0,-15.8, .5,6,.5, "nv")
for z in (-8,0,8,15.8):
    for s in (-1,1): p.b(s*16.8,0,z, .5,6,.5, "nv")
p.b(0,.8,-15.8, 33.6,4.8,.12, "sk","m=g"); p.b(0,5.7,-15.8, 34,.4,.6, "ye")
for s in (-1,1): p.b(s*16.8,.8,0, .12,4.8,31.6, "sk","m=g"); p.b(s*16.8,5.7,0, .6,.4,32, "ye")
out["lapangan_dasar"] = p
# AULA (34x36) -------------------------------------------------------------------------
hall("aula_dasar",34,36,14,"cr","pu","br","m=w",13); p = P(); p.b(0,14,0, 36,.8,38, "pu")
p.k("W",0,14.8,-9.5, 36,9,19, "pu"); p.k("W",0,14.8,9.5, 36,9,19, "pu","r=0,180,0"); p.b(0,23.4,0, 36.6,.9,1.6, "gd")
for x in (-15.6,-9.4,9.4,15.6): p.k("C",x,0,20.4, 2,14,2, "wh"); p.b(x,0,20.4, 2.8,1,2.8, "gd"); p.b(x,13,20.4, 2.8,1,2.8, "gd")
p.b(0,14,20, 36,1.2,4.6, "wh"); p.b(0,15.2,21.4, 20,4,.5, "nv","t=sign"); p.b(0,14.9,21.2, 20.8,4.6,.4, "gd"); out["aula_atap"] = p
# LAB ROBOT (33x32) ----------------------------------------------------------------------
hall("robot_dasar",33,32,12,"wh","nv","gy","m=m"); p = P(); slab(p,33,32,12,"nv","te",sc="nv")
p.b(0,12.7,-2, 7,1.6,6, "dg"); p.b(0,14.3,-2, 13,9.4,10, "wh"); p.b(0,16.6,3.1, 10.6,4.6,.4, "bk")
for s in (-1,1): p.k("S",s*2.7,17.6,3.1, 2.2,2.6,.8, "sk","m=n"); p.k("C",s*7,17,-2, 3,1.4,3, "te","r=0,0,90"); p.k("C",s*4,23.7,-2, .5,3,.5, "dg"); p.k("S",s*4,26.2,-2, 1.5,1.5,1.5, "rd","m=n")
p.b(0,15.2,3.1, 5,.6,.5, "te"); out["robot_atap"] = p
# ASRAMA (34x34) 3 lantai ---------------------------------------------------------------------
hall("asrama_dasar",34,34,11,"mn","nv","lb","m=w"); p = P()
for f in range(2):
    y = 11+f*9; p.b(0,y,0, 35,.8,35, "wh"); p.b(0,y+.8,0, 32,8.2,32, "mn" if f==0 else "cr")
    for x in (-11,-3.7,3.7,11):
        p.b(x,y+2.6,16.05, 4.4,4.4,.3, "wh"); p.b(x,y+3,16.2, 3.6,3.6,.3, "ye" if (x>0)==(f==0) else "sk"); p.b(x,y+1.6,17, 5,.9,2, "nv"); p.k("S",x-1,y+2.2,17.2, 1.3,1,1.2, "gn"); p.k("S",x+1,y+2.2,17.2, 1.3,1,1.2, "pk")
    for s in (-1,1):
        for z in (-9,0,9): p.b(s*16.05,y+2.6,z, .3,4.4,4.6, "wh"); p.b(s*16.2,y+3,z, .3,3.6,3.8, "sk")
p.b(0,29,0, 35,.8,35, "wh"); p.k("W",0,29.8,-8.7, 35,8,17.4, "nv"); p.k("W",0,29.8,8.7, 35,8,17.4, "nv","r=0,180,0"); p.b(0,37.3,0, 35.6,.8,1.4, "wh"); p.b(10,31,-8, 3,9,3, "rd"); p.b(10,40,-8, 3.6,.7,3.6, "wh")
p.b(0,8.6,17.6, 18,3,.5, "nv","t=sign"); out["asrama_atap"] = p
# TAMAN DANAU ------------------------------------------------------------------------------------
p = P(); p.b(0,-.1,0, 34,.3,34, "gn","m=r"); p.b(0,.12,14.6, 34,.12,4, "cr"); p.b(-15,.12,-1, 4,.12,30, "cr"); p.b(15,.12,-1, 4,.12,30, "cr")
for x,z in ((-16.4,16.4),(16.4,16.4),(-16.4,-16.4),(16.4,-16.4)): p.k("S",x,0,z, 2.6,2.2,2.6, "dgn")
out["taman_dasar"] = p
# LAIN-LAIN ------------------------------------------------------------------------------------------
p = P(); p.b(0,0,0, 7,3.4,4, "or"); p.b(0,3.4,.2, 7.6,.4,4.8, "wh"); p.b(0,0,2.05, 7.2,.8,.2, "wh")
for s in (-1,1): p.b(s*3.3,3.8,-1.4, .4,5,.4, "wh"); p.b(s*3.3,3.8,1.4, .4,5,.4, "wh")
awn(p,8.4,-2.4,8.8,"or",n=6,dp=5); p.b(0,9.6,1.8, 6.6,2,.4, "nv","t=sign"); p.b(-1.6,3.8,-.2, 1.9,1.5,1.5, "nv"); p.b(-1.6,4.4,.6, 1.3,.7,.1, "gn","m=n"); out["loket"] = p
p = P(); p.b(0,0,0, 2.2,.5,1.2, "gn"); p.b(0,.1,0, .5,.45,1.25, "cr"); out["uang_ikat"] = p
p = P(); p.b(-2.6,0,0, .4,5,.4, "br","m=w"); p.b(2.6,0,0, .4,5,.4, "br","m=w"); p.b(0,2.6,0, 7,3.2,.4, "ye","t=screen"); p.b(0,2.3,-.05, 7.5,3.8,.3, "bk"); out["tanda_zona"] = p
p = P()
for x in (-3,0,3): p.b(x,0,0, .5,2.8,.5, "wh")
p.b(0,1.8,0, 8,.5,.35, "or"); p.b(0,.9,0, 8,.5,.35, "wh"); out["pagar_proyek"] = p
path = os.path.join(HERE, "models.txt"); s = open(path).read(); head, old = s.split("[building]\n",1)
keep = [l for l in old.split("\n") if l.split(":")[0] in ("b_ruko","b_sekolah","b_institut","b_universitas","b_unggulan","b_legenda")]
open(path,"w").write(head+"[building]\n"+"\n".join(keep)+"\n"+"\n".join("%s: %s" % (n,"; ".join(x.strip() for x in q)) for n,q in out.items())+"\n")
print(len(out), "bagian gedung;", sum(map(len,out.values())), "prim"); print({n:len(q) for n,q in out.items()})
