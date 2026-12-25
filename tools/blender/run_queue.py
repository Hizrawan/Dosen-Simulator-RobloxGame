"""Klien antrean: kirim satu job render ke Blender (addon MCP, port 9876), tunggu selesai, baru lanjut."""
import socket, json, time, sys
ROOT="/Users/macminim1/Documents/project/dosensim"
def call(code):
    s=socket.create_connection(("127.0.0.1",9876),10); s.settimeout(600)
    s.sendall(json.dumps({"type":"execute_code","params":{"code":code}}).encode()); b=b""
    while True:
        d=s.recv(65536)
        if not d: return b
        b+=d
        try: return json.loads(b)
        except ValueError: pass
pre=open(ROOT+"/tools/blender/render_queue.py").read()
print(call(pre+"\nprint(make_queue())"))
while True:
    t=time.time(); r=call(pre+"\nprint(step())"); o=str(r.get("result",{}).get("result",r)).strip()
    print(o, "%.1fs"%(time.time()-t))
    if o=="None" or r.get("status")!="success": break
    time.sleep(.5)
