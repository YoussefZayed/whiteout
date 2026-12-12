"""Author the stride on a sagittal skeleton. Bake its bone palettes for GPU crowds.

In this file 2-D coordinates are (distance back from the ribs, height).
The game uses (right, up, back) in metres.
"""
from pathlib import Path
import math
import numpy as np
from scipy.interpolate import CubicSpline
from PIL import Image,ImageDraw

PI = math.pi
TAU = math.tau
unit = np.array([1.,0.])
def smooth(x):
    x = np.clip(x,0.,1.)
    return x*x*(3.-2.*x)

def periodic(keys):
    pts = np.asarray(keys)
    return CubicSpline(pts[:,0],pts[:,1:],bc_type='periodic')

# Targets for the heel, wrist flexion and angle of the digits.
# Heel travel in the plant interval is nearly linear. The paws fold up
# behind the wrist during recovery and reach out before the next plant.
FRONT = periodic([
    (0, -.700, .314, -58, 18),
    (.087,-.596,.154,-44,9),
    (.14,-.426,.071,-26,4),
    (.19,-.221,.062,-12,1),
    (.24, .0,.061,0,0),
    (.29,.222,.063,16,0),
    (.34,.424,.088,39,31),
    (.39,.539,.178,65,72),
    (.47,.506,.335,105,118),
    (.575,.240,.359,122,134),
    (.66,-.049,.302,101,125),
    (.74,-.348,.242,57,87),
    (.82,-.584,.219,-8,51),
    (.91,-.685,.282,-40,32),
    (1.,-.700,.314,-58,18)])
HIND = periodic([
    (0,.756,.348,69,54),
    (.107,.586,.242,47,65),
    (.227,.204,.195,2,79),
    (.359,-.234,.195,-46,61),
    (.475,-.522,.156,-61,25),
    (.56,-.448,.084,-42,5),
    (.612,-.232,.063,-29,0),
    (.67,.018,.064,-12,0),
    (.719,.221,.066,9,6),
    (.774,.439,.085,31,28),
    (.825,.607,.146,51,49),
    (.913,.749,.279,67,55),
    (1.,.756,.348,69,54)])
SPINE = periodic([
    (0.,.713,.728,.406,.032,-.046),
    (.14,.638,.773,.387,.051,-.055),
    (.245,.573,.706,.354,.069,-.030),
    (.39,.659,.646,.289,.105,-.012),
    (.50,.773,.685,.252,.105,.026),
    (.65,.731,.568,.316,.062,.042),
    (.77,.723,.602,.368,.046,.021),
    (.89,.772,.691,.403,.014,-.036),
    (1.,.713,.728,.406,.032,-.046)])

def down(a):
    return np.array([np.sin(a),-np.cos(a)])
def length(a):
    return np.linalg.norm(a)
def rotate(v,rad):
    c,s=math.cos(rad),math.sin(rad)
    return np.array([c*v[0]-s*v[1],s*v[0]+c*v[1]])
def angle(a):
    return math.atan2(a[1],a[0])
def bend(origin,goal,l1,l2,sign):
    v=goal-origin
    d=max(1e-5,length(v))
    cos=(d*d+l1*l1-l2*l2)/(2*d*l1)
    return origin+l1*rotate(v/d,sign*math.acos(np.clip(cos,-1,1)))

def solve_leg(leg,base,values,fore,side):
    # Allow a small amount of paw reach to account for scapula movement.
    size=np.diff(leg,axis=0)
    a,b,c,f=np.linalg.norm(size,axis=1)
    heel=base+np.array([values[0],0.])
    heel[1]=values[1]
    foot=c*down(np.radians(values[2]))
    wrist=heel-foot
    v=wrist-base
    if length(v)>(a+b)*.999:
        wrist=base+v*(a+b)*.999/length(v)
        heel=wrist+foot
    elbow=bend(base,wrist,a,b,1. if fore else -1.)
    toe=heel+rotate(np.array([-f,0.]),np.radians(values[3]))
    return np.array([base,elbow,wrist,heel,toe])

def bind(deer=False):
    if deer:
        front=[[-.352,1.017],[-.258,.673],[-.392,.308],[-.402,.092],[-.437,.046]]
        rear=[[.357,1.027],[.159,.697],[.450,.405],[.383,.092],[.346,.046]]
        spine=[front[0],[0,1.07],rear[0]]
        neck=[front[0],[-.572,1.329],[-.67,1.517],[-.938,1.40]]
        tail=[[.459,1.149],[.586,1.112],[.617,1.06],[.659,1.019]]
    else:
        front=[[-.343,.762],[-.233,.473],[-.376,.197],[-.377,.065],[-.459,.043]]
        rear=[[.348,.776],[.198,.495],[.473,.273],[.419,.067],[.339,.044]]
        spine=[front[0],[0,.812],rear[0]]
        neck=[front[0],[-.526,.913],[-.704,1.014],[-1.061,1.010]]
        tail=[[.487,.865],[.748,.740],[.989,.568],[1.213,.493]]
    return [np.array(x) for x in (front,rear,spine,neck,tail)]

# For each link the first two rows contain a 2D rigid transform and a
# width adjustment. These are applied to the rest vertices in the shader.
def bone(a,b,c,d,offset=0.,second=0.):
    theta=angle(d-c)-angle(b-a)
    slope=(second-offset)/max(.0001,length(b-a))
    cs,sn=math.cos(theta),math.sin(theta)
    t=c-rotate(a,theta)
    return np.array([[cs,-sn,t[0],offset],[sn,cs,t[1],slope]])
def map_part(rest,posed,offsets):
    return [bone(a,b,c,d,x,y) for a,b,c,d,x,y in zip(rest,rest[1:],posed,posed[1:],offsets,offsets[1:])]

def pose(deer,t,mode='run'):
    F,R,S,N,T=bind(deer)
    hs=1.348 if deer else 1.
    ls=1.187 if deer else 1.
    tau=TAU*t
    front_h,rear_h,span,hump,tilt=SPINE(t%1.)
    tip=tau
    if deer:
        span=.353+(span-.35)*.55
        front_h=front_h*.78+.213
        rear_h=rear_h*.78+.22
        hump*=.76
    if mode=='jump':
        # t from 0 at extension to 1 at touchdown
        span=.394-.04*math.sin(tau)
        front_h=.718+.038*math.cos(PI*t)
        rear_h=.719-.036*math.cos(PI*t)
        if deer:
            front_h+=.068
            rear_h+=.068
        hump=.025
        tilt=.104-.16*t
    if mode=='idle':
        span=.347
        front_h=.761+.005*np.sin(tau)
        rear_h=.776
        hump=.046
        tilt=-.066+.026*np.cos(tau)
        if deer:
            front_h,rear_h=1.017/hs,1.027/hs
    S2=np.array([[-span,hs*front_h],[0.,hs*((front_h+rear_h)*.5+hump)],[span,hs*rear_h]])
    necklen=np.linalg.norm(np.diff(N,axis=0),axis=1)
    if mode=='idle':
        angles=[angle(N[1]-N[0])-.35*tilt,angle(N[2]-N[1])-.75*tilt,angle(N[3]-N[2])-tilt]
    elif deer:
        angles=[2.27+.064*math.sin(tau),2.08+tilt,3.49+tilt]
    else:
        angles=[2.78-.94*tilt,2.966-tilt,3.25-tilt*.48]
    N2=[S2[0]]
    for i,a in enumerate(angles):
        N2.append(N2[-1]+necklen[i]*rotate(unit,a))
    N2=np.array(N2)
    if mode!='idle':
        N2[2:,1]+=(.855*hs-N2[2,1])*(.0 if deer else .58)
    T2=[S2[-1]+T[0]-S[-1]]
    sway=[0.]
    for i,delta in enumerate(np.diff(T,axis=0)):
        a=-.08+.12*math.sin(tip-.9*i)-.08*i
        if mode=='idle' or deer:a=angle(delta)+.074*np.sin(tip-i*.6)
        if mode=='jump':a=.09+.21*math.sin(tip*.73-.41*i)-.068*i
        T2.append(T2[-1]+rotate(unit,a)*length(delta))
        sway.append((i+1)*.033*np.sin(tip-i*.6))
    bones=map_part(S,S2,[0.]*3)+map_part(N,N2,[0.]*4)+map_part(T,T2,sway)
    lines=[S2,N2,T2]
    for fore in [True,False]:
        for side in [-1.,1.]:
            leg=F if fore else R
            sign=1. if fore else -1.
            lt=(t+side*sign*(.048 if deer else .066))%1.
            values=(FRONT if fore else HIND)(lt)
            if mode=='jump':
                if fore:
                    values=np.array([-.68+.195*side+.23*np.sin(PI*t),.282-.14*t,-36+20*side+52*np.sin(t*PI),25+21*side+57*np.sin(t*PI)])
                else:
                    values=np.array([.746+.093*side-.67*t*t,.352+.115*np.cos(PI*t),73.-78.*t,45.-36*t])
            values[0]*=ls
            values[1]*=hs
            root=S2[0 if fore else -1].copy()
            splay=.024*side*math.sin(lt*TAU)
            if mode=='run':
                root[0]+=.055*math.sin(TAU*(lt-(.24 if fore else .67)))
                root[1]+=.024*math.cos(TAU*lt)
            if mode=='idle':
                values[:2]=leg[3]-np.array([root[0],0.])
                values[0]+=side*.11*(1. if fore else -.73)
                values[2]=(-3. if fore else -14.)+side*6.1
                values[3]=14. if not deer else 48.
                root[1]-=.013
                splay=side*.008
            if deer and mode!='idle':
                values[2]*=.78
                values[3]=values[3]*.64+37.
            joints=solve_leg(leg,root,values,fore,side)
            if mode=='run':
                # Opposing paws pass without intersecting during the gather.
                splay+=side*(.046 if fore else -.029)*np.exp(-((lt-.483)/.14)**2)
            offsets=[0.,splay*.58,splay,splay,splay]
            bones+=map_part(leg,joints,offsets)
            lines.append(joints)
    return np.array(bones),lines

def bake(deer):
    name='stag' if deer else 'wolf'
    palettes=[]
    for mode,count in [('run',64),('jump',16),('idle',24)]:
        for j in range(count+1):
            m,_=pose(deer,j/count,mode)
            palettes.append(m)
    tex=np.array(palettes).astype('<f4')
    tex.tofile('art/'+name+'_bones.bin')
    print(name,tex.shape,tex.nbytes)
    # A compact gait diagram for checking contacts, angles and limb overlap.
    image=Image.new('RGB',(1520,960),'#17283f')
    draw=ImageDraw.Draw(image)
    for i in range(16):
        m,lines=pose(deer,i/16.)
        x=(i%4)*380+184
        y=(i//4)*240+216
        draw.line((x-186,y,x+186,y),'#40567a',2)
        for j,seg in enumerate(lines):
            points=[(x+z*133,y-h*133) for z,h in seg]
            color=['#d0e6f0','#dde5ed','#9da6c0','#6ad4ea','#3576a0','#f7be67','#bc7372'][j]
            draw.line(points,fill=color,width=4)
            for a,b in points:draw.ellipse([a-3,b-3,a+3,b+3],fill='#fff')
    image.save('build/'+name+'_stride.jpg',quality=94)

if __name__=='__main__':
    Path('build').mkdir(exist_ok=True)
    for d in (False,True):bake(d)
