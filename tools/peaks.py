"""Generate a cylindrical alpine relief map. R/G = warm and cool light, B = depth."""
import numpy as np, math
from numba import njit,prange
from PIL import Image
from pathlib import Path
np.random.seed(716)
table=np.random.rand(2048,2048).astype('f')*2-1
@njit(inline='always')
def noise(x,y):
 i,j=math.floor(x),math.floor(y)
 a,b=x-i,y-j
 a*=a*(3-2*a); b*=b*(3-2*b)
 return ((1-a)*table[i&2047,j&2047]+a*table[(i+1)&2047,j&2047])*(1-b)+((1-a)*table[i&2047,(j+1)&2047]+a*table[(i+1)&2047,(j+1)&2047])*b
@njit
def ridge(x,y):
 u=x+noise(x*.73,y*.73)*.29+noise(x*2,y*2)*.095+noise(x*6,y*6)*.025
 v=y+noise(x*.8+25,y*.8)*.26+noise(y*3,x*3)*.072+noise(x*8,y*8)*.018
 a=1.; h=0.; weight=1.
 for k in range(10):
  z=(1-abs(noise(u,v)))**2
  h+=a*z*weight
  weight=min(1.,z*1.85)*.84+.16
  u,v=1.83*u+.94*v+4.8,1.83*v-.94*u+8.9
  a*=.48
 return h
N=6800
@njit(parallel=True)
def heights():
 out=np.empty((N,N),np.float32)
 for j in prange(N):
  y=(j-N*.16)/N
  for i in range(N):
   x=(i-N*.5)/N
   d=math.sqrt(x*x+y*y)
   mask=min(1.,max(0.,(d-.095)*14)) * min(1.,.05+abs(x-y*.21+noise(x*14,y*14)*.022)*6+d*.38)
   h=ridge(x*10+71,y*10+84)
   out[j,i]=N*mask*(.005+.029*h**1.38+.013*noise(x*10,y*10))
 return out
W,H=8192,2048
@njit(parallel=True)
def render(grid):
 out=np.zeros((H,W,4),np.uint8)
 for i in prange(W):
  a=(i/W-.5)*3.6
  dx,dy=math.sin(a),math.cos(a)
  y0=H
  for r in range(int(.096*N),N):
   x,y=int(N*.5+r*dx),int(N*.16+r*dy)
   if min(x,y)<2 or max(x,y)>=N-2:break
   h=grid[y,x]
   y1=max(0,int(H*(.76-h/r)/.83))
   if y1>=y0: continue
   nx,ny=(grid[y,x-1]-grid[y,x+1])*.5,(grid[y-1,x]-grid[y+1,x])*.5
   norm=math.sqrt(1+nx*nx+ny*ny)
   light=max(0.,(.53*nx+.84*ny+.24)/norm)
   shadow=1.
   for k in range(1,1000,3):
    xx,yy=x+int(.53*k),y+int(.84*k)
    if max(xx,yy)>=N:break
    shadow=min(shadow,max(0.,1.-(grid[yy,xx]-h-k*.24)/(1.3+k*.04)))
    if shadow<=0: break
   nz=1/norm
   grit=noise(x*.36,y*.5)+noise(x*.09,y*.07)*.7
   snow=min(1.,max(0.,(nz-.53+.09*grit+.1*noise(x*.022,y*.022))*10))
   alb=.14+.78*snow+.065*grit
   ao=min(1.,max(.2, .82+.05*(4*h-grid[y,x-2]-grid[y,x+2]-grid[y-2,x]-grid[y+2,x])))
   for yy in range(y1,y0):
    out[yy,i,0]=int(255*min(1.,alb*shadow*light*1.25))
    out[yy,i,1]=int(255*min(1.,alb*ao*(.48+.52*nz)))
    out[yy,i,2]=int(255*min(1.,(r/N-.09)*2.4))
    out[yy,i,3]=255
   y0=y1
 return out
g=heights()
for seed in [0,1]:
 p=render(g if seed==0 else np.fliplr(g))
 Image.fromarray(p).save('art/range%d.png'%seed)
 img=(p[:,:,0:1]*np.array([1.4,1.1,.85])+p[:,:,1:2]*np.array([.37,.43,.65])+np.array([42,50,75]))
 img[p[:,:,3]==0]=[120,154,203]
 Path("build").mkdir(exist_ok=True)
 Image.fromarray(img.clip(0,255).astype('uint8')).resize((2048,512)).save('build/peak%d.jpg'%seed)
