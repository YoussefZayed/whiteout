"""Procedural arctic wolves and caribou for Whiteout.

The base is a set of smoothly joined implicit volumes. Skin weights drive an
offline animation palette. Fur direction follows anatomical parts and does not
depend on UV coordinates or on an external texture.
"""
import math
from pathlib import Path
import numpy as np
from skimage.measure import marching_cubes
import fast_simplification as fs
import trimesh
from gallop import bind, smooth

rng = np.random.default_rng(717)
S = np.array
def norm(v):
    return v/(np.linalg.norm(v,axis=-1,keepdims=True)+1e-12)

def weight(v,deer):
    """Return the two strongest neighbouring bone weights for a surface point."""
    x,h,z=v.T
    t=1.348 if deer else 1.
    y=h/t
    w=np.zeros((len(v),24),'f')
    w[:,0]=1-smooth((z+.134)/.26)
    w[:,1]=1-w[:,0]
    neck=smooth((-z-.275)/.24)*smooth((y-.503)/.28)
    w[:,:2]*=1-neck[:,None]
    n=smooth((-z-.403)/.234)
    if deer:n=np.maximum(n,smooth((h-1.148)/.312))
    w[:,2]=neck*(1-n)
    skull=smooth((-z-.507)/.192)
    if deer:skull=smooth((h-1.325)/.157+(-z-.659)*4.1)
    w[:,3]=n*neck*(1-skull)
    w[:,4]=n*neck*skull
    if deer:
        m=(h>1.524)|((z<-.75)&(h>1.305))
        w[m]=0.
        w[m,4]=1.
    tail=smooth((z-.468)/(.098 if deer else .17))
    w*=1-tail[:,None]
    for b in range(3):
        w[:,5+b]=tail*(1.-smooth(abs((z-.593)/.233-b)))
    w[:,7]+=tail*smooth((z-1.053)/.131)
    f,r,*_=bind(deer)
    for a,leg in enumerate([f,r]):
        root=leg[0,0]
        relative=np.abs(z-root)
        for s in [0,1]:
            m=((x>0)==s)&((z>0)==a)
            limb=(1.-smooth((y-.388)/.367))*(1.-smooth((relative-.12)/.205))
            limb=np.maximum(limb,(1.-smooth((y-.331)/.255))*smooth((np.abs(x)-.008)/.081))
            limb=np.where((y<.408)&(relative<.322),1.,limb)
            limb*=m.astype(float)
            limb*=1.-smooth((z-.551)/.06)
            w*=1-limb[:,None]
            joint2=smooth((leg[1,1]+.091-h)/.184)
            joint3=smooth((leg[2,1]+.057-h)/.112)
            joint4=smooth(((leg[3,1]+.032-h)+np.clip(leg[3,0]-z,-.024,.07)*.84)/.068)
            w[:,8+a*8+s*4:12+a*8+s*4]=limb[:,None]*np.stack([1-joint2,joint2*(1-joint3),joint3*(1-joint4),joint4*joint3],axis=1)
    ids=np.argsort(w,axis=1)[:,-2:]
    vals=np.take_along_axis(w,ids,axis=1)
    return np.stack([ids[:,1]+.5*vals[:,0]/(vals.sum(axis=1)+1e-8),ids[:,0]],axis=1).astype('f')

class Field:
    def __init__(self,deer=False):
        self.step=.0067 if deer else .005
        self.origin=S([-.7,-.06,-1.18] if deer else [-.36,-.055,-1.197])
        self.dims=np.ceil((S([.68,2.324,.81] if deer else [.36,1.378,1.402])-self.origin)/self.step).astype(int)
        self.field=np.full(self.dims,.16,'f')

    def oval(self,p,r,end=None,tip=1,k=.036,carve=False):
        p=S(p,dtype='f')
        r=S(r,dtype='f')
        q=p if end is None else S(end,dtype='f')
        a=np.maximum(0,np.floor((np.minimum(p,q)-self.origin-r*max(1,tip)-.069)/self.step).astype(int))
        b=np.minimum(self.dims,np.ceil((np.maximum(p,q)-self.origin+r*max(1,tip)+.069)/self.step).astype(int))
        sl=tuple(slice(i,j) for i,j in zip(a,b))
        v=np.ogrid[sl]
        d=q-p
        u=[(v[i].astype('f')*self.step+float(self.origin[i])-float(p[i]))/r[i] for i in range(3)]
        t=np.clip(sum(u[i]*d[i]/r[i] for i in range(3))/(np.sum((d/r)**2)+1e-7),0,1)
        dist=(np.sqrt(sum((u[i]-t*d[i]/r[i])**2 for i in range(3)))-1+t*(1-tip))*min(r)
        sign=-1 if carve else 1
        a=self.field[sl]*sign
        self.field[sl]=sign*(np.minimum(a,dist)-.25/k*np.maximum(k-abs(dist-a),0)**2)

    def surface(self):
        v,f,n,_=marching_cubes(self.field,0)
        return v*self.step+self.origin,f

def base_mesh(deer):
    field=Field(deer)
    oval=field.oval
    y=1.052 if deer else .766
    # Deep rib cage, tucked belly, arched loin and haunches.
    oval([0,y,-.263],[.197,.278,.293],[0,y+.026,-.082],.93,.047)
    oval([0,y+.054,-.268],[.18,.21,.25],[0,y+.047,.352],.871,.046)
    oval([0,y+.013,.323],[.185,.226,.212])
    oval([0,y+.144,-.34],[.134,.12,.177],[0,y+.086,.33],.84)
    if deer:
        oval([0,y,-.36],[.178,.236,.217],[0,1.457,-.643],.525,.044)
        oval([0,1.493,-.681],[.116,.139,.155],[0,1.368,-.946],.564)
        oval([0,1.195,-.47],[.121,.204,.15],[0,1.473,-.66],.639)
        oval([0,y+.095,.489],[.074,.079,.046],[0,y,.598],.581,.017)
    else:
        oval([0,.811,-.346],[.205,.272,.222],[0,.991,-.614],.656,.064)
        oval([0,.705,-.476],[.141,.138,.132],[0,.856,-.627],.736)
        # Skull, bridge, muzzle and bottom jaw are separate shapes.
        oval([0,1.017,-.719],[.143,.155,.171],k=.038)
        oval([0,1.029,-.832],[.097,.089,.091],[0,1.018,-1.018],.59,.019)
        oval([0,1.003,-.874],[.086,.054,.085],[0,.997,-1.037],.68,.012)
        oval([0,.952,-.801],[.078,.054,.065],[0,.886,-1.012],.469,.013)
        oval([0,.92,-.739],[.078,.077,.086],[0,.901,-.902],.44,.015)
        for s in [-1,1]:
            oval([s*.091,1.111,-.701],[.069,.08,.061],[s*.123,1.316,-.69],.136,.017)
            oval([s*.108,1.181,-.744],[.044,.084,.048],[s*.119,1.295,-.711],.32,.009,True)
            oval([s*.122,1.005,-.726],[.05,.082,.097],[s*.178,.978,-.609],.49,.013)
            oval([s*.066,1.062,-.865],[.030,.017,.035],[s*.132,1.093,-.804],.64,.014)
            oval([s*.091,1.043,-.849],[.034,.019,.034],k=.006,carve=True)
            oval([s*.067,.993,-.916],[.025,.04,.074],[s*.043,.993,-1.041],.68,.009)
        # Tail tapers towards a flicked tip.
        oval([0,.87,.44],[.068,.086,.079],[0,.733,.731],1.05,.016)
        oval([0,.733,.731],[.082,.096,.108],[0,.564,1.029],.788,.03)
        oval([0,.57,1.02],[.061,.079,.084],[0,.493,1.234],.295,.023)
    for side in [-1,1]:
        x=side*(.125 if not deer else .114)
        if deer:
            oval([side*.071,1.562,-.656],[.044,.051,.044],[side*.244,1.659,-.529],.31,.01)
            last=[side*.06,1.571,-.722]
            # Forked antlers, with forward brow tines.
            for j,(a,b,c) in enumerate([(.127,1.733,-.682),(.246,1.894,-.446),(.391,2.032,-.461),(.461,2.126,-.535),(.46,2.19,-.56)]):
                oval(last,[.023-j*.003]*3,[side*a,b,c],.23 if j==4 else .85,.006)
                if j>0:
                    oval(last,[.015]*3,[last[0]*1.13,last[1]+.137,last[2]-.116],.12,.008)
                if j==1:
                    oval(last,[.014]*3,[side*.111,1.717,-.914],.282,.008)
                last=[side*a,b,c]
        for a,leg in enumerate(bind(deer)[:2]):
            radii=[.09,.049,.034,.034] if a==0 else [.123,.074,.041,.034]
            for j in range(3):
                z,h=leg[j]
                z1,h1=leg[j+1]
                rad=radii[j]*(.744 if deer else 1.)
                oval([x,h,z],[rad,rad*1.21,rad*(1.44 if j==0 else 1.1)],[x,h1,z1],radii[j+1]/radii[j],.037 if j==0 else .013)
            if not deer:
                oval([x,.053,z1-.028],[.052,.046,.067],k=.008)
                for toe in [-1.5,-.5,.5,1.5]:
                    oval([x+toe*.022,.04,z1-.085+abs(toe)*.012],[.015,.034,.032],k=.004)
            else:oval([x,.073,z1-.014],[.036,.063,.052],k=.012)
    return field.surface()

class Sculpt:
    def __init__(self,deer,base,target,clumps,quality):
        self.deer=deer
        self.buffers=[]
        self.size=0
        self.quality=quality
        v,f=fs.simplify(*base,target_count=target)
        tri=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
        if np.einsum('ij,ij->',v[f[:,0]],tri)<0:
            f=f[:,::-1].copy()
            tri=-tri
        n=np.zeros_like(v)
        for i in range(3):np.add.at(n,f[:,i],tri)
        n=norm(n)
        self.add(v,f,n,self.coat(v,n),0,weight(v,deer))
        if clumps:self.fur(v,f,n,tri,clumps)
        if quality>0:self.face()
        self.finish()

    def coat(self,v,n):
        x,h,z=v.T
        a=abs(x)
        if self.deer:
            pelt=np.where((h>1.669)|(h<.17)|(z<-.961),.1,.5)
            col=pelt[:,None]*S([.372,.239,.181])
            col+=(smooth((h-1.11)/.16)*smooth((1.555-h)/.17))[:,None]*S([.28,.24,.186])
            col+=((z>.447)&(h>.89)&(h<1.208)&(a<.153))[:,None]*S([.61,.554,.495])
            col*=np.where((h>1.3)&(h<1.588)&(z<-.746),.55,1.)[:,None]
            return col
        # Grey guard hair on the back and around the ear roots.
        saddle=smooth((h-.752)*4.3)*smooth((z+.785)*4.92)
        ear=smooth((h-1.126)/.134)
        cheek=smooth((-z-.608)*6.)
        eye=smooth(1.-((h-1.044)/.036)**2-((a-.09)/.041)**2-((z+.851)/.04)**2)
        brow=smooth(1.-((h-1.078)/.071)**2-((a-.101)/.057)**2-((z+.821)/.081)**2)
        inner=smooth((h-1.145)/.038)*smooth((-z-.692)/.039)
        mottled=.036*np.sin(x*34.+np.sin(z*39.+h*86.))+.025*np.sin(h*68+z*47.)
        intensity=.888-.253*saddle-.081*ear+.054*cheek-.417*inner-.455*brow+mottled
        intensity*=1.-.95*eye
        intensity*=.75+.25*smooth((h-.123)/.48)
        col=intensity[:,None]*S([1.,.966,.909])
        col[:,2]+=.055*saddle
        return col

    def add(self,v,f,n,c,mat=0,w=None,fur=None):
        if w is None:w=np.tile([4.,4.],(len(v),1))
        if fur is None:fur=np.zeros(len(v))
        color=np.broadcast_to(c,(len(v),3)).copy()
        color=np.c_[color,fur].astype('f')
        uv=np.c_[np.full(len(v),mat),np.full(len(v),self.quality)]
        self.buffers.append((v,n,uv,w,color,f+self.size))
        self.size+=len(v)

    def fur(self,v,f,n,areas,total):
        mass=np.linalg.norm(areas,axis=1)
        choose=f[rng.choice(len(f),total,p=mass/mass.sum())]
        mix=rng.exponential(size=(total,3,1))
        mix/=mix.sum(axis=1)[:,None]
        p=(mix*v[choose]).sum(axis=1)
        pn=norm((mix*n[choose]).sum(axis=1))
        x,h,z=p.T
        face=smooth((-z-.684)/.155)
        leg=smooth((.62-h)/.23)
        tail=smooth((z-.525)/.21)
        mane=smooth(1.-((z+.437)/.317)**2)*smooth((h-.51)/.252)
        ear=smooth((h-1.14)/.064)
        length=(.066+.056*mane+.043*tail)*(.92-.67*leg)*(.99-.757*face)*(.99-.65*ear)
        if self.deer:length*=.47
        length*=rng.uniform(.56,1.261,total)
        d=norm(pn*(.584+tail*.05)[:,None]+np.stack([x*1.46,-.332-.46*mane-.64*leg+.61*ear,np.ones(total)-.75*leg],axis=1)+rng.normal(0,.161,p.shape))
        # Render tapered clusters, with independent flyaways on the outer silhouette.
        number=3 if self.quality==2 else 1
        if number>1:
            pn=np.repeat(pn,number,axis=0)
            p=np.repeat(p,number,axis=0)+rng.normal(0,.0026,(total*number,3))
            d=norm(np.repeat(d,number,axis=0)+rng.normal(0,.082,(total*number,3)))
            length=np.repeat(length,number)*rng.uniform(.83,1.28,total*number)
            total*=number
        width=rng.uniform(.00083,.00345,total) if self.quality==2 else rng.uniform(.003,.009,total)
        width=np.minimum(width,length*.19)
        tangent=norm(np.cross(d,rng.normal(size=p.shape)))*width[:,None]
        root=p-np.minimum(length[:,None]*.123,.004)*pn
        tips=p+d*length[:,None]
        hair=np.stack([root+tangent,root-tangent,tips],axis=1)
        tri=np.arange(3*total).reshape(-1,3)
        weights=weight(p,self.deer)
        color=self.coat(p,pn)*rng.uniform(.75,1.12,total)[:,None]
        gn=norm(pn+rng.normal(0,.081,p.shape))
        self.add(hair.reshape(-1,3),tri,np.repeat(gn,3,axis=0),
                 np.repeat(color,3,axis=0),0,np.repeat(weights,3,axis=0),np.tile([.15,.15,1.],total))

    def sphere(self,center,axes,color,mat=1,rx=0,ry=0,rz=0,detail=2):
        mesh=trimesh.creation.icosphere(subdivisions=detail)
        m=trimesh.transformations.euler_matrix(rx,ry,rz)[:3,:3]
        v=mesh.vertices*S(axes) @ m.T + S(center)
        n=norm(mesh.vertices/S(axes) @ m.T)
        self.add(v,mesh.faces,n,color,mat)

    def cone(self,a,b,r1,r2,col,mat=1,segments=7):
        axis=norm(S(b)-a)
        u=norm(np.cross(axis,[1.,0.,0.]))
        v=norm(np.cross(axis,u))
        theta=np.arange(segments)*2.*np.pi/segments
        n=u*np.cos(theta[:,None])+v*np.sin(theta[:,None])
        verts=np.vstack([S(a)+n*r1,S(b)+n*r2])
        inds=[]
        for j in range(segments):
            k=(j+1)%segments
            inds+=[[j,k,j+segments],[k,k+segments,j+segments]]
        self.add(verts,S(inds),np.tile(n,(2,1)),col,mat)

    def face(self):
        coal=[.009,.007,.011]
        ivory=[.975,.908,.785]
        if self.deer:
            for s in [-1,1]:
                self.sphere([s*.095,1.521,-.765],[.023,.021,.027],coal)
            self.sphere([0.,1.374,-.985],[.059,.043,.036],coal)
            return
        if self.quality==3:
            # The middle distance needs the nose and eyes, but not the
            # fine hairs, teeth and reflective pinpoints of the close-up.
            self.sphere([0.,1.012,-1.069],[.044,.033,.043],coal,detail=1)
            self.sphere([0.,.943,-.945],[.061,.036,.117],coal,rx=.173,detail=1)
            for side in [-1.,1.]:
                self.sphere([side*.084,1.046,-.852],[.034,.015,.019],coal,
                            rz=side*.365,ry=-side*.64,detail=1)
                self.sphere([side*.085,1.045,-.866],[.021,.011,.013],[.87,.236,.03],
                            2,rz=side*.36,detail=1)
            return
        self.sphere([0.,.944,-.942],[.063,.039,.117],[.028,.009,.011],1,rx=.173)
        self.sphere([0.,.918,-.978],[.045,.01,.072],[.204,.065,.079],1,rx=.105)
        self.sphere([0.,1.013,-1.069],[.042,.03,.039],coal,1,detail=3)
        self.sphere([0.,1.007,-1.08],[.033,.022,.022],coal)
        for side in [-1.,1.]:
            self.sphere([side*.026,1.021,-1.099],[.011,.009,.011],[.002,.001,.002],1,ry=-side*.46)
            self.sphere([side*.084,1.046,-.852],[.031,.015,.016],coal,1,rz=side*.365,ry=-side*.64,detail=3)
            self.sphere([side*.084,1.045,-.865],[.021,.0107,.013],[.86,.28,.04],2,rz=side*.36,detail=3)
            self.sphere([side*.086,1.045,-.875],[.008,.007,.006],coal,1,ry=-side*.42)
            self.sphere([side*.09,1.048,-.879],[.0016,.0016,.0016],ivory,3)
            if self.quality==2:
                self.sphere([side*.113,1.192,-.706],[.018,.037,.006],[.32,.27,.235],0,rx=.201,rz=-side*.28)
                for j in range(7):
                    a=[side*(.063-.003*j),.968,-.923-.017*j]
                    b=[a[0]+side*.004,.949-(.019 if j==5 else 0.),a[2]+.003]
                    self.cone(a,b,.007 if j!=5 else .009,.0012,ivory)
                for j in range(17):
                    start=S([side*rng.uniform(.056,.079),rng.uniform(.988,1.019),rng.uniform(-1.01,-.94)])
                    mid=start+S([side*rng.uniform(.040,.081),rng.uniform(-.021,.001),rng.uniform(-.023,.033)])
                    end=mid+S([side*.037,-.016,rng.uniform(-.015,.07)])
                    self.cone(start,mid,.00071,.00046,[.23,.207,.174],0,4)
                    self.cone(mid,end,.00046,.000024,[.33,.307,.274],0,4)

    def finish(self):
        self.v,self.n,self.uv,self.skin,self.c,self.f=[np.concatenate(x) for x in zip(*self.buffers)]

    def save(self,path):
        if not self.deer:
            self.v[:,2]+=.032*smooth((-self.v[:,2]-.856)/.214)
        with open(path,'wb') as stream:
            S([len(self.v),self.f.size],dtype='<i4').tofile(stream)
            for a in [self.v,self.n,self.uv,self.skin,self.c]:
                assert np.isfinite(a).all()
                a.astype('<f4').tofile(stream)
            self.f[:,::-1].astype('<i4').tofile(stream)
        print(path,len(self.v),len(self.f),flush=True)

def build(deer):
    base=base_mesh(deer)
    name='stag' if deer else 'wolf'
    types=[('far',670 if deer else 1320,0,0),('run',7200 if deer else 15300,2600 if deer else 13500,1)]
    if not deer:types.extend([('hero',47400,40700,2),('mid',5100,0,3)])
    for kind,count,clumps,quality in types:
        Sculpt(deer,base,count,clumps,quality).save('art/'+name+kind+'.bin')

if __name__=='__main__':
    build(False)
    build(True)
