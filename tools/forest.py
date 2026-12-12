from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter,zoom
import numpy as np,random,math
random.seed(319); np.random.seed(124)
r=random.uniform
# Downward, snow-loaded sprigs. X across bough, Y along.
def branch(size,seed):
 random.seed(seed)
 im=Image.new('RGBA',(size,size))
 draw=ImageDraw.Draw(im)
 s=size/1024
 def stroke(x,y,u,v,w,g):
  draw.line((s*x,s*y,s*u,s*v),fill=(g,g,g,255),width=max(1,int(w*s)))
 def twig(x,y,a,L,b,layer):
  u,v=x+math.sin(a)*L,y+math.cos(a)*L
  stroke(x,y,u,v,b,39)
  for i in range(16):
   t=i/16
   xx=x+(u-x)*t; yy=y+(v-y)*t
   aa=a+(-1 if i%2 else 1)*r(.34,1.2)
   ll=L*r(.18,.42)*(1-t*.74)
   if layer:
    twig(xx,yy,aa,ll,b*.4,layer-1)
   else:
    stroke(xx,yy,xx+math.sin(aa)*ll,yy+math.cos(aa)*ll,r(1,6),random.randint(45,108))
  if layer==0 and r(0,1)<.83:
   snow=random.randint(172,240)
   for j in range(13):
    t=j/16
    xx=x+(u-x)*t; yy=y+(v-y)*t
    rad=r(4,12)*(1-t*.47)
    for off,col in [(4,snow-60),(0,snow)]:
     draw.ellipse((s*(xx-rad),s*(yy-rad+off),s*(xx+rad),s*(yy+rad+off)),(col,col,col,255))
 stroke(512,0,512,981,16,58)
 for i in range(42):
  t=i/42; a=(1 if i%2 else -1)*r(.59,1.12)
  twig(512,t*910,a,r(315,450)*(1-t*.84),14*(1-t*.67),1)
 return im
for i in range(2):branch(1024,i).resize((512,512),Image.Resampling.LANCZOS).save('art/fir%d.png'%i)
im=Image.new('RGBA',(1024,2048))
d=ImageDraw.Draw(im)
d.polygon([(494,2048),(530,2048),(512,0)],(37,37,37,255))
for i in range(320):
 t=r(.06,.96); L=(1-t)**.68*r(220,510); y=2048*(1-t)
 x=512; dx=r(-1,1)*L
 a=math.atan2(dx,L*.4)
 for j in range(44):
  f=j/44
  xx=x+dx*f; yy=y+L*(f*.68-f*f*.34)
  ll=L*(1-f*.7)*r(.09,.29); g=random.randint(32,95)
  d.line((xx,yy,xx+r(-.53,.53)*ll,yy+ll),fill=(g,g,g,255),width=int(ll*.15)+2)
  for k in range(10):
   col=random.randint(123,237); rad=ll*.23*r(.3,1)
   u=xx+r(-.24,.24)*ll; v=yy+r(-.06,.51)*ll
   d.ellipse((u-rad,v-rad,u+rad,v+rad),(col,col,col,255))
im.resize((512,1024),Image.Resampling.LANCZOS).save('art/spruce.png')
N=2048
def noise(scale,aspect=1):
 return zoom(np.random.randn(N//scale//aspect,N//scale),(scale*aspect,scale),mode='grid-wrap',grid_mode=True)
def tile(data):return np.clip(data*36/data.std()+128,0,255).astype('uint8')
rock=sum(noise(2**i)*1.26**i for i in range(10))
fine=sum(noise(2**i)*1.15**i for i in range(6))
wind=sum(noise(2**i,4)*1.26**i for i in range(1,9))
Image.fromarray(np.stack([tile(rock),tile(fine),tile(wind),tile(np.random.randn(N,N))],axis=2)).save('art/surface.png')
N=512
mist=sum(noise(2**i)*1.52**i for i in range(1,8))
Y,X=np.mgrid[-1:1:512j,-1:1:512j]
alpha=np.clip((1-X*X-Y*Y)*1.35-.35+.155*mist/mist.std(),0,1)
img=np.ones((N,N,4),'uint8')*255; img[:,:,3]=(alpha**2*255).astype('uint8')
Image.fromarray(img).save('art/mist.png')
