"""First-person foreleg, with the wrist at z=-.36 m and pads separated."""
import numpy as np
from animals import Field, norm
import fast_simplification as fs
rng=np.random.default_rng(9047)
field=Field()
oval=field.oval
# Set the local origin halfway along the forearm.
oval([0,.224,.276],[.086,.092,.176],[0,.187,-.115],.645)
oval([0,.187,-.115],[.051,.053,.088],[.003,.237,-.347],.81,.017)
oval([0,.231,-.33],[.049,.046,.052],k=.012)
oval([0,.222,-.339],[.043,.039,.052],[0,.186,-.441],1.34,.011)
oval([0,.19,-.423],[.068,.043,.057],k=.018)
oval([-.031,.209,-.295],[.018,.014,.026],[-.042,.193,-.333],.32,.007)
claws=[]
for i in [-1.5,-.5,.5,1.5]:
    z=-.502+abs(i)*.028
    y=.191-.007*abs(i)
    x=i*.0366
    oval([x*.91,.189,-.426],[.021,.031,.033],[x,y,z],1.02,.005)
    oval([x,y-.015,z-.008],[.019,.022,.036],k=.006)
    root=[x,y+.008,z-.027]
    end=[x*1.07,y-.026,z-.055]
    oval(root,[.012,.014,.019],end,.257,.002)
    claws.append([x,y,z])
v,f=field.surface()
v,f=fs.simplify(v,f,target_count=22500)
tri=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])
if np.einsum('ij,ij->',v[f[:,0]],tri)<0:
    f=f[:,::-1].copy()
    tri=-tri
n=np.zeros_like(v)
for i in range(3):np.add.at(n,f[:,i],tri)
n=norm(n)
v[:,1]-=.23
mat=np.zeros(len(v))
for x,y,z in claws:
    m=(abs(v[:,0]-x)<.018)&(v[:,2]<z-.031)
    mat[m]=1.
def coat(v):
    x,y,z=v.T
    toes=np.sin(x*np.pi/.0366)**2
    ao=.535+.29*np.clip(y*13+1.1,0,1)+.149*np.maximum(0,-z)
    ao+=.061*np.sin(x*65+z*9.)+.024*np.sin(x*113+y*47)
    ao-=(1.-toes)*np.clip(-z-.442,0,.101)*3.88
    return ao
color=coat(v)
weight=np.linalg.norm(tri,axis=1)
selection=rng.choice(len(f),19400,p=weight/weight.sum())
picked=f[selection]
mix=rng.exponential(size=(len(picked),3,1))
mix/=mix.sum(axis=1)[:,None]
p=(mix*v[picked]).sum(axis=1)
pn=norm((mix*n[picked]).sum(axis=1))
mask=(p[:,2]>-.486)&(p[:,1]>-.049)
p,pn=p[mask],pn[mask]
N=len(p)
leg=np.clip((p[:,2]+.483)*7.61,.11,1.)
axis=norm(.518*pn+[0,-.116,1]+rng.normal(0,.146,p.shape))
width=rng.uniform(.00082,.00214,(N,1))
tangent=norm(np.cross(pn,axis))*width
root=p-pn*.002
tip=p+axis*rng.uniform(.016,.05,(N,1))*leg[:,None]
fur=np.stack([root-tangent,root+tangent,tip],axis=1)
f=np.vstack([f[:,::-1],np.arange(N*3).reshape(-1,3)+len(v)])
v=np.vstack([v,fur.reshape(-1,3)])
n=np.vstack([n,np.repeat(pn,3,axis=0)])
color=np.r_[color,np.repeat(coat(p)*rng.uniform(.65,1.24,N),3)]
mat=np.r_[mat,np.zeros(N*3)]
with open('art/paw.bin','wb') as out:
    np.array([len(v),f.size],'<i4').tofile(out)
    for buf in [v,n,np.stack([color,mat],axis=1)]:buf.astype('<f4').tofile(out)
    f.astype('<i4').tofile(out)
