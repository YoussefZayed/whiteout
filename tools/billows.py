"""Bake four hand-authored density profiles through a turbulent, self-shadowed
volume. The runtime snow front is a series of these overlapping and rising."""
import numpy as np, math
from numba import njit, prange, set_num_threads
from PIL import Image
set_num_threads(16)
r=np.random.default_rng(292)
grid=r.standard_normal((128,128,128)).astype('f')
@njit(inline='always')
def noise(x,y,z):
    i,j,k=math.floor(x),math.floor(y),math.floor(z)
    u,v,w=x-i,y-j,z-k
    u=u*u*(3-2*u)
    v=v*v*(3-2*v)
    w=w*w*(3-2*w)
    c=0.
    for b in range(2):
        a=grid[(k+b)&127,j&127,i&127]*(1-u)+grid[(k+b)&127,j&127,(i+1)&127]*u
        d=grid[(k+b)&127,(j+1)&127,i&127]*(1-u)+grid[(k+b)&127,(j+1)&127,(i+1)&127]*u
        c+=((1-v)*a+v*d)*(w if b else 1-w)
    return c
@njit
def density(x,y,z,a,lod):
    rad=x*x+y*y+z*z
    if rad>1.:return 0.
    xx,yy,zz=3.15*x+a,3.15*y,3.15*z
    w=.17
    q=.51-rad
    for i in range(lod):
        val=noise(xx,yy,zz)
        q+=w*(val-.62*abs(val)+.21)
        xx,yy,zz=1.6*xx+.69*yy+1.11*zz,1.19*xx-1.54*yy-.61*zz,.64*xx+1.19*yy-1.58*zz
        w*=.564
    return min(1.,max(0.,q*4.5))*min(1.,(1.-rad)*8.)
@njit
def light(x,y,z,a,dx,dy,dz):
    t=.021
    depth=0.
    for i in range(9):
        step=.026+i*.017
        depth+=density(x+t*dx,y+t*dy,z+t*dz,a,max(2,5-i//3))*step
        t+=step
    return math.exp(-depth*7.)
@njit(parallel=True)
def bake(n):
    im=np.zeros((n*2,n*2,4),'uint8')
    for j in prange(n*2):
        for i in range(n*2):
            x=2*((i%n)+.5)/n-1
            y=1-2*((j%n)+.5)/n
            if x*x+y*y>1:continue
            seed=(j//n*2+i//n)*8.45
            alpha=1.
            r,g,b=0.,0.,0.
            for k in range(118):
                z=k/59.-1
                q=density(x,y,z,seed,7)
                if q<.002:continue
                shade=light(x,y,z,seed,.53,.71,.48)
                sky=light(x,y,z,seed,-.26,.81,-.52)
                back=light(x,y,z,seed,.49,.44,.75)
                blend=1-math.exp(-q*.363)
                r+=alpha*blend*shade
                g+=alpha*blend*sky
                b+=alpha*blend*back
                alpha*=1-blend
                if alpha<.008:break
            if alpha<.999:
                im[j,i,0]=255*min(1.,r/(1-alpha))
                im[j,i,1]=255*min(1.,g/(1-alpha))
                im[j,i,2]=255*min(1.,b/(1-alpha))
                im[j,i,3]=255*(1.-alpha)
    return im
Image.fromarray(bake(640)).save('art/billows.png')
