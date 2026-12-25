"""Sintesis SFX & musik asli dengan modul `aud` Blender -> assets/audio/*.ogg"""
import aud, os
ROOT = globals().get("ROOT") or "/Users/macminim1/Documents/project/dosensim"
D = ROOT+"/assets/audio/"; os.makedirs(D, exist_ok=True); R = 44100
hz = lambda m: 440*2**((m-69)/12)
def tone(m, t, v=.3, w="triangle", rel=.7):
    s = getattr(aud.Sound,w)(hz(m),R).limit(0,t).volume(v)
    return s.fadein(0,min(.008,t/4)).fadeout(t*(1-rel),t*rel)
def seq(ev, total):
    m = aud.Sound.silence(R).limit(0,total)
    for t,s in ev: m = m.mix(s.delay(t))
    return m.limit(0,total)
def save(n,s):
    s.rechannel(1).write(D+n+".ogg", R, 1, aud.FORMAT_S16, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 128000)
FX = {
 "klik": ([(0,tone(84,.05,.4,"square",.9))],.08),
 "koin": ([(0,tone(88,.08,.3)),(.07,tone(93,.28,.3))],.4),
 "dung": ([(0,tone(48,.35,.6,"sine",.95)),(0,tone(60,.18,.25)),(.02,tone(72,.1,.15))],.4),
 "benar": ([(0,tone(76,.09)),(.08,tone(83,.2))],.32),
 "salah": ([(0,tone(52,.14,.3,"sawtooth")),(.13,tone(47,.25,.3,"sawtooth"))],.42),
 "lempar": ([(i*.02,tone(60+i*2,.05,.15)) for i in range(10)],.3),
 "rekrut": ([(0,tone(72,.1)),(.09,tone(76,.1)),(.18,tone(79,.25))],.5),
 "wisuda": ([(0,tone(67,.16)),(.16,tone(72,.16)),(.32,tone(76,.16)),(.48,tone(79,.6)),(.48,tone(72,.6,.2)),(.48,tone(64,.6,.2))],1.2),
 "naik_level": ([(i*.07,tone(60+n,.25,.25)) for i,n in enumerate((0,4,7,12,16,19,24))],.9),
 "stempel": ([(0,tone(31,.6,.9,"sine",.95)),(0,tone(38,.3,.5,"square",.95)),(.01,tone(26,.8,.7,"sine",.95))],.9),
 "bel": ([(i*.09,tone(90 if i%2 else 86,.1,.25)) for i in range(8)],.85),
 "festival": ([(i*.12,tone(n,.2,.28,"square")) for i,n in enumerate((67,67,67,72,76,72,76,79))],1.3),
 "langka": ([(i*.08,tone(n,.5,.2)) for i,n in enumerate((72,79,84,88))],.9),
 "legenda": ([(i*.1,tone(n,.8,.2)) for i,n in enumerate((60,67,72,76,79,84))],1.5),
 "mitos": ([(i*.12,tone(n,1.2,.2,"sine")) for i,n in enumerate((57,64,69,73,76,81,85,88))],2.4),
 "wush": ([(i*.015,tone(90-i*3,.05,.1,"sine")) for i in range(16)],.32),
}
for n,(ev,t) in FX.items(): save(n, seq(ev,t))
def loop(bpm, bars, lead, name, w="triangle"):
    b = 60/bpm; ch = [(57,60,64,67),(53,57,60,64),(48,55,60,64),(55,59,62,65)]; ev = []
    for bar in range(bars):
        c = ch[bar%4]; t0 = bar*4*b
        for n in c: ev.append((t0, tone(n,3.6*b,.06,"triangle",.6)))
        for k in (0,2.5): ev.append((t0+k*b, tone(c[0]-24,.9*b,.28,"sine",.5)))
        for k in range(4):
            if k%2 == 0: ev.append((t0+k*b, tone(33,.14,.5,"sine",.95)))
            ev.append((t0+(k+.5)*b, tone(108,.03,.04,"square",.95)))
        for k,i in enumerate(lead[bar%len(lead)]):
            if i is not None: ev.append((t0+k*b*.5, tone(c[i%4]+12*(1+i//4),.45*b,.1,w)))
    save(name, seq(ev, bars*4*b))
N=None
loop(78,4,[(2,N,3,N,N,4,N,2),(N,3,N,2,1,N,N,N)],"musik_santai")
loop(122,4,[(0,2,3,4,N,3,2,N),(4,N,3,2,3,N,5,4)],"musik_kelas","square")
print("audio", len(os.listdir(D)))
