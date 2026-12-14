# Sons de l'animation « Évolution » : un fichier par ambiance, calé sur l'animation (vague 0,45 → 1,45 s, révélation 1,55 s)
import numpy as np, wave, sys
SR=44100; D=3.6; N=int(SR*D); R=1.55; rng=np.random.default_rng(7)
def piste(): return np.zeros((N,2))
def met(p,t,s,v=1,pan=0):
    i=int(t*SR); n=min(len(s),N-i)
    if n>0: p[i:i+n,0]+=s[:n]*v*np.cos((pan+1)*np.pi/4); p[i:i+n,1]+=s[:n]*v*np.sin((pan+1)*np.pi/4)
def modal(f,parts,dur,att=.002):
    t=np.arange(int(dur*SR))/SR; s=sum(a*np.sin(2*np.pi*f*r*t+rng.random()*.5)*np.exp(-t/d) for r,a,d in parts if f*r<17000)
    return s*np.minimum(1,t/att)*np.minimum(1,(dur-t)/.03)
verre=lambda f,d=1.: modal(f,[(1,1,.45*d),(2.0,.12,.3*d),(2.76,.3,.18*d),(5.4,.12,.07*d)],1.8*d,.003)
marimba=lambda f,d=1.: modal(f,[(1,1,.28*d),(3.93,.28,.07),(9.2,.1,.025)],1.1*d,.0015)
metal=lambda f,d=1.: modal(f,[(1,.8,.6*d),(1.51,.5,.45*d),(2.03,.6,.4*d),(2.74,.5,.25*d),(3.42,.35,.18*d),(4.6,.3,.1*d),(6.3,.25,.05*d)],2*d,.0008)
def bande(x,f0,f1=None,q=1.):  # filtre passe-bande à fréquence variable
    n=len(x); f=np.geomspace(f0,f1 or f0,n); g=np.tan(np.pi*np.minimum(f,18000)/SR); k=1/q; a=b=0.; y=np.empty(n)
    for i in range(n):
        gi=g[i]; h=1/(1+gi*(gi+k)); v1=h*(a+gi*(x[i]-b)); v2=b+gi*v1; a=2*v1-a; b=2*v2-b; y[i]=v1*k
    return y
def bruit(d): return rng.standard_normal(int(d*SR))
def souffle(d,f0,f1,q=1.2,pic=.75):
    t=np.linspace(0,1,int(d*SR)); e=np.where(t<pic,(t/pic)**2,((1-t)/(1-pic))**1.5); return bande(bruit(d),f0,f1,q)*e
def tambour(f=70,d=.5,cl=.25):
    t=np.arange(int(d*3*SR))/SR; ph=2*np.pi*np.cumsum(f*(1+1.6*np.exp(-t/.03)))/SR
    s=np.sin(ph)*np.exp(-t/d*2.2); c=bande(bruit(.06),900,400,.8)*np.exp(-np.arange(int(.06*SR))/SR/.012); s[:len(c)]+=c*cl*4; return s*np.minimum(1,(d*3-t)/.05)
def corde(f,d=1.2,br=.5):  # corde pincée (Karplus-Strong)
    n=int(d*SR); L=int(SR/f); b=rng.uniform(-1,1,L); b=br*b+(1-br)*np.roll(b,1); b=np.convolve(b,np.ones(3)/3,'same'); y=np.empty(n)
    for i in range(0,n,L):
        m=min(L,n-i); y[i:i+m]=b[:m]; b=.996*(.5*b+.5*np.roll(b,1))
    return y*np.minimum(1,np.linspace(d/.15,0,n))
def clac(f):  # deux briques qui s'emboîtent
    t=np.arange(int(.09*SR))/SR
    return modal(f,[(1,1,.012),(1.83,.7,.008),(3.1,.4,.004)],.09,.0004)+bande(bruit(.09),f*2,f*1.4,1.)*np.exp(-t/.006)*2
def reverbe(p,duree=1.2,part=.25,clair=.5):
    n=int(duree*SR); out=p.copy()
    t=np.arange(n)/SR
    for c in range(2):
        ir=rng.standard_normal(n)*np.exp(-t/(duree/5)); 
        F=np.fft.rfft(ir); f=np.fft.rfftfreq(n,1/SR); ir=np.fft.irfft(F/(1+(f/(2500+clair*7000))**2)*(f>180),n); ir[:int(.012*SR)]=0
        ir/=np.sqrt((ir**2).sum()); M=N+n; out[:,c]+=part*np.fft.irfft(np.fft.rfft(p.mean(1),M)*np.fft.rfft(ir,M),M)[:N]
    return out
doux=lambda k:k*k*(3-2*k)
def instants(n):  # n pas réguliers le long de la vague
    g=np.linspace(0,1,2000); return [.45+np.interp((i+.5)/n,doux(g),g) for i in range(n)]
H=lambda m:440*2**((m-69)/12)
PENTA=[0,2,4,7,9]
gamme=lambda base,i:H(base+12*(i//5)+PENTA[i%5])
def cristaux():
    p=piste(); met(p,.1,souffle(1.4,900,5200,.9),.10)
    for i,t in enumerate(instants(13)): met(p,t,verre(gamme(72,i),.6),.22+.012*i,(-1)**i*.45)
    for j,m in enumerate([72,79,84,88,91]): met(p,R+j*.028,verre(H(m),1.3),.42-.03*j,(j-2)*.25)
    met(p,R,marimba(H(48),1.8),.6); met(p,R,marimba(H(60),1.4),.35); return reverbe(p,1.6,.34,.8)
def bois():
    p=piste()
    for i,t in enumerate(instants(11)): met(p,t,marimba(gamme(57,i)),.45,(-1)**i*.35)
    for m,v in [(60,.8),(67,.5),(72,.6)]: met(p,R,marimba(H(m),1.5),v)
    for m,v in [(67,.3),(76,.6),(84,.35)]: met(p,R+.13,marimba(H(m),1.5),v,.2)
    met(p,R,tambour(82,.3,.1),.5); return reverbe(p,.8,.2,.4)
def blocs():
    p=piste()
    for i,t in enumerate(instants(24)): met(p,t+rng.uniform(-.008,.008),clac(rng.uniform(900,1250)*(1+i*.028)),.5+.012*i,rng.uniform(-.6,.6))
    met(p,R,clac(620),1.5); met(p,R+.004,clac(1500),.8); met(p,R,tambour(95,.28,.5),.8)
    for j,m in enumerate([67,72,76,79]): met(p,R+.06+j*.05,corde(H(m),1.5,.45),.5,(j-1.5)*.3)
    return reverbe(p,.6,.16,.5)
def magie():
    p=piste(); n=int(2.6*SR); t=np.arange(n)/SR; env=np.where(t<1.25,(t/1.25)**2,np.exp(-(t-1.25)/.45))
    for m in [60,67,72,74,79]:
        for c,dt in ((0,-.0022),(1,.0026)):
            f=H(m)*(1+dt); s=sum(np.sin(2*np.pi*f*h*t+rng.random()*6)/h**1.8*np.minimum(1,(.35+env)**h) for h in range(1,6)); i=int(.3*SR); p[i:i+n,c]+=s*env*.085
    met(p,.2,souffle(1.45,2500,9000,.7,.9),.10)
    for i in range(10): met(p,1.0+i*.055,corde(gamme(72,i),1.6,.35),.24+.01*i,-.6+i*.13)
    for j,m in enumerate([60,67,76,84]): met(p,R+j*.02,corde(H(m),2,.3),.55)
    met(p,R,verre(H(84),1.2),.16); return reverbe(p,2.2,.42,.7)
def puissance():
    p=piste(); met(p,.1,souffle(1.5,120,900,.8,.93),.9)
    n=int(1.45*SR); t=np.arange(n)/SR; s=np.sin(2*np.pi*np.cumsum(np.geomspace(42,95,n))/SR)*(t/1.45)**2*np.minimum(1,(1.45-t)/.02); met(p,.1,s,.5)
    for tt,f,v in [(.45,62,.45),(.78,68,.55),(1.03,76,.65),(1.2,84,.7),(1.33,92,.75)]: met(p,tt,tambour(f,.3,.2),v,rng.uniform(-.3,.3))
    met(p,R,tambour(52,.9,.5),1.5); met(p,R,metal(210,1.2),.22); met(p,R,souffle(.9,3000,300,.6,.02),.5)
    for m,v in [(48,.4),(55,.3),(60,.3),(64,.2)]: met(p,R+.02,corde(H(m),2,.6),v)
    return reverbe(p,1.8,.3,.3)
def forge():
    p=piste(); met(p,.2,souffle(1.35,500,2600,1.,.9),.22)
    for tt,f,v in [(.5,620,.28),(.83,700,.32),(1.08,785,.36)]: met(p,tt,metal(f,.45),v,.2); met(p,tt,tambour(120,.12,.6),.5)
    met(p,R,metal(523,1.3),.42); met(p,R,metal(1046,.9),.16,-.3); met(p,R,tambour(70,.5,.5),1.)
    for j,m in enumerate([72,76,79]): met(p,R+.05+j*.05,verre(H(m),1),.2,(j-1)*.4)
    return reverbe(p,1.3,.24,.5)
for f in (cristaux,bois,blocs,magie,puissance,forge):
    p=f(); w=int(.2*SR); e=np.convolve((p**2).mean(1),np.ones(w)/w,'same'); p=p/np.sqrt(e.max())*.2
    p=np.tanh(p*1.0/.9)*.9; p=p/max(1,np.abs(p).max()/.9)
    k=int(.25*SR); p[-k:]*=np.linspace(1,0,k)[:,None]
    print(f.__name__,"crete %.2f"%np.abs(p).max(),"rms/0,2s",[round(float(np.sqrt((p[int(a*SR):int((a+.2)*SR)]**2).mean())),3) for a in np.arange(0,3.6,.2)])
    with wave.open(f"{sys.argv[1]}/{f.__name__}.wav","wb") as o: o.setnchannels(2);o.setsampwidth(2);o.setframerate(SR);o.writeframes((p*32767).astype('<i2').tobytes())
