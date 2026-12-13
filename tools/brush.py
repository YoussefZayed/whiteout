"""Twisted birch undergrowth and frost-dried sedges."""
import numpy as np
rng=np.random.default_rng(1169)
S=np.array
def unit(v):return v/(1.e-7+np.linalg.norm(v,axis=-1,keepdims=True))
def rand(a,b):return rng.uniform(a,b)
t=np.arange(5)*np.pi*2/5
class Shrub:
    def __init__(self):
        self.items=[]
        self.k=0
    def twig(self,p,q,r,s):
        axis=unit(q-p)
        x=unit(np.cross(axis,S([1.,0.,.25])))
        y=np.cross(axis,x)
        n=x[None,:]*np.cos(t)[:,None]+y[None,:]*np.sin(t)[:,None]
        v=np.r_[p+n*r,q+n*s]
        f=[]
        for i in range(5):
            j=(i+1)%5
            f.extend([[i,j,j+5],[i,j+5,i+5]])
        self.items.append((v,np.r_[n,n],S(f)+self.k))
        self.k+=len(v)
    def branch(self,start,axis,length,r,depth):
        pos=start
        normal=axis
        count=rng.integers(4,7)
        for j in range(count):
            normal=unit(.8*normal+S([0.,.23,0.])+rng.normal(0,.129,size=3))
            n=pos+normal*length/count
            self.twig(pos,n,r*(1-.92*j/count),r*(1-.92*(j+1)/count))
            if j>=1 and depth>0:
                t=rand(0,6.28)
                q=unit(.67*normal+S([np.sin(t),rand(.093,.44),np.cos(t)]))
                self.branch(n,q,length*rand(.26,.57),r*.387,depth-1)
            pos=n
    def save(self,name):
        v,n,f=map(np.concatenate,zip(*self.items))
        with open('art/'+name+'.bin','wb') as h:
            S([len(v),f.size],'<i4').tofile(h)
            v.astype('<f4').tofile(h)
            n.astype('<f4').tofile(h)
            f[:,::-1].astype('<i4').tofile(h)
    def miniature(self):
        # Knee-high shrubs in the village. Keep solid silhouettes even at
        # grazing angles and taper the smaller tips to a single vertex.
        small=Shrub()
        for v,n,_ in self.items:
            p,q=v[:5].mean(0),v[5:].mean(0)
            r=np.linalg.norm(v[0]-p)
            if r<.0026:continue
            s=np.linalg.norm(v[5]-q)
            a=n[0]
            b=np.cross(unit(q-p),a)
            d=S([a,-.5*a+.866*b,-.5*a-.866*b])
            if s<.0033:
                pts=np.vstack((p+d*r*1.61,q))
                normals=np.vstack((d,unit(q-p)))
                faces=S([[0,1,3],[1,2,3],[2,0,3]])
            else:
                pts=np.vstack((p+d*r*1.45,q+d*s*1.45))
                normals=np.vstack((d,d))
                faces=S([[i,(i+1)%3,(i+1)%3+3] for i in range(3)]+
                        [[i,(i+1)%3+3,i+3] for i in range(3)])
            small.items.append((pts,normals,faces+small.k))
            small.k+=len(pts)
        return small
for k in range(3):
    bush=Shrub()
    for j in range(5 if k<2 else 2):
        axis=unit(S([rand(-1,1),rand(.53,1.1),rand(-1.,1.)]))
        bush.branch(S([rand(-.19,.19),-.13,rand(-.19,.19)]),axis,rand(.81,1.56),rand(.018,.033),1 if k==1 else 2)
    bush.save('brush'+str(k))
    bush.miniature().save('thicket'+str(k))
