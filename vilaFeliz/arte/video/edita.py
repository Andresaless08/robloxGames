import subprocess, numpy as np, wave, os, sys
FF='./ffmpeg.exe'; FPS=30; SR=48000
COR='eq=contrast=1.05:brightness=0.015:saturation=1.12:gamma=1.05'
COR2='eq=contrast=1.05:brightness=0.03:saturation=1.14:gamma=1.13'
# clipe, inicio, fim, velocidade, cor
T=[('choro1',0.36,2.36,1,COR),
   ('bombeiro2',0.30,1.35,1,COR),('bombeiro2',1.60,3.75,1,COR),('bombeiro2',4.62,6.42,1,COR),
   ('policia5',0.30,1.80,1,COR),('policia5',1.97,3.12,1,COR),('policia5',3.62,5.55,1,COR),
   ('pizza5',0.05,1.35,1,COR),('pizza5',1.47,3.40,1,COR),
   ('pesca5',0.30,2.58,1,COR),
   ('corre1',0.10,1.98,1,COR),('corre1',3.44,5.62,1,COR),
   ('reforma2',0.35,11.0,1.75,COR),
   ('final4',0.03,3.96,0.88,COR2)]
if len(sys.argv)>1 and sys.argv[1]=='audio': so=True
else: so=False
t=0; pos=[]; lista=open('seg/lista.txt','w')
for i,(c,a,b,v,cor) in enumerate(T):
    nq=int(round((b-a)/v*FPS)); pos.append((t,nq/FPS,c,a,b,v)); t+=nq/FPS
    if not so:
        f=f"fps=60,setpts=(PTS-STARTPTS)/{v},fps={FPS},crop=1920:1080,{cor},format=yuv420p"
        if i==1: f+=",fade=t=in:st=0:d=0.20:color=white"
        if i==len(T)-1: f+=f",fade=t=out:st={nq/FPS-0.35}:d=0.35:color=white" if False else ''
        subprocess.run([FF,'-hide_banner','-loglevel','error','-y','-ss',str(a),'-t',str(b-a+0.3),'-i',f'clipes/{c}.mp4','-an','-vf',f,'-frames:v',str(nq),'-r',str(FPS),'-c:v','libx264','-preset','fast','-crf','12',f'seg/{i:02d}.mp4'],check=True)
    lista.write(f"file '{i:02d}.mp4'\n")
lista.close(); DUR=t
for p in pos: print(f'{p[0]:6.2f} +{p[1]:.2f} {p[2]} {p[3]}-{p[4]}')
print('total',DUR)
def le(f):
    if f.endswith('.mp4'):
        o='seg/_'+os.path.basename(f)[:-4]+'.wav'
        if not os.path.exists(o): subprocess.run([FF,'-hide_banner','-loglevel','error','-y','-i',f,'-vn','-ar',str(SR),'-ac','2',o],check=True)
        f=o
    w=wave.open(f); return np.frombuffer(w.readframes(w.getnframes()),dtype=np.int16).astype(np.float64).reshape(-1,2)/32768
mix=np.zeros((int(DUR*SR)+SR,2))
def poe(x,quando,db=0,fi=0.01,fo=0.03,ini=0,dur=None,env=None):
    a=x[int(ini*SR):]; 
    if dur is not None: a=a[:int(dur*SR)]
    a=a.copy()*10**(db/20); n=len(a)
    k=min(int(fi*SR),n); a[:k]*=np.linspace(0,1,k)[:,None]
    k=min(int(fo*SR),n); a[n-k:]*=np.linspace(1,0,k)[:,None]
    if env: 
        tt=np.arange(n)/SR; a*=(10**(np.interp(tt,[e[0] for e in env],[e[1] for e in env])/20))[:,None]
    s=int(quando*SR); s0=max(0,-s); s=max(0,s); m=min(n-s0,len(mix)-s); 
    if m>0: mix[s:s+m]+=a[s0:s0+m]
def prim(x): # onde o som comeca
    return max(0,np.argmax(np.abs(x).max(1)>0.012)/SR-0.01)
P={i:p for i,p in enumerate(pos)}
clipdb={0:5,1:3,2:3,3:3,4:7,5:7,6:7,7:9,8:9,9:1,10:3,11:5,13:4}
for i,p in P.items():
    if i in clipdb: poe(le(f'clipes/{p[2]}.mp4'),p[0],clipdb[i],0.02,0.04,p[3],p[1])
S={n:le(f'sons/{n}.wav') for n in ['fogo','agua','choro','sirene','obra','nivel','premio','vapor','splash','riso']}
# abertura: choro forte
poe(S['choro'],0.0,8,0.01,0.12,prim(S['choro']),2.0)
# bombeiro: fogo alto, sirene e agua com pressao
f0,f1,f2,f3=P[1][0],P[2][0],P[3][0],P[4][0]
poe(S['fogo'],f0,13,0.01,0.3,prim(S['fogo'])+0.1,f3-f0-0.75,env=[(0,0),(1.0,0),(2.2,-4),(4.2,-9)])
poe(S['sirene'],f0,6,0.01,0.08,prim(S['sirene']),1.10)
ag=f1+(2.37-1.60); poe(S['agua'],ag,13,0.05,0.3,prim(S['agua'])+0.05,f3-ag-0.05)
poe(S['agua'],ag,7,0.05,0.3,1.7,f3-ag-0.05)
poe(S['vapor'],f2+(5.77-4.62),4,0.01,0.3,prim(S['vapor']))
# policia: sirene
poe(S['sirene'],P[4][0]+1.12,6,0.01,0.1,prim(S['sirene']),P[6][0]+1.05-P[4][0]-1.12)
# pesca
poe(S['splash'],P[9][0]+0.4,0,0.01,0.1,prim(S['splash']))
poe(S['premio'],P[9][0]+1.1,-3,0.01,0.2,prim(S['premio']),1.6)
# correria: choro ; colo: riso
poe(S['choro'],P[10][0],2,0.01,0.15,prim(S['choro']),P[10][1])
poe(S['riso'],P[11][0]+0.65,6,0.02,0.2,prim(S['riso']),1.5)
# obra
ob=S['obra']; poe(ob,P[12][0],8,0.0,0.1,prim(ob)-0.03 if prim(ob)>0.03 else 0,P[12][1])
# final
poe(S['nivel'],P[13][0]+0.35,4,0.01,0.3,prim(S['nivel']))
# musica
A=le('musica/A1.wav'); B=le('musica/B2.wav'); ia,ib=prim(A),prim(B)
fimA=P[7][0]
poe(A,f0,-5,0.01,0.12,ia,fimA-f0,env=[(0,-3),(f3-f0-0.3,-3),(f3-f0+0.1,0),(fimA-f0,0)])
c0,c1=P[10][0],P[11][0]
poe(B,fimA,-3,0.03,0.08,ib,c0-fimA)
poe(A,c0,-3,0.01,0.08,ia+(60/148)*16*1.0,c1-c0)
poe(B,c1,-4,0.15,1.0,ib+(c1-fimA),DUR-c1,env=[(0,-2),(2.0,0),(P[12][0]-c1,0),(P[12][0]-c1+0.3,2),(DUR-c1,2)])
mix=mix[:int(DUR*SR)]
mix=np.tanh(mix*0.9)/0.9*0.89 if np.abs(mix).max()>1 else mix
mix/=max(1,np.abs(mix).max()/0.97)
w=wave.open('seg/mix.wav','wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((mix*32767).astype(np.int16).tobytes()); w.close()
subprocess.run([FF,'-hide_banner','-loglevel','error','-y','-i','seg/mix.wav','-af','loudnorm=I=-14:TP=-1.5:LRA=11','-ar','48000','seg/mix2.wav'],check=True)
subprocess.run([FF,'-hide_banner','-loglevel','error','-y','-f','concat','-safe','0','-i','seg/lista.txt','-i','seg/mix2.wav','-map','0:v','-map','1:a','-map_metadata','-1','-c:v','libx264','-preset','slow','-crf','17','-maxrate','18M','-bufsize','30M','-profile:v','high','-pix_fmt','yuv420p','-r','30','-c:a','aac','-b:a','192k','-movflags','+faststart','-shortest','video_final.mp4'],check=True)
for i,p in P.items():
    s=mix[int(p[0]*SR):int((p[0]+p[1])*SR)]; print(i,p[2],f'rms {20*np.log10(np.sqrt((s**2).mean())+1e-9):.1f} pico {np.abs(s).max():.2f}')
