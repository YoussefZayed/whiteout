"""An original, articulated flight silhouette. Body faces into the chase (+z)."""
import numpy as np
import trimesh as tm
from math import pi,sin,cos
rng=np.random.default_rng(367)
S=np.array
def unit(a):return a/(np.linalg.norm(a,axis=-1,keepdims=True)+1e-8)

class Raven:
    def __init__(self,distant=False):
        self.parts=[]
        self.size=0
        self.distant=distant
    def add(self,v,f,n,u):
        self.parts.append((v,n,np.broadcast_to(u,(len(v),2)),f+self.size))
        self.size+=len(v)
    def volume(self,p,r,dye=0,slant=0,scale=2):
        shape=tm.creation.icosphere(subdivisions=scale-2 if self.distant else scale,radius=1.)
        v=shape.vertices.copy()
        v[:,1]+=v[:,2]*slant
        self.add(v*S(r)+p,shape.faces,unit(v/S(r)),[dye,0])
    def feather(self,a,b,r,dye=.18,bow=.055,fin=0):
        a,b=S(a),S(b)
        axis=b-a
        v=unit(np.cross(axis,[0.,1.,0.]))
        h=unit(np.cross(v,axis))
        if h[1]<0:h=-h
        verts=[]
        norm=[]
        uv=[]
        faces=[]
        sections=3 if self.distant else 8
        for i in range(sections+1):
            t=i/sections
            center=a+t*axis+h*(t*(1-t)*bow*4)
            width=max(.002,r*(.16+.88*sin(pi*t)**.39)*(1.-.24*t))
            for j in range(-1,2):
                u=abs(j)
                verts.append(center+v*j*width-h*u*width*.25+axis*(u*.078*(1.-t)))
                norm.append(unit(h+v*j*.3))
                uv.append([dye+u*.07+.127*t*t,fin+u*.32])
                if i>0 and j>-1:
                    k=len(verts)-1
                    faces.extend(((k-4,k-1,k-3),(k-3,k-1,k)))
        self.add(S(verts),S(faces),S(norm),S(uv))
    def wings(self):
        self.volume([0,.054,-.08],[.201,.216,.548],.22,.19,3)
        self.volume([0,.158,.278],[.157,.168,.297],.265,.18,3)
        self.volume([0,.222,.472],[.147,.139,.17],.29,.1,3)
        self.volume([0,.195,.625],[.085,.062,.182],.72,-.18)
        self.volume([0,.164,.728],[.045,.042,.092],.6,-.61)
        self.volume([0,.139,.608],[.065,.022,.136],.62,.04)
        for s in (-1,1):
            self.volume([s*.102,.25,.564],[.042,.032,.039],2.)
            self.volume([s*.114,.248,.571],[.023,.022,.03],3.)
            self.volume([s*.1,.289,.535],[.048,.029,.072],.26,-.37)
            for i in range(0 if self.distant else 145):
                t=rng.uniform(-.39,.29)
                y=.062+.07*t
                a=rng.uniform(-pi,pi)
                r=np.sqrt(1-((t+.08)/.55)**2)
                x=s*r*.201*abs(sin(a))
                y+=cos(a)*.209*r
                self.feather([x,y,t],[x*1.138,y+.025*cos(a)-.04,t-rng.uniform(.12,.28)],.031,rng.uniform(.11,.24),.013)
            for i in range(7):
                self.feather([s*.032,.052,-.27],[s*(.027+.056*i),-.029,-1.134+.039*i],.072,.18,.053)
            # Outer primaries and inner secondaries fan in overlapping arcs.
            for i in range(14):
                t=i/13.
                end=S([s*(2.095-.95*t**1.37),-.083+.137*t,.244-1.069*t])
                end+=rng.uniform(-.016,.016,size=3)
                self.feather([s*(.86+.12*t),.148,.199-.28*t],end,.089+rng.uniform(0,.029),rng.uniform(.11,.24),.023,1)
            for i in range(18):
                t=i/17.
                self.feather([s*(.13+.84*t),.085+.044*t,.12+.06*t],[s*(.207+.941*t),-.067+.057*t,-.409-.367*t],.103,.17,.042,1)
            for row in ([1] if self.distant else range(3)):
                for i in range(21):
                    t=i/20.
                    self.feather([s*(.068+.96*t),.133+.051*t,.211+.048*t],[s*(.29+1.18*t+.101*t*row),.122-.06*row,-.117+.19*t-.2*row],.111,rng.uniform(.15,.38),.03,1)
            for i in range(19):
                t=i/18.
                self.feather([s*.055,.116,.136+.154*t],[s*(1.083+.36*t),.129,.4-.34*t],.098,.25,.058,1)
    def save(self):
        v,n,uv,f=map(np.concatenate,zip(*self.parts))
        with open('art/ravenfar.bin' if self.distant else 'art/raven.bin','wb') as h:
            S([len(v),f.size],'<i4').tofile(h)
            for a in (v,n,uv):a.astype('<f4').tofile(h)
            f[:,::-1].astype('<i4').tofile(h)
raven=Raven()
raven.wings()
raven.save()
raven=Raven(distant=True)
raven.wings()
raven.save()
