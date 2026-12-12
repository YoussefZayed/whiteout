"""Stratified granite, chipped ice and mature tree trunks for the near field."""
import numpy as np
from scipy.ndimage import map_coordinates
import trimesh as tm
from pathlib import Path
rng=np.random.default_rng(411)
S=np.array
def normalize(a):
    return a/np.maximum(1e-8,np.linalg.norm(a,axis=-1,keepdims=True))
grid=rng.standard_normal((64,64,64)).astype('f')
def noise(v):
    return map_coordinates(grid,v.T,order=1,mode='grid-wrap')
def write(name,v,f,normal):
    with open('art/'+name+'.bin','wb') as fp:
        S([len(v),f.size],'<i4').tofile(fp)
        v.astype('<f4').tofile(fp)
        normal.astype('<f4').tofile(fp)
        f[:,::-1].astype('<i4').tofile(fp)
def ridges(name,index,ice,detail):
    geo=tm.creation.icosphere(subdivisions=detail)
    pts=geo.vertices.copy()
    f=geo.faces.copy()
    direction=np.concatenate([np.eye(3),-np.eye(3),rng.normal(size=(15,3))])
    direction=normalize(direction+rng.normal(0,.142,size=direction.shape))
    sector=np.max(pts@direction.T*np.r_[rng.uniform(.902,1.1,6),rng.uniform(.723,1.,15)],axis=1)
    box=np.sum(np.abs(pts)**(4.42 if ice else 3.1),axis=1)**(1/(4.42 if ice else 3.1))
    p=pts/(.16+.28*box+.56*sector)[:,None]
    u=p+rng.uniform(0,30,3)
    p*=1.+noise(u*1.8)[:,None]*.075+noise(u*4.5)[:,None]*.038+noise(u*10.4)[:,None]*.021
    z=p[:,1]+.27*p[:,0]-.19*p[:,2]
    if ice:
        taper=1.-np.clip((p[:,1]+.216)*.21,0.,.43)
        p[:,0]*=taper
        p[:,2]*=taper
        p[:,0]+=.109*p[:,1]
        corrugation=.049*noise(u*[9.,1.16,8])
        p[:,[0,2]]+=pts[:,[0,2]]*corrugation[:,None]
    else:
        layer=np.sin(z*14.44+.39*noise(u*4.))
        p*=1.+(.031*layer+.023*np.sign(layer)*np.abs(layer)**.36)[:,None]
        p[:,1]-=.024*np.sin(z*22)
        p[:,0]+=p[:,1]*.119
    p/=np.max(np.abs(p),axis=0)
    part=tm.Trimesh(p,f,process=False)
    if detail>3:
        normals=part.vertex_normals[f]
        hard=part.face_normals[:,None,:]
        k=.35 if ice else .24
        norms=normalize((1-k)*normals+k*hard)
        write(name,p[f].reshape(-1,3),np.arange(f.size).reshape(-1,3),norms.reshape(-1,3))
    else:
        write(name,p,f,part.vertex_normals)
for j in range(4):
    ridges('crag'+str(j),j,False,4 if j<2 else 3)
    ridges('serac'+str(j),j,True,4 if j<2 else 3)
def cedar(j):
    verts=[]
    faces=[]
    count=27
    rings=20
    base=rng.uniform(-1,1,2)
    for k in range(rings):
        t=(k/(rings-1))**1.46
        y=t*18.-1.61
        radius=.384*(1.-t*.96)+.196*np.exp(-5.4*t)
        for i in range(count):
            angle=i/count*2*np.pi+.39*t
            x,z=np.sin(angle),np.cos(angle)
            radial=radius*(1.+.093*np.sin(angle*8+.71*j)+.069*np.cos(angle*4-.75*t)+.064*np.sin(15.*angle+1.9*t))
            radial+=.139*max(0.,np.sin(6*angle-.64*j))**2*np.exp(-28.*t)
            verts.append([radial*x+t*t*base[0],y,radial*z+t*t*base[1]])
            if k>0:
                a=(k-1)*count+i
                b=(k-1)*count+(i+1)%count
                faces.extend([[a,b,b+count],[a,b+count,a+count]])
    mesh=tm.Trimesh(verts,faces,process=False)
    write('cedar'+str(j),mesh.vertices,mesh.faces,mesh.vertex_normals)
for j in range(3):cedar(j)
